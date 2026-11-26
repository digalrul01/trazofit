import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_models.dart';

class SupabaseSyncService {
  const SupabaseSyncService(this._client);

  final SupabaseClient _client;

  /// Synchronizes local AppState with Supabase.
  /// 1. Pushes local records to Supabase (upsert).
  /// 2. Pulls remote changes from Supabase.
  /// 3. Returns the merged AppState.
  Future<AppState> sync(AppState localState) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return localState;
    }

    final userId = user.id;

    // 1. Push local changes (creates tf_profiles if not present for existing auth user)
    await _pushProfile(localState, userId, user.email);
    await _pushRoutines(localState.routines, userId);
    await _pushWorkoutSessions(localState.completedSessions, userId);
    await _pushCustomMeals(localState.customMeals, userId);
    await _pushFoodLogs(localState.foodLogs, userId);
    await _pushBodyWeights(localState.bodyMetrics, userId);
    await _pushWaterLogs(localState.waterLogs, userId);

    // 2. Pull remote changes & merge
    final updatedProfile = await _pullProfile(localState.profile, userId);
    final updatedNutritionGoal =
        await _pullNutritionGoal(localState.nutritionGoal, userId);
    final updatedRoutines = await _pullRoutines(localState.routines, userId);
    final updatedSessions =
        await _pullWorkoutSessions(localState.completedSessions, userId);
    final updatedMeals =
        await _pullCustomMeals(localState.customMeals, userId);
    final updatedFoodLogs =
        await _pullFoodLogs(localState.foodLogs, userId);
    final updatedBodyMetrics =
        await _pullBodyWeights(localState.bodyMetrics, userId);
    final updatedWaterLogs =
        await _pullWaterLogs(localState.waterLogs, userId);

    return localState.copyWith(
      profile: updatedProfile,
      nutritionGoal: updatedNutritionGoal,
      routines: updatedRoutines,
      completedSessions: updatedSessions,
      customMeals: updatedMeals,
      foodLogs: updatedFoodLogs,
      bodyMetrics: updatedBodyMetrics,
      waterLogs: updatedWaterLogs,
      lastSyncedAt: DateTime.now(),
      clearSyncError: true,
    );
  }

  // --- Push helpers ---

  Future<void> _pushProfile(
      AppState state, String userId, String? email) async {
    final profile = state.profile ??
        UserProfile(
          id: userId,
          email: email ?? '',
          displayName: email != null && email.contains('@')
              ? email.split('@').first
              : 'Atleta',
          username: email != null && email.contains('@')
              ? email.split('@').first
              : 'atleta',
          bio: '',
          photoUrl: '',
          sex: Sex.other,
          age: 28,
          heightCm: 175,
          weightKg: 75,
          goal: FitnessGoal.recomposition,
          level: TrainingLevel.intermediate,
          activityLevel: ActivityLevel.moderate,
          trainingDaysPerWeek: 4,
          trainingTime: '18:30',
          isPrivate: true,
          onboardingCompleted: true,
          exerciseLanguage: ExerciseCatalogLanguage.spanish,
        );

    final goal = state.nutritionGoal;
    await _client.from('tf_profiles').upsert({
      'user_id': userId,
      'display_name': profile.displayName,
      'username': profile.username,
      'email': email ?? profile.email,
      'sex': profile.sex.name,
      'age': profile.age,
      'height_cm': profile.heightCm,
      'weight_kg': profile.weightKg,
      'goal': profile.goal.name,
      'level': profile.level.name,
      'activity_level': profile.activityLevel.name,
      'training_days_per_week': profile.trainingDaysPerWeek,
      'training_time': profile.trainingTime,
      'calories_goal': goal.calories,
      'protein_goal_g': goal.proteinG,
      'carbs_goal_g': goal.carbsG,
      'fat_goal_g': goal.fatG,
      'water_goal_ml': goal.waterMl,
      'onboarding_completed': profile.onboardingCompleted,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _pushRoutines(List<Routine> routines, String userId) async {
    if (routines.isEmpty) return;
    final payloads = routines.map((r) {
      return {
        'id': r.id,
        'user_id': userId,
        'name': r.name,
        'notes': r.notes,
        'category': 'strength',
        'is_template': r.isTemplate,
        'exercises': r.exercises.map((e) => e.toJson()).toList(),
        'updated_at': r.updatedAt.toIso8601String(),
      };
    }).toList();

    await _client.from('tf_routines').upsert(payloads);
  }

  Future<void> _pushWorkoutSessions(
      List<WorkoutSession> sessions, String userId) async {
    if (sessions.isEmpty) return;

    final sessionPayloads = <Map<String, dynamic>>[];
    final setPayloads = <Map<String, dynamic>>[];

    for (final session in sessions) {
      sessionPayloads.add({
        'id': session.id,
        'user_id': userId,
        'routine_id': session.routineId,
        'routine_name': session.routineName,
        'started_at': session.startedAt.toIso8601String(),
        'completed_at': session.completedAt?.toIso8601String(),
        'duration_seconds': session.elapsed.inSeconds,
        'total_volume_kg': session.totalVolume,
        'notes': session.notes,
        'photo_path': session.photoPath,
        'privacy': session.privacy.name,
        'updated_at':
            (session.completedAt ?? session.startedAt).toIso8601String(),
      });

      for (final set in session.sets) {
        setPayloads.add({
          'id': set.id,
          'session_id': session.id,
          'user_id': userId,
          'exercise_id': set.exerciseId,
          'exercise_name': set.exerciseName,
          'set_number': set.setNumber,
          'weight_kg': set.weightKg,
          'reps': set.reps,
          'is_warmup': set.isWarmup,
          'completed': set.completed,
          'rest_seconds': set.restSeconds,
          'total_volume_kg': set.volume,
          'completed_at': set.completedAt?.toIso8601String(),
          'created_at': session.startedAt.toIso8601String(),
          'updated_at':
              (set.completedAt ?? session.startedAt).toIso8601String(),
        });
      }
    }

    if (sessionPayloads.isNotEmpty) {
      await _client.from('tf_workout_sessions').upsert(sessionPayloads);
    }
    if (setPayloads.isNotEmpty) {
      await _client.from('tf_workout_sets').upsert(setPayloads);
    }
  }

  Future<void> _pushCustomMeals(
      List<CustomMeal> meals, String userId) async {
    if (meals.isEmpty) return;
    final payloads = meals.map((m) {
      return {
        'id': m.id,
        'user_id': userId,
        'name': m.name,
        'mode': m.isManual ? 'manual' : 'ingredients',
        'calories': m.calories,
        'protein_g': m.proteinG,
        'carbs_g': m.carbsG,
        'fat_g': m.fatG,
        'ingredients': m.ingredients.map((i) => i.toJson()).toList(),
        'photo_url': m.localPhotoPath.isNotEmpty
            ? m.localPhotoPath
            : m.photoUrl,
        'created_at': m.createdAt.toIso8601String(),
        'updated_at': m.createdAt.toIso8601String(),
      };
    }).toList();

    await _client.from('tf_custom_meals').upsert(payloads);
  }

  Future<void> _pushFoodLogs(
      List<FoodLogEntry> logs, String userId) async {
    if (logs.isEmpty) return;
    final payloads = logs.map((l) {
      return {
        'id': l.id,
        'user_id': userId,
        'day': l.day,
        'meal_type': l.mealType == MealType.snacks ? 'snack' : l.mealType.name,
        'name': l.product.name,
        'brand': l.product.brand,
        'barcode': l.product.barcode,
        'calories': l.calories,
        'protein_g': l.proteinG,
        'carbs_g': l.carbsG,
        'fat_g': l.fatG,
        'grams': l.quantityGrams,
        'source': l.product.isUserCreated ? 'custom' : 'openfoodfacts',
        'custom_meal_id': l.customMealId,
        'created_at': l.loggedAt.toIso8601String(),
        'updated_at': l.loggedAt.toIso8601String(),
      };
    }).toList();

    await _client.from('tf_food_logs').upsert(payloads);
  }

  Future<void> _pushBodyWeights(
      List<BodyMetric> metrics, String userId) async {
    if (metrics.isEmpty) return;
    final payloads = metrics.map((m) {
      return {
        'id': '${userId}_${m.day}',
        'user_id': userId,
        'date': m.day,
        'weight_kg': m.weightKg,
        'notes': m.notes,
        'updated_at': DateTime.now().toIso8601String(),
      };
    }).toList();

    await _client.from('tf_body_weights').upsert(payloads);
  }

  Future<void> _pushWaterLogs(
      List<WaterLogEntry> logs, String userId) async {
    if (logs.isEmpty) return;
    final payloads = logs.map((w) {
      return {
        'id': '${userId}_${w.day}',
        'user_id': userId,
        'day': w.day,
        'amount_ml': w.amountMl,
        'updated_at': (w.updatedAt ?? DateTime.now()).toIso8601String(),
      };
    }).toList();

    await _client.from('tf_water_logs').upsert(payloads);
  }

  // --- Pull helpers ---

  Future<UserProfile?> _pullProfile(
      UserProfile? local, String userId) async {
    try {
      final res = await _client
          .from('tf_profiles')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .maybeSingle();

      if (res == null) return local;

      final base = local ??
          const UserProfile(
            id: 'remote-user',
            email: '',
            displayName: 'Atleta',
            username: 'atleta',
            bio: '',
            photoUrl: '',
            sex: Sex.other,
            age: 28,
            heightCm: 175,
            weightKg: 75,
            goal: FitnessGoal.recomposition,
            level: TrainingLevel.intermediate,
            activityLevel: ActivityLevel.moderate,
            trainingDaysPerWeek: 4,
            trainingTime: '18:30',
            isPrivate: true,
            onboardingCompleted: true,
            exerciseLanguage: ExerciseCatalogLanguage.spanish,
          );

      return base.copyWith(
        displayName: res['display_name'] as String? ?? base.displayName,
        username: res['username'] as String? ?? base.username,
        email: res['email'] as String? ?? base.email,
        sex: Sex.values.asNameMap()[res['sex']] ?? base.sex,
        age: (res['age'] as num?)?.toInt() ?? base.age,
        heightCm: (res['height_cm'] as num?)?.toDouble() ?? base.heightCm,
        weightKg: (res['weight_kg'] as num?)?.toDouble() ?? base.weightKg,
        goal: FitnessGoal.values.asNameMap()[res['goal']] ?? base.goal,
        level: TrainingLevel.values.asNameMap()[res['level']] ?? base.level,
        activityLevel: ActivityLevel.values.asNameMap()[res['activity_level']] ??
            base.activityLevel,
        trainingDaysPerWeek: (res['training_days_per_week'] as num?)?.toInt() ??
            base.trainingDaysPerWeek,
        trainingTime: res['training_time'] as String? ?? base.trainingTime,
        onboardingCompleted:
            res['onboarding_completed'] as bool? ?? base.onboardingCompleted,
      );
    } catch (_) {
      return local;
    }
  }

  Future<NutritionGoal> _pullNutritionGoal(
      NutritionGoal local, String userId) async {
    try {
      final res = await _client
          .from('tf_profiles')
          .select(
              'calories_goal, protein_goal_g, carbs_goal_g, fat_goal_g, water_goal_ml')
          .eq('user_id', userId)
          .maybeSingle();

      if (res == null) return local;

      return NutritionGoal(
        calories: (res['calories_goal'] as num?)?.toInt() ?? local.calories,
        proteinG:
            (res['protein_goal_g'] as num?)?.toInt() ?? local.proteinG,
        carbsG:
            (res['carbs_goal_g'] as num?)?.toInt() ?? local.carbsG,
        fatG: (res['fat_goal_g'] as num?)?.toInt() ?? local.fatG,
        waterMl: (res['water_goal_ml'] as num?)?.toInt() ?? local.waterMl,
      );
    } catch (_) {
      return local;
    }
  }

  Future<List<Routine>> _pullRoutines(
      List<Routine> local, String userId) async {
    try {
      final res = await _client
          .from('tf_routines')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null);

      final remoteList = (res as List).map((row) {
        final exercisesJson = row['exercises'] as List? ?? const [];
        final exercises = exercisesJson
            .map((e) => RoutineExercise.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        return Routine(
          id: row['id'] as String,
          name: row['name'] as String,
          notes: row['notes'] as String? ?? '',
          isTemplate: row['is_template'] as bool? ?? false,
          exercises: exercises,
          updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ??
              DateTime.now(),
        );
      }).toList();

      final map = <String, Routine>{};
      for (final r in local) {
        map[r.id] = r;
      }
      for (final r in remoteList) {
        if (!map.containsKey(r.id) ||
            r.updatedAt.isAfter(map[r.id]!.updatedAt)) {
          map[r.id] = r;
        }
      }
      return map.values.toList();
    } catch (_) {
      return local;
    }
  }

  Future<List<WorkoutSession>> _pullWorkoutSessions(
      List<WorkoutSession> local, String userId) async {
    try {
      final sessionsRes = await _client
          .from('tf_workout_sessions')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .order('started_at', ascending: false);

      final setsRes = await _client
          .from('tf_workout_sets')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .order('set_number', ascending: true);

      final setsBySession = <String, List<WorkoutSetEntry>>{};
      for (final row in setsRes as List) {
        final sId = row['session_id'] as String;
        final entry = WorkoutSetEntry(
          id: row['id'] as String,
          exerciseId: row['exercise_id'] as String,
          exerciseName: row['exercise_name'] as String? ?? '',
          setNumber: (row['set_number'] as num?)?.toInt() ?? 1,
          weightKg: (row['weight_kg'] as num?)?.toDouble() ?? 0,
          reps: (row['reps'] as num?)?.toInt() ?? 0,
          isWarmup: row['is_warmup'] as bool? ?? false,
          completed: row['completed'] as bool? ?? false,
          restSeconds: (row['rest_seconds'] as num?)?.toInt() ?? 90,
          completedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'] as String)
              : null,
        );
        setsBySession.putIfAbsent(sId, () => []).add(entry);
      }

      final remoteSessions = <WorkoutSession>[];
      for (final row in sessionsRes as List) {
        final id = row['id'] as String;
        final privacyStr = row['privacy'] as String? ?? 'privateOnly';
        final privacy = WorkoutPrivacy.values.asNameMap()[privacyStr] ??
            WorkoutPrivacy.privateOnly;

        remoteSessions.add(WorkoutSession(
          id: id,
          routineId: row['routine_id'] as String? ?? '',
          routineName: row['routine_name'] as String? ?? 'Entrenamiento',
          startedAt: DateTime.tryParse(row['started_at'] as String? ?? '') ??
              DateTime.now(),
          completedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'] as String)
              : null,
          sets: setsBySession[id] ?? const [],
          notes: row['notes'] as String? ?? '',
          photoPath: row['photo_path'] as String? ?? '',
          privacy: privacy,
        ));
      }

      final map = <String, WorkoutSession>{};
      for (final s in local) {
        map[s.id] = s;
      }
      for (final s in remoteSessions) {
        map[s.id] = s;
      }
      final merged = map.values.toList();
      merged.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return merged;
    } catch (_) {
      return local;
    }
  }

  Future<List<CustomMeal>> _pullCustomMeals(
      List<CustomMeal> local, String userId) async {
    try {
      final res = await _client
          .from('tf_custom_meals')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null);

      final remoteList = (res as List).map((row) {
        final ingJson = row['ingredients'] as List? ?? const [];
        final ingredients = ingJson
            .map((i) =>
                CustomMealIngredient.fromJson(Map<String, dynamic>.from(i as Map)))
            .toList();

        final mode = row['mode'] as String? ?? 'manual';
        return CustomMeal(
          id: row['id'] as String,
          name: row['name'] as String,
          photoUrl: row['photo_url'] as String? ?? '',
          localPhotoPath: '',
          notes: '',
          ingredients: ingredients,
          calories: (row['calories'] as num?)?.toDouble() ?? 0,
          proteinG: (row['protein_g'] as num?)?.toDouble() ?? 0,
          carbsG: (row['carbs_g'] as num?)?.toDouble() ?? 0,
          fatG: (row['fat_g'] as num?)?.toDouble() ?? 0,
          createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
              DateTime.now(),
          isManual: mode == 'manual',
        );
      }).toList();

      final map = <String, CustomMeal>{};
      for (final m in local) {
        map[m.id] = m;
      }
      for (final m in remoteList) {
        map[m.id] = m;
      }
      return map.values.toList();
    } catch (_) {
      return local;
    }
  }

  Future<List<FoodLogEntry>> _pullFoodLogs(
      List<FoodLogEntry> local, String userId) async {
    try {
      final res = await _client
          .from('tf_food_logs')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null);

      final remoteList = (res as List).map((row) {
        final mealTypeStr = row['meal_type'] as String? ?? 'breakfast';
        final mealType = (mealTypeStr == 'snack' || mealTypeStr == 'snacks')
            ? MealType.snacks
            : (MealType.values.asNameMap()[mealTypeStr] ?? MealType.breakfast);

        final source = row['source'] as String? ?? 'manual';
        final product = FoodProduct(
          id: 'remote_${row['id']}',
          barcode: row['barcode'] as String? ?? '',
          name: row['name'] as String? ?? 'Alimento',
          brand: row['brand'] as String? ?? '',
          imageUrl: '',
          caloriesPer100g: (row['calories'] as num?)?.toDouble() ?? 0,
          proteinPer100g: (row['protein_g'] as num?)?.toDouble() ?? 0,
          carbsPer100g: (row['carbs_g'] as num?)?.toDouble() ?? 0,
          fatPer100g: (row['fat_g'] as num?)?.toDouble() ?? 0,
          servingQuantityG: (row['grams'] as num?)?.toDouble() ?? 100,
          servingLabel: '100g',
          isUserCreated: source == 'custom' || source == 'manual',
        );

        return FoodLogEntry(
          id: row['id'] as String,
          product: product,
          loggedAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
              DateTime.now(),
          mealType: mealType,
          quantityGrams: (row['grams'] as num?)?.toDouble() ?? 100,
          servings: 1,
          calories: (row['calories'] as num?)?.toDouble() ?? 0,
          proteinG: (row['protein_g'] as num?)?.toDouble() ?? 0,
          carbsG: (row['carbs_g'] as num?)?.toDouble() ?? 0,
          fatG: (row['fat_g'] as num?)?.toDouble() ?? 0,
          customMealId: row['custom_meal_id'] as String?,
        );
      }).toList();

      final map = <String, FoodLogEntry>{};
      for (final l in local) {
        map[l.id] = l;
      }
      for (final l in remoteList) {
        map[l.id] = l;
      }
      return map.values.toList();
    } catch (_) {
      return local;
    }
  }

  Future<List<BodyMetric>> _pullBodyWeights(
      List<BodyMetric> local, String userId) async {
    try {
      final res = await _client
          .from('tf_body_weights')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .order('date', ascending: true);

      final remoteList = (res as List).map((row) {
        return BodyMetric(
          day: row['date'] as String,
          weightKg: (row['weight_kg'] as num?)?.toDouble() ?? 70,
          notes: row['notes'] as String? ?? '',
        );
      }).toList();

      final map = <String, BodyMetric>{};
      for (final m in local) {
        map[m.day] = m;
      }
      for (final m in remoteList) {
        map[m.day] = m;
      }
      final list = map.values.toList();
      list.sort((a, b) => a.day.compareTo(b.day));
      return list;
    } catch (_) {
      return local;
    }
  }

  Future<List<WaterLogEntry>> _pullWaterLogs(
      List<WaterLogEntry> local, String userId) async {
    try {
      final res = await _client
          .from('tf_water_logs')
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .order('day', ascending: true);

      final remoteList = (res as List).map((row) {
        return WaterLogEntry(
          day: row['day'] as String,
          amountMl: (row['amount_ml'] as num?)?.toInt() ?? 0,
          updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
        );
      }).toList();

      final map = <String, WaterLogEntry>{};
      for (final l in local) {
        map[l.day] = l;
      }
      for (final r in remoteList) {
        final existing = map[r.day];
        if (existing == null) {
          map[r.day] = r;
        } else {
          final localTime = existing.updatedAt ?? DateTime(1970);
          final remoteTime = r.updatedAt ?? DateTime(1970);
          if (remoteTime.isAfter(localTime)) {
            map[r.day] = r;
          }
        }
      }
      final list = map.values.toList();
      list.sort((a, b) => a.day.compareTo(b.day));
      return list;
    } catch (_) {
      return local;
    }
  }

  Future<void> softDelete(String table, String id) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      await _client
          .from(table)
          .update({'deleted_at': DateTime.now().toIso8601String()})
          .eq('id', id)
          .eq('user_id', user.id);
    } catch (_) {}
  }
}
