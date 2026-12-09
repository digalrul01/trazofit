import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/workout_session/domain/workout_celebration_logic.dart';
import '../models/app_models.dart';

enum AccountDeletionStatus {
  deleted,
  authRpcUnavailable,
  failed,
}

class AccountDeletionResult {
  const AccountDeletionResult({
    required this.status,
    this.errorDetail,
  });

  final AccountDeletionStatus status;
  final String? errorDetail;

  bool get isSuccess => status == AccountDeletionStatus.deleted;
}

class SupabaseSyncService {
  const SupabaseSyncService(this._client);

  final SupabaseClient _client;

  bool get hasActiveUser => _client.auth.currentUser != null;

  /// Synchronizes local AppState with Supabase.
  /// 1. Pulls remote profile and data first.
  /// 2. Merges with local changes (never overwriting remote profile with local defaults).
  /// 3. Pushes unpushed local changes.
  /// 4. Returns the merged AppState.
  Future<AppState> sync(AppState localState) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return localState;
    }

    final userId = user.id;
    final fallbackWeightKg = (localState.profile != null &&
            localState.profile!.weightKg > 0)
        ? localState.profile!.weightKg
        : (localState.bodyMetrics.isNotEmpty &&
                localState.bodyMetrics.last.weightKg > 0)
            ? localState.bodyMetrics.last.weightKg
            : 75.0;

    // 1. PULL REMOTE PROFILE & NUTRITION GOAL FIRST
    final remoteProfile = await fetchRemoteProfile(
      userId,
      fallbackWeightKg: fallbackWeightKg,
    );
    final remoteGoal = await fetchRemoteNutritionGoal(userId);

    final resolution = resolveProfileSyncDecision(
      localProfile: localState.profile,
      localGoal: localState.nutritionGoal,
      remoteProfile: remoteProfile,
      remoteGoal: remoteGoal,
      userId: userId,
      userEmail: user.email,
    );
    var finalProfile = resolution.profile;
    var finalGoal = resolution.goal;
    if (resolution.shouldPush) {
      await pushProfile(finalProfile, finalGoal);
    }

    // 2. BODY WEIGHTS: Push pending user logs if any, then pull remote
    await _pushBodyWeights(localState.bodyMetrics, userId);
    final updatedBodyMetrics = await pullBodyWeights(userId);

    if (updatedBodyMetrics.isNotEmpty) {
      final latestMetric = updatedBodyMetrics.last;
      final latestWeight = latestMetric.weightKg;
      final profileUpdatedUtc = finalProfile.updatedAt?.toUtc();
      final metricDate = DateTime.tryParse(latestMetric.day);
      final isMetricStrictlyNewerDay = profileUpdatedUtc == null ||
          (metricDate != null &&
              DateTime.utc(metricDate.year, metricDate.month, metricDate.day)
                  .isAfter(DateTime.utc(
                profileUpdatedUtc.year,
                profileUpdatedUtc.month,
                profileUpdatedUtc.day,
              )));
      if (latestWeight > 0 &&
          (finalProfile.weightKg <= 0 || isMetricStrictlyNewerDay)) {
        finalProfile = finalProfile.copyWith(weightKg: latestWeight);
        if (!finalGoal.isCustom) {
          finalGoal = calculateNutritionGoal(finalProfile);
        }
      }
    }

    // 3. Routines, Workout Sessions, Custom Meals, Food Logs, Water Logs
    await _safeSyncStep('pushRoutines', () => _pushRoutines(localState.routines, userId));
    await _safeSyncStep('pushWorkoutSessions', () => _pushWorkoutSessions(localState.completedSessions, userId));
    await _safeSyncStep('pushCustomMeals', () => _pushCustomMeals(localState.customMeals, userId));
    await _safeSyncStep('pushFoodLogs', () => _pushFoodLogs(localState.foodLogs, userId));
    await _safeSyncStep('pushWaterLogs', () => _pushWaterLogs(localState.waterLogs, userId));

    final updatedRoutines = await _pullRoutines(localState.routines, userId);
    final updatedSessions =
        await _pullWorkoutSessions(localState.completedSessions, userId);
    final updatedMeals =
        await _pullCustomMeals(localState.customMeals, userId);
    final updatedFoodLogs =
        await _pullFoodLogs(localState.foodLogs, userId);
    final updatedWaterLogs =
        await _pullWaterLogs(localState.waterLogs, userId);

    return localState.copyWith(
      profile: finalProfile,
      nutritionGoal: finalGoal,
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

  /// Upserts user profile and nutrition goals to `tf_profiles` (with fallback to `profiles`).
  Future<void> pushProfile(UserProfile profile, NutritionGoal goal) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      final userId = user.id;

      final stampedUtc = (profile.updatedAt ?? DateTime.now()).toUtc();
      final metadata = <String, dynamic>{
        if (goal.audit != null) ...goal.audit!.toJson(),
        'isCustom': goal.isCustom,
      };
      final corePayload = <String, dynamic>{
        'user_id': userId,
        'display_name': profile.displayName,
        'username': profile.username,
        'email': user.email ?? profile.email,
        'bio': profile.bio,
        'photo_url': profile.photoUrl,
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
        'updated_at': stampedUtc.toIso8601String(),
      };
      final extendedPayload = <String, dynamic>{
        ...corePayload,
        'goal_pace': profile.goalPace.name,
        'nutrition_metadata': metadata,
      };

      try {
        await _client
            .from('tf_profiles')
            .upsert(extendedPayload, onConflict: 'user_id');
      } catch (e, st) {
        debugPrint(
          'SupabaseSyncService.pushProfile tf_profiles extended error: $e\n$st',
        );
        try {
          await _client
              .from('tf_profiles')
              .upsert(corePayload, onConflict: 'user_id');
        } catch (eCore, stCore) {
          debugPrint(
            'SupabaseSyncService.pushProfile tf_profiles core error: $eCore\n$stCore',
          );
          try {
            await _client.from('profiles').upsert(corePayload);
          } catch (e2, st2) {
            debugPrint(
              'SupabaseSyncService.pushProfile profiles fallback error: $e2\n$st2',
            );
          }
        }
      }
    } catch (e, st) {
      debugPrint('SupabaseSyncService.pushProfile outer error: $e\n$st');
    }
  }

  /// Normalizes a date string to `YYYY-MM-DD`.
  static String normalizeDateKey(String day) {
    final trimmed = day.trim();
    if (trimmed.length >= 10) {
      return trimmed.substring(0, 10);
    }
    return trimmed;
  }

  /// Builds a normalized `tf_body_weights` upsert payload matching `unique_tf_user_weight_date`.
  static Map<String, dynamic> buildBodyWeightPayload({
    required String userId,
    required String day,
    required double weightKg,
    String notes = '',
    DateTime? updatedAt,
  }) {
    final normalizedDay = normalizeDateKey(day);
    return {
      'id': '${userId}_$normalizedDay',
      'user_id': userId,
      'date': normalizedDay,
      'weight_kg': weightKg,
      'notes': notes,
      'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'deleted_at': null,
    };
  }

  /// Parses rows from `tf_body_weights` (or fallback tables) into sorted [BodyMetric] entries.
  static List<BodyMetric> parseBodyWeightRows(List<dynamic> rows) {
    final byDay = <String, BodyMetric>{};
    for (final raw in rows) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      final rawDate = (row['date'] ?? row['day'] ?? '').toString();
      final day = normalizeDateKey(rawDate);
      final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0.0;
      if (day.isEmpty || weight <= 0) continue;
      byDay[day] = BodyMetric(
        day: day,
        weightKg: weight,
        notes: row['notes']?.toString() ?? '',
      );
    }
    final list = byDay.values.toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    return list;
  }

  Future<void> _safeSyncStep(String label, Future<void> Function() step) async {
    try {
      await step();
    } catch (e, st) {
      debugPrint('SupabaseSyncService.$label error: $e\n$st');
    }
  }

  /// Pushes a single body weight reading to `tf_body_weights` (with fallback to `body_weight_entries` / `weight_logs`).
  Future<void> pushSingleBodyWeight({
    required double weightKg,
    required String day,
    String notes = '',
  }) async {
    if (weightKg <= 0 || weightKg > 400) return;
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      final userId = user.id;

      final payload = buildBodyWeightPayload(
        userId: userId,
        day: day,
        weightKg: weightKg,
        notes: notes,
      );

      try {
        await _client
            .from('tf_body_weights')
            .upsert(payload, onConflict: 'user_id,date');
      } catch (e, st) {
        debugPrint(
          'SupabaseSyncService.pushSingleBodyWeight tf_body_weights error: $e\n$st',
        );
        try {
          await _client
              .from('body_weight_entries')
              .upsert(payload, onConflict: 'user_id,date');
        } catch (e2) {
          debugPrint(
            'SupabaseSyncService.pushSingleBodyWeight body_weight_entries error: $e2',
          );
          try {
            await _client
                .from('weight_logs')
                .upsert(payload, onConflict: 'user_id,date');
          } catch (e3) {
            debugPrint(
              'SupabaseSyncService.pushSingleBodyWeight weight_logs error: $e3',
            );
          }
        }
      }
    } catch (e, st) {
      debugPrint('SupabaseSyncService.pushSingleBodyWeight outer error: $e\n$st');
    }
  }

  static UserProfile _defaultProfile(String userId, String? email) {
    return UserProfile(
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
      onboardingCompleted: false,
      exerciseLanguage: ExerciseCatalogLanguage.spanish,
    );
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
      final elapsedSeconds = session.elapsed.inSeconds;
      sessionPayloads.add({
        'id': session.id,
        'user_id': userId,
        'routine_id': session.routineId,
        'routine_name': session.routineName,
        'started_at': session.startedAt.toUtc().toIso8601String(),
        'completed_at': session.completedAt?.toUtc().toIso8601String(),
        'duration_seconds': elapsedSeconds < 0 ? 0 : elapsedSeconds,
        'total_volume_kg': session.totalVolume,
        'notes': session.notes,
        'photo_path': session.photoPath,
        'privacy': session.privacy.name,
        'updated_at':
            (session.completedAt ?? session.startedAt).toUtc().toIso8601String(),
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
          'completed_at': set.completedAt?.toUtc().toIso8601String(),
          'created_at': session.startedAt.toUtc().toIso8601String(),
          'updated_at':
              (set.completedAt ?? session.startedAt).toUtc().toIso8601String(),
        });
      }
    }

    if (sessionPayloads.isNotEmpty) {
      await _upsertInChunks('tf_workout_sessions', sessionPayloads);
    }
    if (setPayloads.isNotEmpty) {
      await _upsertInChunks('tf_workout_sets', setPayloads);
    }
  }

  Future<void> _upsertInChunks(
    String table,
    List<Map<String, dynamic>> payloads, {
    int chunkSize = 250,
  }) async {
    for (var i = 0; i < payloads.length; i += chunkSize) {
      final end = (i + chunkSize < payloads.length)
          ? i + chunkSize
          : payloads.length;
      await _client.from(table).upsert(payloads.sublist(i, end));
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAllPagedRows(
    String table,
    String userId, {
    String orderBy = 'id',
    bool ascending = true,
    int pageSize = 1000,
  }) async {
    final rows = <Map<String, dynamic>>[];
    var from = 0;
    while (true) {
      final res = await _client
          .from(table)
          .select()
          .eq('user_id', userId)
          .isFilter('deleted_at', null)
          .order(orderBy, ascending: ascending)
          .range(from, from + pageSize - 1);
      final batch = (res as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      rows.addAll(batch);
      if (batch.length < pageSize) {
        break;
      }
      from += pageSize;
    }
    return rows;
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
    // Deduplicate by normalized date (YYYY-MM-DD) and skip invalid/seed samples
    final byDay = <String, BodyMetric>{};
    for (final m in metrics) {
      final isSeedNote = m.notes == 'Inicio de seguimiento' ||
          m.notes == 'Buen progreso' ||
          m.notes == 'Ajuste calórico';
      if (isSeedNote || m.weightKg <= 0 || m.weightKg > 400) continue;
      final day = normalizeDateKey(m.day);
      if (day.isEmpty) continue;
      byDay[day] = m;
    }

    if (byDay.isEmpty) return;

    final payloads = byDay.values.map((m) {
      return buildBodyWeightPayload(
        userId: userId,
        day: m.day,
        weightKg: m.weightKg,
        notes: m.notes,
      );
    }).toList();

    try {
      await _client
          .from('tf_body_weights')
          .upsert(payloads, onConflict: 'user_id,date');
    } catch (e, st) {
      debugPrint(
        'SupabaseSyncService._pushBodyWeights tf_body_weights error: $e\n$st',
      );
      try {
        await _client
            .from('body_weight_entries')
            .upsert(payloads, onConflict: 'user_id,date');
      } catch (e2) {
        debugPrint(
          'SupabaseSyncService._pushBodyWeights body_weight_entries error: $e2',
        );
        try {
          await _client
              .from('weight_logs')
              .upsert(payloads, onConflict: 'user_id,date');
        } catch (e3) {
          debugPrint(
            'SupabaseSyncService._pushBodyWeights weight_logs error: $e3',
          );
        }
      }
    }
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

  /// Compares `updatedAt` timestamps so an older remote profile never
  /// overwrites more recent local profile or custom macro edits.
  static ({UserProfile profile, NutritionGoal goal, bool shouldPush})
      resolveProfileSyncDecision({
    required UserProfile? localProfile,
    required NutritionGoal localGoal,
    required UserProfile? remoteProfile,
    required NutritionGoal? remoteGoal,
    required String userId,
    String? userEmail,
  }) {
    if (remoteProfile == null) {
      return (
        profile: localProfile ?? _defaultProfile(userId, userEmail),
        goal: localGoal,
        shouldPush: true,
      );
    }

    final bool localIsDefault = localProfile == null ||
        (!localProfile.onboardingCompleted &&
            localProfile.displayName == 'Atleta' &&
            localProfile.updatedAt == null);

    final localUpdated = localProfile?.updatedAt?.toUtc();
    final remoteUpdated = remoteProfile.updatedAt?.toUtc();
    final bool localIsStrictlyNewer = !localIsDefault &&
        localUpdated != null &&
        (remoteUpdated == null || localUpdated.isAfter(remoteUpdated));

    final bool remoteHasData = remoteProfile.displayName != 'Atleta' ||
        remoteProfile.onboardingCompleted ||
        remoteProfile.bio.isNotEmpty ||
        remoteProfile.photoUrl.isNotEmpty ||
        remoteUpdated != null;

    final bool remoteUnfinishedLocalDraft = localProfile != null &&
        !localIsDefault &&
        !localProfile.onboardingCompleted &&
        !remoteProfile.onboardingCompleted;

    if (localIsStrictlyNewer ||
        (!localIsDefault && !remoteHasData) ||
        remoteUnfinishedLocalDraft) {
      return (
        profile: localProfile,
        goal: localGoal,
        shouldPush: true,
      );
    }

    final adoptedProfile =
        (remoteProfile.weightKg <= 0 && (localProfile?.weightKg ?? 0) > 0)
            ? remoteProfile.copyWith(weightKg: localProfile!.weightKg)
            : remoteProfile;
    final calculated = calculateNutritionGoal(adoptedProfile);
    final NutritionGoal adoptedGoal;
    if (remoteGoal != null) {
      final differsFromFormula = remoteGoal.calories != calculated.calories ||
          remoteGoal.proteinG != calculated.proteinG ||
          remoteGoal.carbsG != calculated.carbsG ||
          remoteGoal.fatG != calculated.fatG ||
          remoteGoal.waterMl != calculated.waterMl;
      adoptedGoal = remoteGoal.copyWith(
        isCustom: remoteGoal.isCustom || (remoteGoal.audit == null && differsFromFormula),
        audit: remoteGoal.audit ?? calculated.audit,
      );
    } else {
      adoptedGoal = calculated;
    }
    return (
      profile: adoptedProfile,
      goal: adoptedGoal,
      shouldPush: false,
    );
  }

  Future<UserProfile?> fetchRemoteProfile(
    String userId, {
    double fallbackWeightKg = 75.0,
  }) async {
    try {
      Map<String, dynamic>? res;
      try {
        res = await _client
            .from('tf_profiles')
            .select()
            .eq('user_id', userId)
            .isFilter('deleted_at', null)
            .maybeSingle();
      } catch (e, st) {
        debugPrint(
          'SupabaseSyncService.fetchRemoteProfile tf_profiles error: $e\n$st',
        );
        try {
          res = await _client
              .from('profiles')
              .select()
              .eq('user_id', userId)
              .isFilter('deleted_at', null)
              .maybeSingle();
        } catch (e2, st2) {
          debugPrint(
            'SupabaseSyncService.fetchRemoteProfile profiles fallback error: $e2\n$st2',
          );
        }
      }

      if (res == null) {
        try {
          res = await _client
              .from('profiles')
              .select()
              .eq('user_id', userId)
              .isFilter('deleted_at', null)
              .maybeSingle();
        } catch (e, st) {
          debugPrint(
            'SupabaseSyncService.fetchRemoteProfile profiles error: $e\n$st',
          );
        }
      }

      if (res == null) return null;

      final sexStr = res['sex'] as String?;
      final goalStr = res['goal'] as String?;
      final levelStr = res['level'] as String?;
      final actStr = res['activity_level'] as String?;

      final rawWeight = (res['weight_kg'] as num?)?.toDouble() ??
          (res['target_weight_kg'] as num?)?.toDouble();
      final weight =
          (rawWeight != null && rawWeight > 0) ? rawWeight : fallbackWeightKg;

      final hasExplicitOnboarding = res['onboarding_completed'] is bool;
      final isUntouchedTriggerStub = isUntouchedServerDefaultProfileRow(res);
      final hasMeaningfulProfile = !isUntouchedTriggerStub &&
          res['updated_at'] != null &&
          ((res['weight_kg'] as num?)?.toDouble() ?? 0) > 0 &&
          ((res['height_cm'] as num?)?.toDouble() ?? 0) > 0;
      final resolvedOnboardingCompleted = isUntouchedTriggerStub
          ? false
          : (hasExplicitOnboarding
              ? res['onboarding_completed'] as bool
              : hasMeaningfulProfile);

      return UserProfile(
        id: userId,
        email: res['email'] as String? ?? '',
        displayName: res['display_name'] as String? ?? 'Atleta',
        username: res['username'] as String? ?? 'atleta',
        bio: res['bio'] as String? ?? '',
        photoUrl: res['photo_url'] as String? ?? '',
        sex: Sex.values.asNameMap()[sexStr] ?? Sex.other,
        age: (res['age'] as num?)?.toInt() ?? 28,
        heightCm: (res['height_cm'] as num?)?.toDouble() ?? 175.0,
        weightKg: weight,
        goal: FitnessGoal.values.asNameMap()[goalStr] ?? FitnessGoal.recomposition,
        goalPace: GoalPace.values.asNameMap()[res['goal_pace'] as String?] ??
            GoalPace.moderate,
        level: TrainingLevel.values.asNameMap()[levelStr] ?? TrainingLevel.intermediate,
        activityLevel: ActivityLevel.values.asNameMap()[actStr] ?? ActivityLevel.moderate,
        trainingDaysPerWeek: (res['training_days_per_week'] as num?)?.toInt() ?? 4,
        trainingTime: res['training_time'] as String? ?? '18:30',
        isPrivate: true,
        onboardingCompleted: resolvedOnboardingCompleted,
        exerciseLanguage: ExerciseCatalogLanguage.spanish,
        updatedAt: DateTime.tryParse(res['updated_at']?.toString() ?? ''),
      );
    } catch (e, st) {
      debugPrint('SupabaseSyncService.fetchRemoteProfile outer error: $e\n$st');
      return null;
    }
  }

  Future<NutritionGoal?> fetchRemoteNutritionGoal(String userId) async {
    try {
      Map<String, dynamic>? res;
      try {
        res = await _client
            .from('tf_profiles')
            .select(
                'calories_goal, protein_goal_g, carbs_goal_g, fat_goal_g, water_goal_ml, nutrition_metadata')
            .eq('user_id', userId)
            .maybeSingle();
      } catch (e, st) {
        debugPrint(
          'SupabaseSyncService.fetchRemoteNutritionGoal tf_profiles extended error: $e\n$st',
        );
        try {
          res = await _client
              .from('tf_profiles')
              .select(
                  'calories_goal, protein_goal_g, carbs_goal_g, fat_goal_g, water_goal_ml')
              .eq('user_id', userId)
              .maybeSingle();
        } catch (eBase, stBase) {
          debugPrint(
            'SupabaseSyncService.fetchRemoteNutritionGoal tf_profiles base error: $eBase\n$stBase',
          );
          try {
            res = await _client
                .from('profiles')
                .select(
                    'calories_goal, protein_goal_g, carbs_goal_g, fat_goal_g, water_goal_ml')
                .eq('user_id', userId)
                .maybeSingle();
          } catch (e2, st2) {
            debugPrint(
              'SupabaseSyncService.fetchRemoteNutritionGoal profiles fallback error: $e2\n$st2',
            );
          }
        }
      }

      if (res == null) {
        try {
          res = await _client
              .from('profiles')
              .select(
                  'calories_goal, protein_goal_g, carbs_goal_g, fat_goal_g, water_goal_ml')
              .eq('user_id', userId)
              .maybeSingle();
        } catch (e, st) {
          debugPrint(
            'SupabaseSyncService.fetchRemoteNutritionGoal profiles error: $e\n$st',
          );
        }
      }

      if (res == null) return null;
      final calories = (res['calories_goal'] as num?)?.toInt();
      final proteinG = (res['protein_goal_g'] as num?)?.toInt();
      final carbsG = (res['carbs_goal_g'] as num?)?.toInt();
      final fatG = (res['fat_goal_g'] as num?)?.toInt();
      final waterMl = (res['water_goal_ml'] as num?)?.toInt();
      if (calories == null &&
          proteinG == null &&
          carbsG == null &&
          fatG == null &&
          waterMl == null) {
        return null;
      }

      final rawMeta = res['nutrition_metadata'];
      NutritionAudit? parsedAudit;
      bool parsedIsCustom = false;
      if (rawMeta is Map) {
        final metaMap = Map<String, dynamic>.from(rawMeta);
        parsedIsCustom = metaMap['isCustom'] as bool? ?? false;
        if (metaMap.containsKey('formula')) {
          parsedAudit = NutritionAudit.fromJson(metaMap);
        }
      }

      return NutritionGoal(
        calories: calories ?? 2400,
        proteinG: proteinG ?? 150,
        carbsG: carbsG ?? 290,
        fatG: fatG ?? 70,
        waterMl: waterMl ?? 2600,
        isCustom: parsedIsCustom,
        audit: parsedAudit,
      );
    } catch (e, st) {
      debugPrint(
        'SupabaseSyncService.fetchRemoteNutritionGoal outer error: $e\n$st',
      );
      return null;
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
      final sessionsRes = await _fetchAllPagedRows(
        'tf_workout_sessions',
        userId,
        orderBy: 'started_at',
        ascending: false,
      );

      final setsRes = await _fetchAllPagedRows(
        'tf_workout_sets',
        userId,
        orderBy: 'id',
        ascending: true,
      );

      final setsBySession = <String, List<WorkoutSetEntry>>{};
      for (final row in setsRes) {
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
              ? DateTime.tryParse(row['completed_at'] as String)?.toLocal()
              : null,
        );
        setsBySession.putIfAbsent(sId, () => []).add(entry);
      }

      for (final entryList in setsBySession.values) {
        entryList.sort((a, b) {
          final warmupCmp = (a.isWarmup ? 0 : 1).compareTo(b.isWarmup ? 0 : 1);
          if (warmupCmp != 0) return warmupCmp;
          return a.setNumber.compareTo(b.setNumber);
        });
      }

      final localById = <String, WorkoutSession>{
        for (final s in local) s.id: s,
      };

      final remoteSessions = <WorkoutSession>[];
      for (final row in sessionsRes) {
        final id = row['id'] as String;
        final privacyStr = row['privacy'] as String? ?? 'privateOnly';
        final privacy = WorkoutPrivacy.values.asNameMap()[privacyStr] ??
            WorkoutPrivacy.privateOnly;
        final pulledSets = setsBySession[id] ?? const <WorkoutSetEntry>[];
        final preservedSets = pulledSets.isNotEmpty
            ? pulledSets
            : (localById[id]?.sets ?? const <WorkoutSetEntry>[]);

        final existingLocal = localById[id];
        remoteSessions.add(WorkoutSession(
          id: id,
          routineId: row['routine_id'] as String? ?? '',
          routineName: row['routine_name'] as String? ?? 'Entrenamiento',
          startedAt:
              DateTime.tryParse(row['started_at'] as String? ?? '')?.toLocal() ??
                  DateTime.now(),
          completedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'] as String)?.toLocal()
              : null,
          sets: preservedSets,
          notes: row['notes'] as String? ?? '',
          photoPath: row['photo_path'] as String? ?? '',
          comment: existingLocal?.comment ?? '',
          privacy: privacy,
          exerciseRepRanges: existingLocal?.exerciseRepRanges ?? const {},
          weightedExerciseIds: existingLocal?.weightedExerciseIds ?? const [],
        ));
      }

      final map = <String, WorkoutSession>{...localById};
      for (final s in remoteSessions) {
        map[s.id] = s;
      }
      final merged = map.values.toList();
      return recomputeAllSessionPersonalRecords(merged);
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
        if (m.id != 'seed-meal-1' && m.id != 'seed-meal-2') {
          map[m.id] = m;
        }
      }
      for (final m in remoteList) {
        if (m.id != 'seed-meal-1' && m.id != 'seed-meal-2') {
          map[m.id] = m;
        }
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
          loggedAt: DateTime.tryParse(row['created_at'] as String? ?? '')
                  ?.toLocal() ??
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

  Future<List<BodyMetric>> pullBodyWeights(String userId) async {
    try {
      List<dynamic> res;
      try {
        res = await _client
            .from('tf_body_weights')
            .select()
            .eq('user_id', userId)
            .isFilter('deleted_at', null)
            .order('date', ascending: true);
      } catch (e, st) {
        debugPrint(
          'SupabaseSyncService.pullBodyWeights tf_body_weights error: $e\n$st',
        );
        try {
          res = await _client
              .from('body_weight_entries')
              .select()
              .eq('user_id', userId)
              .isFilter('deleted_at', null)
              .order('date', ascending: true);
        } catch (e2) {
          debugPrint(
            'SupabaseSyncService.pullBodyWeights body_weight_entries error: $e2',
          );
          try {
            res = await _client
                .from('weight_logs')
                .select()
                .eq('user_id', userId)
                .isFilter('deleted_at', null)
                .order('date', ascending: true);
          } catch (e3) {
            debugPrint(
              'SupabaseSyncService.pullBodyWeights weight_logs error: $e3',
            );
            return const [];
          }
        }
      }

      return parseBodyWeightRows(res);
    } catch (e, st) {
      debugPrint('SupabaseSyncService.pullBodyWeights outer error: $e\n$st');
      return const [];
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

  /// Detects rows created exclusively by the Postgres `handle_tf_new_user()`
  /// trigger when `tf_profiles.onboarding_completed` still defaults to `true`
  /// on un-migrated databases.
  static bool isUntouchedServerDefaultProfileRow(Map<String, dynamic> row) {
    if (row['onboarding_completed'] != true) return false;
    if (row['nutrition_metadata'] != null) return false;
    if ((row['bio'] ?? '').toString().trim().isNotEmpty) return false;
    if ((row['photo_url'] ?? '').toString().trim().isNotEmpty) return false;

    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    final updatedAt = DateTime.tryParse(row['updated_at']?.toString() ?? '');
    if (createdAt == null || updatedAt == null) return false;
    if (updatedAt.difference(createdAt).abs().inSeconds > 2) return false;

    final age = (row['age'] as num?)?.toInt();
    final heightCm = (row['height_cm'] as num?)?.toDouble();
    final weightKg = (row['weight_kg'] as num?)?.toDouble();
    final trainingDays = (row['training_days_per_week'] as num?)?.toInt();
    final caloriesGoal = (row['calories_goal'] as num?)?.toInt();
    final proteinGoal = (row['protein_goal_g'] as num?)?.toInt();
    final carbsGoal = (row['carbs_goal_g'] as num?)?.toInt();
    final fatGoal = (row['fat_goal_g'] as num?)?.toInt();
    final waterGoal = (row['water_goal_ml'] as num?)?.toInt();

    return age == 28 &&
        heightCm == 175 &&
        weightKg == 70 &&
        trainingDays == 4 &&
        caloriesGoal == 2400 &&
        proteinGoal == 150 &&
        carbsGoal == 290 &&
        fatGoal == 70 &&
        waterGoal == 2600 &&
        (row['sex'] == null || row['sex'] == 'other') &&
        (row['goal'] == null || row['goal'] == 'recomposition') &&
        (row['level'] == null || row['level'] == 'intermediate') &&
        (row['activity_level'] == null || row['activity_level'] == 'moderate');
  }

  /// Returns whether a [PostgrestException] indicates that the
  /// `tf_delete_own_account` RPC is not deployed or exposed in Supabase.
  static bool isMissingDeleteAccountRpcError(PostgrestException error) {
    if (error.code == 'PGRST202' || error.code == '42883') {
      return true;
    }
    final msg = error.message.toLowerCase();
    return msg.contains('tf_delete_own_account') &&
        (msg.contains('could not find') || msg.contains('does not exist'));
  }

  /// Atomically deletes all cloud data and the authenticated `auth.users`
  /// record via the `tf_delete_own_account` RPC without leaving partial state.
  Future<AccountDeletionResult> deleteAccountAndData() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const AccountDeletionResult(status: AccountDeletionStatus.deleted);
    }

    Future<void> invokeRpc() async {
      await _client.rpc('tf_delete_own_account');
    }

    try {
      if (_client.auth.currentSession?.isExpired == true) {
        try {
          await _client.auth.refreshSession();
        } catch (e) {
          debugPrint(
            'SupabaseSyncService.deleteAccountAndData refreshSession warning: $e',
          );
        }
      }
      await invokeRpc();
      return const AccountDeletionResult(status: AccountDeletionStatus.deleted);
    } on PostgrestException catch (e, st) {
      if (e.code == 'PGRST301') {
        try {
          await _client.auth.refreshSession();
          await invokeRpc();
          return const AccountDeletionResult(
            status: AccountDeletionStatus.deleted,
          );
        } on PostgrestException catch (retryErr, retrySt) {
          debugPrint(
            'SupabaseSyncService.deleteAccountAndData retry PostgrestException (${retryErr.code}): ${retryErr.message}\n$retrySt',
          );
          if (isMissingDeleteAccountRpcError(retryErr)) {
            return AccountDeletionResult(
              status: AccountDeletionStatus.authRpcUnavailable,
              errorDetail: retryErr.message,
            );
          }
          final detail = (retryErr.code != null && retryErr.code!.isNotEmpty)
              ? '${retryErr.code}: ${retryErr.message}'
              : retryErr.message;
          return AccountDeletionResult(
            status: AccountDeletionStatus.failed,
            errorDetail: detail,
          );
        } catch (retryOther, retrySt) {
          debugPrint(
            'SupabaseSyncService.deleteAccountAndData retry error: $retryOther\n$retrySt',
          );
          return AccountDeletionResult(
            status: AccountDeletionStatus.failed,
            errorDetail: retryOther.toString(),
          );
        }
      }
      debugPrint(
        'SupabaseSyncService.deleteAccountAndData PostgrestException (${e.code}): ${e.message}\n$st',
      );
      if (isMissingDeleteAccountRpcError(e)) {
        return AccountDeletionResult(
          status: AccountDeletionStatus.authRpcUnavailable,
          errorDetail: e.message,
        );
      }
      final detail = (e.code != null && e.code!.isNotEmpty)
          ? '${e.code}: ${e.message}'
          : e.message;
      return AccountDeletionResult(
        status: AccountDeletionStatus.failed,
        errorDetail: detail,
      );
    } catch (e, st) {
      debugPrint('SupabaseSyncService.deleteAccountAndData error: $e\n$st');
      return AccountDeletionResult(
        status: AccountDeletionStatus.failed,
        errorDetail: e.toString(),
      );
    }
  }

  Future<void> softDelete(String table, String id) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      await _client
          .from(table)
          .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', id)
          .eq('user_id', user.id);
    } catch (_) {}
  }

  /// Marks all workout sets and sessions of the active user as deleted in
  /// Supabase so cleared history never reappears after syncing.
  Future<void> deleteAllWorkoutHistory() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      final deletedAtIso = DateTime.now().toUtc().toIso8601String();
      await _client
          .from('tf_workout_sets')
          .update({'deleted_at': deletedAtIso})
          .eq('user_id', user.id)
          .isFilter('deleted_at', null);
      await _client
          .from('tf_workout_sessions')
          .update({'deleted_at': deletedAtIso})
          .eq('user_id', user.id)
          .isFilter('deleted_at', null);
    } catch (_) {}
  }
}
