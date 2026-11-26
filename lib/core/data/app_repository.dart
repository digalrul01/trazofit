import 'dart:convert';

import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_cache_entry.dart';
import '../database/isar_service.dart';
import '../models/app_models.dart';
import '../../features/exercises/data/exercise_dataset_loader.dart';

abstract interface class AppRepository {
  Future<AppState> load();

  Future<void> save(AppState state);

  Future<void> clear();
}

class SharedPrefsAppRepository implements AppRepository {
  SharedPrefsAppRepository({AssetExerciseDatasetLoader? datasetLoader})
      : _datasetLoader = datasetLoader ?? AssetExerciseDatasetLoader();

  static const _stateKey = 'trazofit.app_state.v1';
  final AssetExerciseDatasetLoader _datasetLoader;

  @override
  Future<AppState> load() async {
    final dataset = await _loadDataset();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_stateKey);
    if (raw == null || raw.trim().isEmpty) {
      return _seededState(dataset);
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return _seededState(dataset);
      }
      return _mergeDataset(
        AppState.fromJson(decoded).copyWith(bootstrapped: true),
        dataset,
      );
    } catch (_) {
      return _seededState(dataset);
    }
  }

  @override
  Future<void> save(AppState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stateKey, jsonEncode(_persistableState(state).toJson()));
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_stateKey);
  }

  Future<ExerciseDatasetBundle> _loadDataset() async {
    try {
      return await _datasetLoader.load();
    } catch (_) {
      return const ExerciseDatasetBundle(exercises: [], legacyAliases: {});
    }
  }

  AppState _seededState(ExerciseDatasetBundle dataset) {
    if (dataset.exercises.isEmpty) {
      return AppState.seeded();
    }
    return AppState.seeded(exercises: dataset.exercises);
  }

  AppState _mergeDataset(AppState state, ExerciseDatasetBundle dataset) {
    if (dataset.exercises.isEmpty) {
      return state;
    }

    final catalogById = {
      for (final exercise in dataset.exercises) exercise.id: exercise,
    };
    final exerciseLanguage = state.profile?.exerciseLanguage.code ?? 'es';

    String remapExerciseId(String exerciseId) {
      if (catalogById.containsKey(exerciseId)) {
        return exerciseId;
      }
      return dataset.legacyAliases[exerciseId] ?? exerciseId;
    }

    Routine migrateRoutine(Routine routine) {
      final migratedItems = routine.exercises
          .map((item) => item.copyWith(exerciseId: remapExerciseId(item.exerciseId)))
          .where((item) => catalogById.containsKey(item.exerciseId))
          .toList();
      return routine.copyWith(exercises: migratedItems);
    }

    WorkoutSetEntry migrateSet(WorkoutSetEntry set) {
      final nextId = remapExerciseId(set.exerciseId);
      final nextExercise = catalogById[nextId];
      return set.copyWith(
        exerciseId: nextId,
        exerciseName:
            nextExercise?.nameForLanguage(exerciseLanguage) ?? set.exerciseName,
      );
    }

    PersonalRecord migratePersonalRecord(PersonalRecord record) {
      final nextId = remapExerciseId(record.exerciseId);
      final nextExercise = catalogById[nextId];
      return PersonalRecord(
        exerciseId: nextId,
        exerciseName:
            nextExercise?.nameForLanguage(exerciseLanguage) ?? record.exerciseName,
        type: record.type,
        value: record.value,
        highlight: record.highlight,
      );
    }

    WorkoutSession migrateSession(WorkoutSession session) {
      return session.copyWith(
        sets: session.sets.map(migrateSet).toList(),
        personalRecords: session.personalRecords.map(migratePersonalRecord).toList(),
      );
    }

    final migratedRoutines = state.routines.map(migrateRoutine).toList();
    final sanitizedRoutines = migratedRoutines.where((routine) {
      return routine.exercises.isNotEmpty;
    }).toList();

    return state.copyWith(
      exercises: dataset.exercises,
      routines:
          sanitizedRoutines.isEmpty ? seedRoutines(dataset.exercises) : sanitizedRoutines,
      activeSession: state.activeSession == null
          ? null
          : migrateSession(state.activeSession!),
      completedSessions: state.completedSessions.map(migrateSession).toList(),
    );
  }
}

class IsarAppRepository implements AppRepository {
  IsarAppRepository({SharedPrefsAppRepository? fallback})
      : _fallback = fallback ?? SharedPrefsAppRepository();

  static const _stateKey = 'trazofit.app_state.v1';

  final SharedPrefsAppRepository _fallback;

  @override
  Future<AppState> load() async {
    try {
      final isar = await IsarService.open();
      final entries = await isar.collection<AppCacheEntry>().where().findAll();
      final entry = _firstByKey(entries, _stateKey);
      if (entry == null || entry.payloadJson.trim().isEmpty) {
        final fallbackState = await _fallback.load();
        await save(fallbackState);
        return fallbackState;
      }
      final decoded = jsonDecode(entry.payloadJson);
      if (decoded is! Map<String, dynamic>) {
        return await _fallback.load();
      }
      final dataset = await _fallback._loadDataset();
      return _fallback._mergeDataset(
        AppState.fromJson(decoded).copyWith(bootstrapped: true),
        dataset,
      );
    } catch (_) {
      return await _fallback.load();
    }
  }

  @override
  Future<void> save(AppState state) async {
    await _fallback.save(state);
    try {
      final isar = await IsarService.open();
      final collection = isar.collection<AppCacheEntry>();
      final entries = await collection.where().findAll();
      final existing = _firstByKey(entries, _stateKey);
      final payload = jsonEncode(_persistableState(state).toJson());
      await isar.writeTxn(() async {
        if (existing == null) {
          await collection.put(
            AppCacheEntry(
              cacheKey: _stateKey,
              payloadJson: payload,
              updatedAt: DateTime.now(),
            ),
          );
        } else {
          existing.payloadJson = payload;
          existing.updatedAt = DateTime.now();
          await collection.put(existing);
        }
      });
    } catch (_) {
      // SharedPreferences queda como copia de seguridad si Isar no está disponible.
    }
  }

  @override
  Future<void> clear() async {
    await _fallback.clear();
    try {
      final isar = await IsarService.open();
      final collection = isar.collection<AppCacheEntry>();
      final entries = await collection.where().findAll();
      final existing = _firstByKey(entries, _stateKey);
      if (existing != null) {
        await isar.writeTxn(() async {
          await collection.delete(existing.id);
        });
      }
    } catch (_) {
      // No bloquea el logout si la caché local falla.
    }
  }

  AppCacheEntry? _firstByKey(List<AppCacheEntry> entries, String key) {
    for (final entry in entries) {
      if (entry.cacheKey == key) {
        return entry;
      }
    }
    return null;
  }
}

AppState _persistableState(AppState state) {
  return state.copyWith(exercises: const []);
}
