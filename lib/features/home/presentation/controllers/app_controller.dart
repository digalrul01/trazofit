import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/data/app_repository.dart';
import '../../../../core/export/data_export_service.dart';
import '../../../../core/import/hevy_csv_importer.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/nutrition_engine.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/supabase/supabase_sync_service.dart';
import '../../../routines/domain/routine_templates.dart';
import '../../../workout_session/domain/workout_celebration_logic.dart';

final appRepositoryProvider = Provider<AppRepository>((ref) {
  return IsarAppRepository();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final trazofitControllerProvider =
    StateNotifierProvider<TrazofitController, AppState>((ref) {
      final controller = TrazofitController(
        repository: ref.watch(appRepositoryProvider),
        notifications: ref.watch(notificationServiceProvider),
        supabaseClient: ref.watch(supabaseClientProvider),
        authRedirectUrl: ref.watch(appConfigProvider).authRedirectUrl,
      );
      unawaited(controller.load());
      return controller;
    });

/// Wall-clock provider used by [RestTimerController] so elapsed rest time is
/// always computed against real time and remains deterministic in tests.
final restTimerClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => clock.now(),
);

typedef ActiveWorkoutNotificationKey = ({
  bool hasActiveSession,
  String? exerciseName,
  int setNumber,
  int totalExerciseSets,
  int completedSets,
  String languageCode,
});

WorkoutSetEntry? _resolveNotificationTargetSet(WorkoutSession session) {
  final lastCompletedIndex = session.sets.lastIndexWhere(
    (set) => set.completed,
  );
  return session.sets
          .skip(lastCompletedIndex + 1)
          .where((set) => !set.completed)
          .firstOrNull ??
      session.sets.where((set) => !set.completed).firstOrNull ??
      session.sets.lastOrNull;
}

final activeWorkoutNotificationSyncProvider = Provider<void>((ref) {
  void sync() {
    unawaited(
      ref.read(restTimerProvider.notifier).syncActiveWorkoutNotification(),
    );
  }

  ref.listen<ActiveWorkoutNotificationKey>(
    trazofitControllerProvider.select((state) {
      final languageCode =
          (state.profile?.exerciseLanguage ?? state.deviceLanguage).code;
      final session = state.activeSession;
      if (session == null) {
        return (
          hasActiveSession: false,
          exerciseName: null,
          setNumber: 0,
          totalExerciseSets: 0,
          completedSets: 0,
          languageCode: languageCode,
        );
      }
      final nextSet = _resolveNotificationTargetSet(session);
      final totalExerciseSets = nextSet == null
          ? 0
          : session.sets
                .where((set) => set.exerciseId == nextSet.exerciseId)
                .length;
      return (
        hasActiveSession: true,
        exerciseName: nextSet?.exerciseName,
        setNumber: nextSet?.setNumber ?? 0,
        totalExerciseSets: totalExerciseSets,
        completedSets: session.completedSets,
        languageCode: languageCode,
      );
    }),
    (_, _) => sync(),
    fireImmediately: true,
  );

  ref.listen<(bool, int?)>(
    restTimerProvider.select(
      (rest) => (rest.running, rest.targetEndTime?.millisecondsSinceEpoch),
    ),
    (_, _) => sync(),
    fireImmediately: false,
  );
});

final restTimerProvider =
    StateNotifierProvider<RestTimerController, RestTimerState>((ref) {
      return RestTimerController(
        ref.watch(notificationServiceProvider),
        ref,
        now: ref.watch(restTimerClockProvider),
      );
    });

class TrazofitController extends StateNotifier<AppState> {
  TrazofitController({
    required AppRepository repository,
    required NotificationService notifications,
    required SupabaseClient? supabaseClient,
    required String authRedirectUrl,
    SupabaseSyncService? syncService,
  }) : _repository = repository,
       _notifications = notifications,
       _supabaseClient = supabaseClient,
       _syncService =
           syncService ??
           (supabaseClient != null
               ? SupabaseSyncService(supabaseClient)
               : null),
       _authRedirectUrl = authRedirectUrl,
       super(AppState.loading());

  final AppRepository _repository;
  final NotificationService _notifications;
  final SupabaseClient? _supabaseClient;
  final SupabaseSyncService? _syncService;
  final String _authRedirectUrl;
  final _uuid = const Uuid();
  Timer? _syncTimer;
  Future<void>? _loadFuture;
  Future<void>? _syncFuture;
  Future<void> _saveQueue = Future<void>.value();
  int _localMutationVersion = 0;
  bool _notificationPermissionDeniedAlerted = false;

  Future<void> _cancelOrphanActiveWorkoutNotification() async {
    try {
      await _notifications.cancelActiveWorkout();
    } catch (error) {
      debugPrint('Could not cancel orphan active workout notification: $error');
    }
  }

  static const _deviceLanguagePrefKey = 'trazofit_app_language';
  static const _weightUnitPrefKey = 'trazofit_weight_unit';
  static const _distanceUnitPrefKey = 'trazofit_distance_unit';

  Future<void> _saveDeviceLanguage(ExerciseCatalogLanguage language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_deviceLanguagePrefKey, language.code);
    } catch (_) {}
  }

  Future<void> _saveWeightUnit(WeightUnit unit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_weightUnitPrefKey, unit.name);
    } catch (_) {}
  }

  Future<void> _saveDistanceUnit(DistanceUnit unit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_distanceUnitPrefKey, unit.name);
    } catch (_) {}
  }

  AppState _cleanSignedOutSnapshot() {
    return AppState.cleanSignedOut(
      exercises: state.exercises,
      notificationSettings: state.notificationSettings,
      foodScoringMode: state.foodScoringMode,
      deviceLanguage: state.deviceLanguage,
      weightUnit: state.weightUnit,
      distanceUnit: state.distanceUnit,
    );
  }

  Future<void> load() {
    final inFlight = _loadFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performLoad();
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  Future<void> _performLoad() async {
    final versionAtStart = _localMutationVersion;
    final results = await Future.wait<Object?>([
      _repository.load(),
      SharedPreferences.getInstance().then<SharedPreferences?>((p) => p).catchError((_) => null),
    ]);
    final loaded = results[0]! as AppState;
    final prefs = results[1] as SharedPreferences?;

    final langCode = prefs?.getString(_deviceLanguagePrefKey);
    final savedLang = langCode == ExerciseCatalogLanguage.english.code
        ? ExerciseCatalogLanguage.english
        : (langCode == ExerciseCatalogLanguage.spanish.code
              ? ExerciseCatalogLanguage.spanish
              : null);
    final weightUnitRaw = prefs?.getString(_weightUnitPrefKey);
    final savedWeightUnit = weightUnitRaw == WeightUnit.lbs.name
        ? WeightUnit.lbs
        : (weightUnitRaw == WeightUnit.kg.name ? WeightUnit.kg : null);
    final distanceUnitRaw = prefs?.getString(_distanceUnitPrefKey);
    final savedDistanceUnit = distanceUnitRaw == DistanceUnit.mi.name
        ? DistanceUnit.mi
        : (distanceUnitRaw == DistanceUnit.km.name ? DistanceUnit.km : null);

    final effectiveLanguage =
        savedLang ?? loaded.profile?.exerciseLanguage ?? loaded.deviceLanguage;
    final effectiveWeightUnit =
        savedWeightUnit ?? loaded.profile?.weightUnit ?? loaded.weightUnit;
    final effectiveDistanceUnit =
        savedDistanceUnit ??
        loaded.profile?.distanceUnit ??
        loaded.distanceUnit;

    AuthMode initialAuthMode;
    if (_supabaseClient != null) {
      final user = _supabaseClient.auth.currentUser;
      if (user != null && _isSupabaseEmailVerified(user)) {
        initialAuthMode = AuthMode.signedIn;
      } else if (user != null && !_isSupabaseEmailVerified(user)) {
        initialAuthMode = AuthMode.pendingVerification;
      } else {
        initialAuthMode = AuthMode.signedOut;
      }
    } else {
      initialAuthMode = loaded.authMode == AuthMode.signedOut
          ? AuthMode.signedOut
          : AuthMode.signedIn;
    }

    if (initialAuthMode == AuthMode.signedOut) {
      state = AppState.cleanSignedOut(
        exercises: loaded.exercises,
        notificationSettings: loaded.notificationSettings,
        foodScoringMode: loaded.foodScoringMode,
        deviceLanguage: effectiveLanguage,
        weightUnit: effectiveWeightUnit,
        distanceUnit: effectiveDistanceUnit,
      );
      unawaited(_cancelOrphanActiveWorkoutNotification());
      return;
    }

    final profile =
        (loaded.profile ??
                _newProfile(email: 'user@trazofit.local', name: 'Atleta'))
            .copyWith(
              exerciseLanguage: effectiveLanguage,
              weightUnit: effectiveWeightUnit,
              distanceUnit: effectiveDistanceUnit,
            );

    final cleanedCustomMeals = loaded.customMeals
        .where((m) => m.id != 'seed-meal-1' && m.id != 'seed-meal-2')
        .toList();

    final nextState = loaded.copyWith(
      bootstrapped: true,
      authMode: initialAuthMode,
      profile: profile,
      customMeals: cleanedCustomMeals,
      deviceLanguage: effectiveLanguage,
      weightUnit: effectiveWeightUnit,
      distanceUnit: effectiveDistanceUnit,
      clearPendingVerificationEmail:
          initialAuthMode != AuthMode.pendingVerification,
      clearError: true,
    );

    // Emit local state immediately so the first useful screen renders without waiting for cloud sync.
    if (_localMutationVersion == versionAtStart) {
      state = nextState;
    } else {
      state = nextState.copyWith(
        activeSession: state.activeSession ?? nextState.activeSession,
        routines: state.routines.isNotEmpty ? state.routines : nextState.routines,
      );
    }
    if (state.activeSession == null) {
      unawaited(_cancelOrphanActiveWorkoutNotification());
    }
    if (initialAuthMode == AuthMode.signedIn && _syncService != null) {
      final versionBeforeSync = _localMutationVersion;
      final syncedState = await _syncDraftWithSupabase(state);
      if (!state.isAuthenticated) {
        return;
      }
      if (_localMutationVersion != versionBeforeSync) {
        state = state.copyWith(
          isSyncing: false,
          lastSyncedAt: syncedState.lastSyncedAt ?? state.lastSyncedAt,
          syncError: syncedState.syncError,
          clearSyncError: syncedState.syncError == null,
        );
        _scheduleSync();
      } else {
        state = syncedState.copyWith(
          activeSession: state.activeSession ?? syncedState.activeSession,
          notificationPermissionPromptCount:
              state.notificationPermissionPromptCount,
        );
        await _enqueueSave(state.copyWith(bootstrapped: true));
      }
      if (state.activeSession == null) {
        unawaited(_cancelOrphanActiveWorkoutNotification());
      }
    }
  }

  void continueInOfflineMode() {
    final catalog = state.exercises.isNotEmpty
        ? state.exercises
        : seedExercises();
    final starterRoutines = state.routines.isNotEmpty
        ? state.routines
        : seedRoutines(catalog);
    final profile =
        (state.profile ??
                _newProfile(email: 'local@trazofit.local', name: 'Atleta'))
            .copyWith(
              exerciseLanguage: state.deviceLanguage,
              weightUnit: state.weightUnit,
              distanceUnit: state.distanceUnit,
            );
    state = state.copyWith(
      authMode: AuthMode.signedIn,
      exercises: catalog,
      routines: starterRoutines,
      profile: profile,
      clearPendingVerificationEmail: true,
      clearError: true,
    );
    unawaited(_persist());
  }

  Future<void> signInWithEmail(String email, String password) async {
    await _runAuthAction(() async {
      final normalizedEmail = email.trim();
      if (normalizedEmail.isEmpty || password.length < 6) {
        throw AuthException('Email valido y password de 6 caracteres.');
      }

      if (_supabaseClient != null) {
        final response = await _supabaseClient.auth.signInWithPassword(
          email: normalizedEmail,
          password: password,
        );
        final user = response.user ?? _supabaseClient.auth.currentUser;
        if (user != null && !_isSupabaseEmailVerified(user)) {
          await _supabaseClient.auth.signOut();
          await _repository.clear();
          state = _cleanSignedOutSnapshot().copyWith(
            authMode: AuthMode.pendingVerification,
            pendingVerificationEmail: normalizedEmail,
            noticeMessage:
                'Te hemos enviado el enlace de verificación. Revisa tu correo antes de entrar.',
          );
          await _repository.save(state);
          return;
        }
      }

      // Isolate accounts: drop any residual local state before pulling
      // only the authenticated user's records from Supabase, and only commit
      // signedIn state once sync resolves so AppRouter never flashes onboarding.
      await _repository.clear();
      var nextState = _cleanSignedOutSnapshot().copyWith(
        authMode: AuthMode.signedIn,
        clearPendingVerificationEmail: true,
        clearNotice: true,
        clearError: true,
      );
      nextState = await _syncDraftWithSupabase(nextState);
      if (nextState.profile == null) {
        nextState = nextState.copyWith(
          profile: _newProfile(
            email: normalizedEmail,
            name: normalizedEmail.split('@').first,
          ).copyWith(exerciseLanguage: nextState.deviceLanguage),
        );
      } else if (nextState.profile!.exerciseLanguage !=
          nextState.deviceLanguage) {
        nextState = nextState.copyWith(
          profile: nextState.profile!.copyWith(
            exerciseLanguage: nextState.deviceLanguage,
          ),
        );
      }
      state = nextState;
      await _repository.save(state);
    });
  }

  Future<void> registerWithEmail(String email, String password) async {
    await _runAuthAction(() async {
      final normalizedEmail = email.trim();
      if (normalizedEmail.isEmpty || password.length < 6) {
        throw AuthException('Email valido y password de 6 caracteres.');
      }

      User? signedUpUser;
      if (_supabaseClient != null) {
        final response = await _supabaseClient.auth.signUp(
          email: normalizedEmail,
          password: password,
          emailRedirectTo: _authRedirectUrl,
        );
        signedUpUser = response.user;
        if (signedUpUser != null && !_isSupabaseEmailVerified(signedUpUser)) {
          await _repository.clear();
          state = _cleanSignedOutSnapshot().copyWith(
            authMode: AuthMode.pendingVerification,
            pendingVerificationEmail: normalizedEmail,
            noticeMessage:
                'Cuenta creada. Te hemos mandado un correo para verificarla antes de iniciar sesión.',
          );
          await _repository.save(state);
          return;
        }
      }

      await _repository.clear();
      final cleanBase = _cleanSignedOutSnapshot();
      final profile =
          _newProfile(
            email: normalizedEmail,
            name: normalizedEmail.split('@').first,
          ).copyWith(
            id: signedUpUser?.id ?? _uuid.v4(),
            exerciseLanguage: state.deviceLanguage,
            onboardingCompleted: false,
            updatedAt: clock.now().toUtc(),
          );
      final nutritionGoal = calculateNutritionGoal(profile);

      var nextState = cleanBase.copyWith(
        authMode: AuthMode.signedIn,
        profile: profile,
        nutritionGoal: nutritionGoal,
        clearPendingVerificationEmail: true,
        clearNotice: true,
        clearError: true,
      );
      nextState = await _syncDraftWithSupabase(nextState);
      state = nextState;
      await _repository.save(state);
    });
  }

  Future<void> resendVerificationEmail() async {
    final email = state.pendingVerificationEmail?.trim() ?? '';
    if (email.isEmpty) {
      state = state.copyWith(
        errorMessage: 'No hay ningún correo pendiente de verificar.',
        clearNotice: true,
      );
      return;
    }

    await _runAuthAction(() async {
      if (_supabaseClient != null) {
        await _supabaseClient.auth.resend(
          type: OtpType.signup,
          email: email,
          emailRedirectTo: _authRedirectUrl,
        );
      }
      state = state.copyWith(
        authMode: AuthMode.pendingVerification,
        pendingVerificationEmail: email,
        noticeMessage: 'Te hemos reenviado el correo de verificación a $email.',
        clearError: true,
      );
      await _persist();
    });
  }

  Future<void> refreshAuthStatus() async {
    if (_supabaseClient == null) {
      return;
    }
    final user = _supabaseClient.auth.currentUser;
    if (user != null && _isSupabaseEmailVerified(user)) {
      final email =
          user.email ?? state.pendingVerificationEmail ?? 'user@trazofit.local';
      await _repository.clear();
      var nextState = _cleanSignedOutSnapshot().copyWith(
        authMode: AuthMode.signedIn,
        clearPendingVerificationEmail: true,
        noticeMessage: 'Correo verificado. Ya puedes entrenar.',
        clearError: true,
      );
      nextState = await _syncDraftWithSupabase(nextState);
      if (nextState.profile == null) {
        nextState = nextState.copyWith(
          profile: _newProfile(
            email: email,
            name: email.split('@').first,
          ).copyWith(exerciseLanguage: nextState.deviceLanguage),
        );
      }
      state = nextState;
      await _repository.save(state);
    }
  }

  Future<void> signInWithGoogle() async {
    await _runAuthAction(() async {
      if (_supabaseClient != null) {
        await _supabaseClient.auth.signInWithOAuth(OAuthProvider.google);
        return;
      }
      state = state.copyWith(
        authMode: AuthMode.signedIn,
        profile:
            state.profile ??
            _newProfile(email: 'google@trazofit.local', name: 'Google user'),
        clearError: true,
      );
      await _persist();
    });
  }

  Future<void> signInWithApple() async {
    await _runAuthAction(() async {
      if (_supabaseClient != null) {
        await _supabaseClient.auth.signInWithOAuth(OAuthProvider.apple);
        return;
      }
      state = state.copyWith(
        authMode: AuthMode.signedIn,
        profile:
            state.profile ??
            _newProfile(email: 'apple@trazofit.local', name: 'Apple user'),
        clearError: true,
      );
      await _persist();
    });
  }

  /// Signs out from Supabase, clears all local user data from Isar and
  /// SharedPreferences, and resets Riverpod state while keeping device prefs.
  Future<void> signOut() async {
    _syncTimer?.cancel();
    _notificationPermissionDeniedAlerted = false;
    if (_supabaseClient != null) {
      try {
        await _supabaseClient.auth.signOut();
      } catch (e, st) {
        debugPrint('TrazofitController.signOut Supabase error: $e\n$st');
      }
    }
    await _repository.clear();
    state = _cleanSignedOutSnapshot();
    await _repository.save(state);
  }

  Future<void> logout() => signOut();

  /// Permanently deletes the Supabase user account and cloud data (via RPC
  /// when signed in to Supabase) along with all local Isar and
  /// SharedPreferences data.
  ///
  /// Stops before clearing local state or signing out if cloud deletion
  /// fails so the active session is never left half-broken.
  Future<AccountDeletionResult> deleteAccount() async {
    final hasCloudUser =
        _supabaseClient != null && _supabaseClient.auth.currentUser != null;
    if (hasCloudUser) {
      if (_syncService == null) {
        return const AccountDeletionResult(
          status: AccountDeletionStatus.authRpcUnavailable,
        );
      }
      final result = await _syncService.deleteAccountAndData();
      if (!result.isSuccess) {
        return result;
      }
    }

    _syncTimer?.cancel();
    _notificationPermissionDeniedAlerted = false;
    if (_supabaseClient != null) {
      try {
        await _supabaseClient.auth.signOut(scope: SignOutScope.local);
      } catch (e, st) {
        debugPrint(
          'TrazofitController.deleteAccount local signOut error: $e\n$st',
        );
      }
    }
    await _repository.clear();
    state = _cleanSignedOutSnapshot();
    await _repository.save(state);
    return const AccountDeletionResult(status: AccountDeletionStatus.deleted);
  }

  Future<AppState> _syncDraftWithSupabase(AppState baseState) async {
    if (_syncService == null ||
        (!baseState.isAuthenticated && !_syncService.hasActiveUser)) {
      return baseState;
    }
    try {
      final syncedState = await _syncService.sync(baseState);
      return syncedState.copyWith(isSyncing: false, clearSyncError: true);
    } catch (e, st) {
      debugPrint('TrazofitController._syncDraftWithSupabase error: $e\n$st');
      return baseState.copyWith(
        isSyncing: false,
        syncError: 'Error al sincronizar con la nube.',
      );
    }
  }

  Future<void> syncWithSupabase() {
    final inFlight = _syncFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performSyncWithSupabase();
    _syncFuture = future;
    return future.whenComplete(() {
      if (identical(_syncFuture, future)) {
        _syncFuture = null;
      }
    });
  }

  Future<void> _performSyncWithSupabase() async {
    if (_syncService == null ||
        (!state.isAuthenticated && !_syncService.hasActiveUser)) {
      return;
    }
    final versionBeforeSync = _localMutationVersion;
    final snapshot = state;
    state = snapshot.copyWith(isSyncing: true, clearSyncError: true);
    final nextState = await _syncDraftWithSupabase(snapshot);
    if (!state.isAuthenticated && !_syncService.hasActiveUser) {
      return;
    }
    if (_localMutationVersion != versionBeforeSync) {
      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: nextState.lastSyncedAt ?? state.lastSyncedAt,
        syncError: nextState.syncError,
        clearSyncError: nextState.syncError == null,
      );
      _scheduleSync();
      return;
    }
    state = nextState.copyWith(
      activeSession: state.activeSession,
      notificationPermissionPromptCount:
          state.notificationPermissionPromptCount,
    );
    if (nextState.syncError == null) {
      await _enqueueSave(state.copyWith(bootstrapped: true));
    }
  }

  WorkoutSetEntry? getPreviousExerciseSet(String exerciseId, int setNumber) {
    final activeId = state.activeSession?.id;
    for (final session in state.completedSessions) {
      if (session.id == activeId) continue;
      final matchingSets = session.sets
          .where((s) => s.exerciseId == exerciseId && s.completed)
          .toList();
      if (matchingSets.isEmpty) continue;

      final match = matchingSets
          .where((s) => s.setNumber == setNumber)
          .firstOrNull;
      if (match != null) {
        return match;
      }
      return matchingSets.last;
    }
    return null;
  }

  Future<void> completeOnboarding({
    required String displayName,
    required Sex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required FitnessGoal goal,
    GoalPace goalPace = GoalPace.moderate,
    required TrainingLevel level,
    required ActivityLevel activityLevel,
    required int trainingDaysPerWeek,
    required String trainingTime,
    WeightUnit? weightUnit,
    DistanceUnit? distanceUnit,
    NutritionGoal? nutritionGoal,
  }) async {
    final effectiveWeightUnit = weightUnit ?? state.weightUnit;
    final effectiveDistanceUnit = distanceUnit ?? state.distanceUnit;
    unawaited(_saveWeightUnit(effectiveWeightUnit));
    unawaited(_saveDistanceUnit(effectiveDistanceUnit));
    final current =
        state.profile ??
        _newProfile(email: 'local@trazofit.app', name: displayName);
    final nowUtc = DateTime.now().toUtc();
    final profile = current.copyWith(
      displayName: displayName.trim().isEmpty ? 'Atleta' : displayName.trim(),
      username: _usernameFrom(
        displayName.trim().isEmpty ? 'atleta' : displayName,
      ),
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      goal: goal,
      goalPace: goalPace,
      level: level,
      activityLevel: activityLevel,
      trainingDaysPerWeek: trainingDaysPerWeek,
      trainingTime: trainingTime,
      weightUnit: effectiveWeightUnit,
      distanceUnit: effectiveDistanceUnit,
      onboardingCompleted: true,
      updatedAt: nowUtc,
    );
    final effectiveGoal = nutritionGoal ?? calculateNutritionGoal(profile);
    final today = dateKey(DateTime.now());
    state = state.copyWith(
      authMode: AuthMode.signedIn,
      profile: profile,
      nutritionGoal: effectiveGoal,
      weightUnit: effectiveWeightUnit,
      distanceUnit: effectiveDistanceUnit,
      bodyMetrics: [
        ...state.bodyMetrics.where((m) => m.day != today),
        BodyMetric(day: today, weightKg: weightKg),
      ],
      habits: _syncNutritionHabitTargets(state.habits, effectiveGoal),
      clearError: true,
    );
    await _persist();
    if (_syncService != null && state.isAuthenticated) {
      _syncTimer?.cancel();
      await _syncService.pushSingleBodyWeight(weightKg: weightKg, day: today);
      await _syncService.pushProfile(profile, effectiveGoal);
    }
  }

  Future<void> updateProfile(
    UserProfile profile, {
    NutritionGoal? nutritionGoal,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final stampedProfile = profile.copyWith(updatedAt: nowUtc);
    final nextGoal =
        nutritionGoal ??
        (state.nutritionGoal.isCustom
            ? state.nutritionGoal
            : calculateNutritionGoal(stampedProfile));

    final previousWeight = state.profile?.weightKg;
    final weightChanged =
        stampedProfile.weightKg > 0 &&
        (previousWeight == null ||
            (stampedProfile.weightKg - previousWeight).abs() > 0.01);
    final today = dateKey(DateTime.now());
    final nextBodyMetrics = weightChanged
        ? ([
            ...state.bodyMetrics.where((metric) => metric.day != today),
            BodyMetric(day: today, weightKg: stampedProfile.weightKg),
          ]..sort((a, b) => a.day.compareTo(b.day)))
        : state.bodyMetrics;

    state = state.copyWith(
      profile: stampedProfile,
      nutritionGoal: nextGoal,
      bodyMetrics: nextBodyMetrics,
      habits: _syncNutritionHabitTargets(state.habits, nextGoal),
      clearError: true,
    );
    await _repository.save(state.copyWith(bootstrapped: true));
    final syncService = _syncService;
    if (syncService != null &&
        (state.isAuthenticated || syncService.hasActiveUser)) {
      _syncTimer?.cancel();
      if (weightChanged) {
        await syncService.pushSingleBodyWeight(
          weightKg: stampedProfile.weightKg,
          day: today,
        );
      }
      await syncService.pushProfile(stampedProfile, nextGoal);
    }
  }

  Future<void> setAppLanguage(ExerciseCatalogLanguage language) async {
    unawaited(_saveDeviceLanguage(language));
    final current = state.profile;
    state = state.copyWith(
      deviceLanguage: language,
      profile: current?.copyWith(exerciseLanguage: language),
      clearError: true,
    );
    await _persist();
  }

  Future<void> setFoodScoringMode(FoodScoringMode mode) async {
    state = state.copyWith(foodScoringMode: mode);
    await _persist();
  }

  Future<void> setWeightUnit(WeightUnit unit) async {
    unawaited(_saveWeightUnit(unit));
    final current = state.profile;
    state = state.copyWith(
      weightUnit: unit,
      profile: current?.copyWith(weightUnit: unit),
      clearError: true,
    );
    await _persist();
  }

  Future<void> setDistanceUnit(DistanceUnit unit) async {
    unawaited(_saveDistanceUnit(unit));
    final current = state.profile;
    state = state.copyWith(
      distanceUnit: unit,
      profile: current?.copyWith(distanceUnit: unit),
      clearError: true,
    );
    await _persist();
  }

  Exercise? exerciseById(String id) {
    return state.exercises.where((exercise) => exercise.id == id).firstOrNull;
  }

  static String formatFallbackExerciseName(String exerciseId) {
    var raw = exerciseId.trim();
    if (raw.startsWith('hevy_')) {
      raw = raw.substring(5);
    }
    raw = raw.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (raw.isEmpty) {
      return 'Ejercicio';
    }
    return raw[0].toUpperCase() + raw.substring(1);
  }

  Exercise? resolveExercise(String exerciseId, {String? fallbackName}) {
    final catalogMatch = exerciseById(exerciseId);
    if (catalogMatch != null) {
      return catalogMatch;
    }
    final cleanedId = exerciseId.trim();
    if (cleanedId.isEmpty) {
      return null;
    }
    final resolvedName =
        (fallbackName != null && fallbackName.trim().isNotEmpty)
        ? fallbackName.trim()
        : formatFallbackExerciseName(cleanedId);
    return Exercise(
      id: cleanedId,
      name: resolvedName,
      muscleGroup: MuscleGroup.fullBody,
      type: ExerciseType.strength,
      description: '',
      equipment: cleanedId.startsWith('hevy_') ? 'Hevy' : '',
      instructions: const [],
      commonMistakes: const [],
      mediaLabel: '',
      imageAsset: '',
    );
  }

  Routine? routineById(String id) {
    return state.routines.where((routine) => routine.id == id).firstOrNull;
  }

  Future<void> saveRoutine(Routine routine) async {
    final exists = state.routines.any((item) => item.id == routine.id);
    final next = exists
        ? state.routines
              .map((item) => item.id == routine.id ? routine : item)
              .toList()
        : [...state.routines, routine];
    state = state.copyWith(routines: next, clearError: true);
    await _persist();
  }

  Future<void> deleteRoutine(String routineId) async {
    _syncService?.softDelete('tf_routines', routineId);
    state = state.copyWith(
      routines: state.routines
          .where((routine) => routine.id != routineId)
          .toList(),
    );
    await _persist();
  }

  Future<void> duplicateRoutine(String routineId) async {
    final routine = routineById(routineId);
    if (routine == null) {
      return;
    }
    final copy = routine.copyWith(
      id: _uuid.v4(),
      name: '${routine.name} copia',
      isTemplate: false,
      updatedAt: DateTime.now(),
      exercises: routine.exercises
          .map((item) => item.copyWith(id: _uuid.v4()))
          .toList(),
    );
    await saveRoutine(copy);
  }

  Future<Routine> createRoutineFromTemplate(
    RoutineTemplatePreset template,
  ) async {
    final isEnglish =
        (state.profile?.exerciseLanguage ?? state.deviceLanguage) ==
        ExerciseCatalogLanguage.english;
    final routine = buildRoutineFromTemplate(
      template: template,
      exercises: state.exercises,
      routineId: _uuid.v4(),
      generateEntryId: _uuid.v4,
      isEnglish: isEnglish,
    );
    await saveRoutine(routine);
    return routine;
  }

  Future<List<Routine>> saveGeneratedRoutines(List<Routine> routines) async {
    if (routines.isEmpty) return const [];
    final now = DateTime.now();
    final created = routines
        .map(
          (routine) => routine.copyWith(
            id: _uuid.v4(),
            isTemplate: false,
            updatedAt: now,
            exercises: routine.exercises
                .map((item) => item.copyWith(id: _uuid.v4()))
                .toList(),
          ),
        )
        .toList();
    state = state.copyWith(
      routines: [...state.routines, ...created],
      clearError: true,
    );
    await _persist();
    return created;
  }

  Future<Routine?> importStructuredRoutine(String rawText) async {
    final isEnglish =
        (state.profile?.exerciseLanguage ?? state.deviceLanguage) ==
        ExerciseCatalogLanguage.english;
    final routine = parseStructuredRoutineImport(
      rawText: rawText,
      exercises: state.exercises,
      routineId: _uuid.v4(),
      generateEntryId: _uuid.v4,
      isEnglish: isEnglish,
    );
    if (routine == null) {
      return null;
    }
    await saveRoutine(routine);
    return routine;
  }

  Future<WorkoutSession?> startWorkout(String routineId) async {
    if (!state.bootstrapped && _loadFuture != null) {
      await _loadFuture;
    }
    final routine = routineById(routineId);
    if (routine == null) {
      return null;
    }
    var permissionDeniedNotice = false;
    try {
      await _notifications.requestWorkoutNotificationPermission();
    } catch (error) {
      debugPrint('Could not request workout notification permission: $error');
    }
    try {
      if (!_notifications.lastWorkoutNotificationPermissionGranted &&
          !_notificationPermissionDeniedAlerted) {
        _notificationPermissionDeniedAlerted = true;
        permissionDeniedNotice = true;
      }
    } catch (_) {}
    final sets = <WorkoutSetEntry>[];
    final exerciseRepRanges = <String, WorkoutRepRange>{};
    final exerciseLanguage = state.profile?.exerciseLanguage.code ?? 'es';
    final orderedExercises = [...routine.exercises]
      ..sort((a, b) => a.order.compareTo(b.order));
    for (final item in orderedExercises) {
      final last = lastCompletedSetForExercise(item.exerciseId);
      final exercise = resolveExercise(
        item.exerciseId,
        fallbackName: last?.exerciseName,
      );
      if (exercise == null) {
        continue;
      }
      exerciseRepRanges[exercise.id] = WorkoutRepRange(
        min: item.targetRepsMin,
        max: item.targetRepsMax,
      );
      final total = item.warmupSets + item.workingSets;
      for (var index = 0; index < total; index++) {
        final warmup = index < item.warmupSets;
        sets.add(
          WorkoutSetEntry(
            id: _uuid.v4(),
            exerciseId: exercise.id,
            exerciseName: exercise.nameForLanguage(exerciseLanguage),
            setNumber: warmup ? (index + 1) : (index - item.warmupSets + 1),
            isWarmup: warmup,
            weightKg: warmup
                ? max<double>(0, (last?.weightKg ?? 0) * 0.55)
                : last?.weightKg ?? 0,
            reps: warmup
                ? max(5, item.targetRepsMax)
                : last?.reps ?? (item.hasRepRange ? 0 : item.targetRepsMax),
            restSeconds: item.restSeconds,
            completed: false,
            completedAt: null,
          ),
        );
      }
    }
    final session = WorkoutSession(
      id: _uuid.v4(),
      routineId: routine.id,
      routineName: routine.name,
      startedAt: DateTime.now(),
      completedAt: null,
      sets: sets,
      notes: '',
      exerciseRepRanges: exerciseRepRanges,
    );
    state = state.copyWith(
      activeSession: session,
      clearError: true,
      notificationPermissionPromptCount: permissionDeniedNotice
          ? state.notificationPermissionPromptCount + 1
          : state.notificationPermissionPromptCount,
    );
    await _persist();
    return session;
  }

  Future<void> updateWorkoutSet({
    required String setId,
    double? weightKg,
    int? reps,
  }) async {
    final session = state.activeSession;
    if (session == null) {
      return;
    }
    final sets = session.sets
        .map(
          (set) => set.id == setId
              ? set.copyWith(weightKg: weightKg, reps: reps)
              : set,
        )
        .toList();
    state = state.copyWith(activeSession: session.copyWith(sets: sets));
    await _persist();
  }

  bool _canCompleteWorkoutSet({
    required WorkoutSession session,
    required WorkoutSetEntry targetSet,
    required double weightKg,
    required int reps,
  }) {
    if (reps <= 0) {
      return false;
    }
    final exercise = exerciseById(targetSet.exerciseId);
    final isBodyweightOnly =
        exercise?.isBodyweight == true &&
        !session.weightedExerciseIds.contains(targetSet.exerciseId) &&
        !session.sets.any(
          (set) =>
              set.exerciseId == targetSet.exerciseId && set.weightKg > 0,
        );
    return isBodyweightOnly || weightKg > 0;
  }

  Future<int?> completeWorkoutSet(
    String setId,
    double weightKg,
    int reps,
  ) async {
    final session = state.activeSession;
    if (session == null) {
      return null;
    }
    final targetSet = session.sets.where((set) => set.id == setId).firstOrNull;
    if (targetSet == null ||
        targetSet.completed ||
        !_canCompleteWorkoutSet(
          session: session,
          targetSet: targetSet,
          weightKg: weightKg,
          reps: reps,
        )) {
      return null;
    }

    final completedAt = DateTime.now();
    final sets = session.sets
        .map(
          (set) => set.id == setId
              ? set.copyWith(
                  weightKg: weightKg,
                  reps: reps,
                  completed: true,
                  completedAt: completedAt,
                )
              : set,
        )
        .toList();
    state = state.copyWith(activeSession: session.copyWith(sets: sets));
    await _persist();
    return targetSet.restSeconds;
  }

  Future<int?> toggleSetCompleted(String setId) async {
    final session = state.activeSession;
    if (session == null) {
      return null;
    }
    final targetSet = session.sets.where((set) => set.id == setId).firstOrNull;
    if (targetSet == null) {
      return null;
    }
    if (!targetSet.completed &&
        !_canCompleteWorkoutSet(
          session: session,
          targetSet: targetSet,
          weightKg: targetSet.weightKg,
          reps: targetSet.reps,
        )) {
      return null;
    }
    int? restSeconds;
    final sets = session.sets.map((set) {
      if (set.id != setId) {
        return set;
      }
      final completed = !set.completed;
      if (completed) {
        restSeconds = set.restSeconds;
      }
      return set.copyWith(
        completed: completed,
        completedAt: completed ? DateTime.now() : null,
        clearCompletedAt: !completed,
      );
    }).toList();
    state = state.copyWith(activeSession: session.copyWith(sets: sets));
    await _persist();
    return restSeconds;
  }

  List<WorkoutSetEntry> _renumberExerciseSets(
    List<WorkoutSetEntry> sets,
    String exerciseId,
  ) {
    final matching = sets.where((s) => s.exerciseId == exerciseId).toList();
    final warmups = matching.where((s) => s.isWarmup).toList();
    final working = matching.where((s) => !s.isWarmup).toList();
    final orderedForExercise = <WorkoutSetEntry>[
      for (var i = 0; i < warmups.length; i++)
        warmups[i].copyWith(setNumber: i + 1),
      for (var i = 0; i < working.length; i++)
        working[i].copyWith(setNumber: i + 1),
    ];

    var inserted = false;
    final rebuilt = <WorkoutSetEntry>[];
    for (final s in sets) {
      if (s.exerciseId == exerciseId) {
        if (!inserted) {
          rebuilt.addAll(orderedForExercise);
          inserted = true;
        }
      } else {
        rebuilt.add(s);
      }
    }
    return rebuilt;
  }

  Future<void> toggleSetWarmup(String setId) async {
    final session = state.activeSession;
    if (session == null) return;
    String? targetExerciseId;
    final updated = session.sets.map((set) {
      if (set.id != setId) return set;
      targetExerciseId = set.exerciseId;
      return set.copyWith(isWarmup: !set.isWarmup);
    }).toList();
    if (targetExerciseId == null) return;
    final renumbered = _renumberExerciseSets(updated, targetExerciseId!);
    state = state.copyWith(activeSession: session.copyWith(sets: renumbered));
    await _persist();
  }

  Future<void> addWorkoutSet({
    required String exerciseId,
    bool isWarmup = false,
  }) async {
    final session = state.activeSession;
    if (session == null) return;
    final matching = session.sets
        .where((s) => s.exerciseId == exerciseId)
        .toList();
    final exercise = exerciseById(exerciseId);
    final exerciseLanguage =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final exerciseName =
        matching.firstOrNull?.exerciseName ??
        exercise?.nameForLanguage(exerciseLanguage);
    if (exerciseName == null) return;

    final lastWorking = matching.where((s) => !s.isWarmup).lastOrNull;
    final lastWarmup = matching.where((s) => s.isWarmup).lastOrNull;
    final lastCompleted = lastCompletedSetForExercise(exerciseId);
    final routine = routineById(session.routineId);
    final routineExercise = routine?.exercises
        .where((item) => item.exerciseId == exerciseId)
        .firstOrNull;
    final sessionRange = session.exerciseRepRanges[exerciseId];
    final hasRange =
        sessionRange?.isRange ?? routineExercise?.hasRepRange ?? false;
    final fallbackReps =
        sessionRange?.max ?? routineExercise?.targetRepsMax ?? 10;

    final double weightKg;
    final int reps;
    if (isWarmup) {
      final refWeight =
          lastWarmup?.weightKg ??
          ((lastWorking?.weightKg ?? lastCompleted?.weightKg ?? 0) * 0.55);
      weightKg = max<double>(0, refWeight);
      reps = lastWarmup?.reps ?? max(5, fallbackReps);
    } else {
      weightKg = lastWorking?.weightKg ?? lastCompleted?.weightKg ?? 0;
      reps =
          lastWorking?.reps ??
          lastCompleted?.reps ??
          (hasRange ? 0 : fallbackReps);
    }

    final newSet = WorkoutSetEntry(
      id: _uuid.v4(),
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      setNumber: 1,
      isWarmup: isWarmup,
      weightKg: weightKg,
      reps: reps,
      restSeconds:
          matching.firstOrNull?.restSeconds ??
          routineExercise?.restSeconds ??
          90,
      completed: false,
      completedAt: null,
    );

    final updated = [...session.sets];
    final lastIndex = updated.lastIndexWhere((s) => s.exerciseId == exerciseId);
    if (lastIndex >= 0) {
      updated.insert(lastIndex + 1, newSet);
    } else {
      updated.add(newSet);
    }

    final renumbered = _renumberExerciseSets(updated, exerciseId);
    state = state.copyWith(activeSession: session.copyWith(sets: renumbered));
    await _persist();
  }

  Future<void> addWorkoutExercise(Exercise exercise) async {
    final session = state.activeSession;
    if (session == null ||
        session.sets.any((set) => set.exerciseId == exercise.id)) {
      return;
    }

    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final previous = lastCompletedSetForExercise(exercise.id);
    const defaultWorkingSets = 3;
    const defaultReps = 10;
    const defaultRestSeconds = 90;
    final newSets = List.generate(
      defaultWorkingSets,
      (index) => WorkoutSetEntry(
        id: _uuid.v4(),
        exerciseId: exercise.id,
        exerciseName: exercise.nameForLanguage(language),
        setNumber: index + 1,
        isWarmup: false,
        weightKg: previous?.weightKg ?? 0,
        reps: previous?.reps ?? defaultReps,
        restSeconds: defaultRestSeconds,
        completed: false,
        completedAt: null,
      ),
    );
    final ranges = {
      ...session.exerciseRepRanges,
      exercise.id: const WorkoutRepRange(min: defaultReps, max: defaultReps),
    };
    state = state.copyWith(
      activeSession: session.copyWith(
        sets: [...session.sets, ...newSets],
        exerciseRepRanges: ranges,
      ),
    );
    await _persist();
  }

  Future<void> removeWorkoutSet(String setId) async {
    final session = state.activeSession;
    if (session == null) return;
    final target = session.sets.where((s) => s.id == setId).firstOrNull;
    if (target == null) return;
    final exerciseSetsCount = session.sets
        .where((s) => s.exerciseId == target.exerciseId)
        .length;
    if (exerciseSetsCount <= 1) return;
    final remaining = session.sets.where((s) => s.id != setId).toList();
    final renumbered = _renumberExerciseSets(remaining, target.exerciseId);
    state = state.copyWith(activeSession: session.copyWith(sets: renumbered));
    await _persist();
  }

  Future<void> restoreWorkoutSet(
    WorkoutSetEntry set, {
    required int originalIndex,
  }) async {
    final session = state.activeSession;
    if (session == null || session.sets.any((item) => item.id == set.id)) {
      return;
    }
    final sets = [...session.sets];
    sets.insert(originalIndex.clamp(0, sets.length).toInt(), set);
    final renumbered = _renumberExerciseSets(sets, set.exerciseId);
    state = state.copyWith(activeSession: session.copyWith(sets: renumbered));
    await _persist();
  }

  Future<void> updateWorkoutExerciseRest(
    String exerciseId,
    int restSeconds,
  ) async {
    final session = state.activeSession;
    if (session == null) return;
    final clamped = restSeconds.clamp(0, 600);
    final updated = session.sets
        .map(
          (set) => set.exerciseId == exerciseId
              ? set.copyWith(restSeconds: clamped)
              : set,
        )
        .toList();
    state = state.copyWith(activeSession: session.copyWith(sets: updated));
    await _persist();
  }

  Future<void> updateWorkoutExerciseRepRange({
    required String exerciseId,
    required int minReps,
    required int maxReps,
  }) async {
    final session = state.activeSession;
    if (session == null) return;
    final safeMin = minReps.clamp(1, 100);
    final safeMax = max(safeMin, maxReps.clamp(1, 100));
    final nextRanges = {
      ...session.exerciseRepRanges,
      exerciseId: WorkoutRepRange(min: safeMin, max: safeMax),
    };
    state = state.copyWith(
      activeSession: session.copyWith(exerciseRepRanges: nextRanges),
    );
    await _persist();
  }

  Future<void> setWorkoutExerciseWeighted({
    required String exerciseId,
    required bool weighted,
  }) async {
    final session = state.activeSession;
    if (session == null) return;
    final nextWeighted = {...session.weightedExerciseIds};
    var nextSets = session.sets;
    if (weighted) {
      nextWeighted.add(exerciseId);
    } else {
      nextWeighted.remove(exerciseId);
      nextSets = session.sets
          .map(
            (set) =>
                set.exerciseId == exerciseId ? set.copyWith(weightKg: 0) : set,
          )
          .toList();
    }
    state = state.copyWith(
      activeSession: session.copyWith(
        weightedExerciseIds: nextWeighted.toList(),
        sets: nextSets,
      ),
    );
    await _persist();
  }

  Future<void> reorderWorkoutExercises(List<String> orderedExerciseIds) async {
    final session = state.activeSession;
    if (session == null) return;
    final reordered = <WorkoutSetEntry>[];
    for (final exId in orderedExerciseIds) {
      reordered.addAll(session.sets.where((s) => s.exerciseId == exId));
    }
    for (final s in session.sets) {
      if (!orderedExerciseIds.contains(s.exerciseId)) {
        reordered.add(s);
      }
    }
    state = state.copyWith(activeSession: session.copyWith(sets: reordered));
    await _persist();
  }

  Future<void> replaceWorkoutExercise({
    required String oldExerciseId,
    required Exercise newExercise,
  }) async {
    final session = state.activeSession;
    if (session == null || oldExerciseId == newExercise.id) return;
    final oldSets = session.sets
        .where((s) => s.exerciseId == oldExerciseId)
        .toList();
    if (oldSets.isEmpty) return;

    final exerciseLanguage =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final newName = newExercise.nameForLanguage(exerciseLanguage);
    final last = lastCompletedSetForExercise(newExercise.id);

    final replacementSets = oldSets.map((old) {
      return WorkoutSetEntry(
        id: _uuid.v4(),
        exerciseId: newExercise.id,
        exerciseName: newName,
        setNumber: old.setNumber,
        isWarmup: old.isWarmup,
        weightKg: old.isWarmup
            ? max<double>(0, (last?.weightKg ?? 0) * 0.55)
            : (last?.weightKg ?? 0),
        reps: last?.reps ?? old.reps,
        restSeconds: old.restSeconds,
        completed: false,
        completedAt: null,
      );
    }).toList();

    var inserted = false;
    final rebuilt = <WorkoutSetEntry>[];
    for (final s in session.sets) {
      if (s.exerciseId == oldExerciseId) {
        if (!inserted) {
          rebuilt.addAll(replacementSets);
          inserted = true;
        }
      } else {
        rebuilt.add(s);
      }
    }

    state = state.copyWith(activeSession: session.copyWith(sets: rebuilt));
    await _persist();
  }

  Future<void> removeWorkoutExercise(String exerciseId) async {
    final session = state.activeSession;
    if (session == null) return;
    final remaining = session.sets
        .where((s) => s.exerciseId != exerciseId)
        .toList();
    state = state.copyWith(activeSession: session.copyWith(sets: remaining));
    await _persist();
  }

  Future<WorkoutSession?> finishWorkout({
    String? routineName,
    String photoPath = '',
    String comment = '',
  }) async {
    final session = state.activeSession;
    if (session == null) {
      return null;
    }
    final completedSets = session.sets.where((set) => set.completed).toList();
    if (completedSets.isEmpty) {
      return null;
    }
    final normalizedTitle =
        (routineName != null && routineName.trim().isNotEmpty)
        ? routineName.trim()
        : session.routineName;
    final titledSession = session.copyWith(routineName: normalizedTitle);
    final completed = titledSession.copyWith(
      completedAt: DateTime.now(),
      photoPath: photoPath,
      comment: comment,
      personalRecords: _buildPersonalRecords(titledSession),
    );
    state = state.copyWith(
      clearActiveSession: true,
      completedSessions: [completed, ...state.completedSessions],
      clearError: true,
    );
    await _persist();
    if (_syncService != null && state.isAuthenticated) {
      unawaited(syncWithSupabase());
    }
    return completed;
  }

  Future<void> updateCompletedWorkoutDetails({
    required String sessionId,
    String? routineName,
    String? photoPath,
    String? comment,
    WorkoutPrivacy? privacy,
    bool syncSharePost = false,
  }) async {
    WorkoutSession? updatedSession;
    final sessions = state.completedSessions.map((session) {
      if (session.id != sessionId) {
        return session;
      }
      final nextTitle = (routineName != null && routineName.trim().isNotEmpty)
          ? routineName.trim()
          : session.routineName;
      updatedSession = session.copyWith(
        routineName: nextTitle,
        photoPath: photoPath,
        comment: comment,
        privacy: privacy,
      );
      return updatedSession!;
    }).toList();

    var posts = [...state.workoutPosts];
    if (syncSharePost && updatedSession != null) {
      posts = _syncWorkoutPost(posts, updatedSession!);
    }
    state = state.copyWith(completedSessions: sessions, workoutPosts: posts);
    await _persist();
  }

  Future<void> discardWorkout() async {
    state = state.copyWith(clearActiveSession: true);
    await _persist();
  }

  WorkoutSetEntry? lastCompletedSetForExercise(String exerciseId) {
    final completedSets = state.completedSessions
        .expand((session) => session.sets)
        .where((set) => set.exerciseId == exerciseId && set.completed)
        .toList();
    if (completedSets.isEmpty) {
      return null;
    }
    final workingSets = completedSets.where((set) => !set.isWarmup).toList();
    final pool = workingSets.isNotEmpty ? workingSets : completedSets;
    pool.sort(
      (a, b) => (b.completedAt ?? DateTime(0)).compareTo(
        a.completedAt ?? DateTime(0),
      ),
    );
    return pool.first;
  }

  WorkoutSetEntry? personalRecordForExercise(String exerciseId) {
    final sets = state.completedSessions
        .expand((session) => session.sets)
        .where(
          (set) =>
              set.exerciseId == exerciseId &&
              set.completed &&
              !set.isWarmup &&
              set.weightKg > 0 &&
              set.reps > 0,
        )
        .toList();
    if (sets.isEmpty) {
      return null;
    }
    sets.sort((a, b) {
      final weightCmp = b.weightKg.compareTo(a.weightKg);
      if (weightCmp != 0) return weightCmp;
      final repsCmp = b.reps.compareTo(a.reps);
      if (repsCmp != 0) return repsCmp;
      return b.volume.compareTo(a.volume);
    });
    return sets.first;
  }

  Future<void> setHabitValue(HabitKind kind, int value) async {
    final today = dateKey(DateTime.now());
    final habit = state.habits.where((item) => item.kind == kind).firstOrNull;
    final logs = [...state.habitLogs];
    final index = logs.indexWhere(
      (log) => log.kind == kind && log.day == today,
    );
    var safeValue = max(0, value);
    if (habit != null && kind != HabitKind.weightCheck) {
      safeValue = min(safeValue, habit.target);
    }
    if (index >= 0) {
      logs[index] = logs[index].copyWith(value: safeValue);
    } else {
      logs.add(HabitLog(kind: kind, day: today, value: safeValue));
    }
    state = state.copyWith(habitLogs: logs);
    await _persist();
  }

  Future<void> toggleHabitEnabled(HabitKind kind, bool enabled) async {
    state = state.copyWith(
      habits: state.habits
          .map(
            (habit) =>
                habit.kind == kind ? habit.copyWith(enabled: enabled) : habit,
          )
          .toList(),
    );
    await _persist();
  }

  Future<void> updateHabitReminder(
    HabitKind kind, {
    required bool enabled,
    required String time,
    List<int>? days,
    String? message,
  }) async {
    final habits = state.habits.map((habit) {
      if (habit.kind != kind) {
        return habit;
      }
      return habit.copyWith(
        remindersEnabled: enabled,
        reminderTime: time,
        reminderDays: days,
        reminderMessage: message,
      );
    }).toList();
    state = state.copyWith(habits: habits);
    await _persist();

    final habit = habits.firstWhere((item) => item.kind == kind);
    final parts = time.split(':');
    final hour = int.tryParse(parts.first) ?? 9;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final lang =
        state.profile?.exerciseLanguage ?? ExerciseCatalogLanguage.spanish;
    final tr = AppTranslations(lang);
    final body = habit.reminderMessage.trim().isEmpty
        ? tr.habitReminderDefaultBody(habit.title)
        : habit.reminderMessage.trim();
    await _notifications.cancel(7000 + kind.index);
    await _notifications.cancelReminderSeries(baseId: 7000 + kind.index * 10);
    if (enabled) {
      final selectedDays = habit.reminderDays.isEmpty
          ? const [1, 2, 3, 4, 5, 6, 7]
          : habit.reminderDays;
      if (selectedDays.length == 7) {
        await _notifications.scheduleDailyReminder(
          id: 7000 + kind.index * 10,
          title: habit.title,
          body: body,
          hour: hour,
          minute: minute,
        );
      } else {
        for (final day in selectedDays) {
          await _notifications.scheduleWeeklyReminder(
            id: 7000 + kind.index * 10 + day,
            title: habit.title,
            body: body,
            weekday: day,
            hour: hour,
            minute: minute,
          );
        }
      }
    }
  }

  int habitValueToday(HabitKind kind) {
    final today = dateKey(DateTime.now());
    return state.habitLogs
            .where((log) => log.kind == kind && log.day == today)
            .firstOrNull
            ?.value ??
        0;
  }

  int habitValueThisWeek(HabitKind kind) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return state.habitLogs
        .where((log) {
          if (log.kind != kind) {
            return false;
          }
          final day = DateTime.tryParse(log.day);
          if (day == null) {
            return false;
          }
          return !day.isBefore(
            DateTime(weekStart.year, weekStart.month, weekStart.day),
          );
        })
        .fold<int>(0, (sum, log) => sum + log.value);
  }

  double habitAdherenceLast7Days() {
    final enabled = state.habits.where((habit) => habit.enabled).toList();
    if (enabled.isEmpty) {
      return 0;
    }
    var possible = 0;
    var done = 0;
    for (var offset = 0; offset < 7; offset++) {
      final day = dateKey(DateTime.now().subtract(Duration(days: offset)));
      for (final habit in enabled.where((habit) => !habit.weekly)) {
        possible++;
        final value =
            state.habitLogs
                .where((log) => log.kind == habit.kind && log.day == day)
                .firstOrNull
                ?.value ??
            0;
        if (value >= habit.target) {
          done++;
        }
      }
    }
    return possible == 0 ? 0 : done / possible;
  }

  Future<void> updateNutrition(NutritionGoal goal) async {
    final nowUtc = DateTime.now().toUtc();
    final updatedProfile = state.profile?.copyWith(updatedAt: nowUtc);
    state = state.copyWith(
      profile: updatedProfile,
      nutritionGoal: goal,
      habits: _syncNutritionHabitTargets(state.habits, goal),
    );
    await _repository.save(state.copyWith(bootstrapped: true));
    final syncService = _syncService;
    if (syncService != null &&
        (state.isAuthenticated || syncService.hasActiveUser) &&
        updatedProfile != null) {
      _syncTimer?.cancel();
      await syncService.pushProfile(updatedProfile, goal);
    }
  }

  Future<void> applyWeeklyNutritionSuggestion(
    NutritionProgressSuggestion suggestion,
  ) async {
    final nowUtc = DateTime.now().toUtc();
    final updatedProfile = state.profile?.copyWith(updatedAt: nowUtc);
    final goal = suggestion.suggestedGoal;
    state = state.copyWith(
      profile: updatedProfile,
      nutritionGoal: goal,
      habits: _syncNutritionHabitTargets(state.habits, goal),
      dismissedNutritionSuggestionKey: suggestion.latestWeekKey,
    );
    await _repository.save(state.copyWith(bootstrapped: true));
    final syncService = _syncService;
    if (syncService != null &&
        (state.isAuthenticated || syncService.hasActiveUser) &&
        updatedProfile != null) {
      _syncTimer?.cancel();
      await syncService.pushProfile(updatedProfile, goal);
    }
  }

  Future<void> dismissWeeklyNutritionSuggestion(String weekKey) async {
    state = state.copyWith(dismissedNutritionSuggestionKey: weekKey);
    await _persist();
  }

  Future<void> updateNotificationSettings({
    bool? restTimerEnabled,
    bool? dailyTrainingReminderEnabled,
    bool? weeklyWeightReminderEnabled,
  }) async {
    final next = state.notificationSettings.copyWith(
      restTimerEnabled: restTimerEnabled,
      dailyTrainingReminderEnabled: dailyTrainingReminderEnabled,
      weeklyWeightReminderEnabled: weeklyWeightReminderEnabled,
    );
    state = state.copyWith(notificationSettings: next);
    await _persist();

    final lang =
        state.profile?.exerciseLanguage ?? ExerciseCatalogLanguage.spanish;
    final tr = AppTranslations(lang);

    // 1. Fin de descanso
    if (!next.restTimerEnabled) {
      await _notifications.cancel(9001);
    }

    // 2. Recordatorio diario de entreno
    const dailyWorkoutId = 8001;
    if (next.dailyTrainingReminderEnabled) {
      final timeStr = state.profile?.trainingTime ?? '18:30';
      final parts = timeStr.split(':');
      final hour = int.tryParse(parts.first) ?? 18;
      final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 30 : 0;
      await _notifications.scheduleDailyReminder(
        id: dailyWorkoutId,
        title: tr.dailyTrainingReminderTitle,
        body: tr.dailyTrainingReminderBody,
        hour: hour,
        minute: minute,
      );
    } else {
      await _notifications.cancel(dailyWorkoutId);
    }

    // 3. Recordatorio semanal de peso
    const weeklyWeightId = 8002;
    if (next.weeklyWeightReminderEnabled) {
      await _notifications.scheduleWeeklyReminder(
        id: weeklyWeightId,
        title: tr.weeklyWeightReminderTitle,
        body: tr.weeklyWeightReminderBody,
        weekday: 2, // Martes
        hour: 8,
        minute: 30,
      );
    } else {
      await _notifications.cancel(weeklyWeightId);
    }
  }

  int waterForDay(DateTime date) {
    final day = dateKey(date);
    for (final entry in state.waterLogs) {
      if (entry.day == day) {
        return entry.amountMl;
      }
    }
    return 0;
  }

  Future<void> addWater(String day, int deltaMl) async {
    final current =
        state.waterLogs
            .where((entry) => entry.day == day)
            .firstOrNull
            ?.amountMl ??
        0;
    final nextAmount = (current + deltaMl).clamp(0, 20000);
    final now = DateTime.now();
    final newEntry = WaterLogEntry(
      day: day,
      amountMl: nextAmount,
      updatedAt: now,
    );
    final updatedLogs = [
      ...state.waterLogs.where((entry) => entry.day != day),
      newEntry,
    ]..sort((a, b) => a.day.compareTo(b.day));

    final waterHabit = state.habits
        .where((h) => h.kind == HabitKind.water)
        .firstOrNull;
    var updatedHabitLogs = state.habitLogs;
    if (waterHabit != null) {
      updatedHabitLogs = [
        ...state.habitLogs.where(
          (log) => !(log.kind == HabitKind.water && log.day == day),
        ),
        HabitLog(kind: HabitKind.water, day: day, value: nextAmount),
      ];
    }

    state = state.copyWith(waterLogs: updatedLogs, habitLogs: updatedHabitLogs);
    await _persist();
  }

  Future<void> addBodyWeight(
    double weightKg, {
    String notes = '',
    DateTime? date,
  }) async {
    final targetDay = dateKey(date ?? DateTime.now());
    final metrics = [
      ...state.bodyMetrics.where((metric) => metric.day != targetDay),
      BodyMetric(day: targetDay, weightKg: weightKg, notes: notes.trim()),
    ]..sort((a, b) => a.day.compareTo(b.day));

    final latestWeight = metrics.isNotEmpty ? metrics.last.weightKg : weightKg;
    final profile =
        (state.profile ??
                _newProfile(email: 'user@trazofit.local', name: 'Atleta'))
            .copyWith(
              weightKg: latestWeight,
              updatedAt: DateTime.now().toUtc(),
            );
    final nutritionGoal = state.nutritionGoal.isCustom
        ? state.nutritionGoal
        : calculateNutritionGoal(profile);
    state = state.copyWith(
      bodyMetrics: metrics,
      profile: profile,
      nutritionGoal: nutritionGoal,
      habits: _syncNutritionHabitTargets(state.habits, nutritionGoal),
    );
    await _persist();
    final syncService = _syncService;
    final hasUser =
        syncService != null &&
        (state.isAuthenticated || syncService.hasActiveUser);
    if (hasUser) {
      await syncService.pushSingleBodyWeight(
        weightKg: weightKg,
        day: targetDay,
        notes: notes.trim(),
      );
      await syncService.pushProfile(profile, nutritionGoal);
    }
  }

  Future<void> deleteBodyMetric(String day) async {
    final user = _supabaseClient?.auth.currentUser;
    if (user != null) {
      _syncService?.softDelete('tf_body_weights', '${user.id}_$day');
      _syncService?.softDelete('body_weight_entries', '${user.id}_$day');
      _syncService?.softDelete('weight_logs', '${user.id}_$day');
    }
    final metrics = state.bodyMetrics.where((m) => m.day != day).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    final latestWeight = metrics.isNotEmpty
        ? metrics.last.weightKg
        : (state.profile?.weightKg ?? 0.0);
    final profile = state.profile?.copyWith(weightKg: latestWeight);
    final nutritionGoal = (profile == null || state.nutritionGoal.isCustom)
        ? state.nutritionGoal
        : calculateNutritionGoal(profile);
    state = state.copyWith(
      bodyMetrics: metrics,
      profile: profile,
      nutritionGoal: nutritionGoal,
    );
    await _persist();
    final syncService = _syncService;
    final hasUser =
        syncService != null &&
        (state.isAuthenticated || syncService.hasActiveUser);
    if (hasUser && profile != null) {
      unawaited(syncService.pushProfile(profile, nutritionGoal));
    }
  }

  String exportBackupJson() {
    return buildFullBackupJson(state);
  }

  Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return false;
      final parsed = AppState.fromJson(decoded);
      state = parsed.copyWith(exercises: state.exercises, bootstrapped: true);
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logFood({
    required FoodProduct product,
    required MealType mealType,
    required double quantityGrams,
    required double servings,
    DateTime? loggedAt,
    double? customCalories,
    double? customProtein,
    double? customCarbs,
    double? customFat,
  }) async {
    final safeGrams = max<double>(0, quantityGrams);
    final factor = safeGrams / 100;
    final calories = customCalories ?? (product.caloriesPer100g * factor);
    final protein = customProtein ?? (product.proteinPer100g * factor);
    final carbs = customCarbs ?? (product.carbsPer100g * factor);
    final fat = customFat ?? (product.fatPer100g * factor);
    final entry = FoodLogEntry(
      id: _uuid.v4(),
      product: product,
      loggedAt: loggedAt ?? DateTime.now(),
      mealType: mealType,
      quantityGrams: safeGrams,
      servings: max<double>(0, servings),
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    );
    state = state.copyWith(
      foodLogs: [entry, ...state.foodLogs],
      recentFoods: _upsertRecentFood(product),
      clearError: true,
    );
    await _persist();
  }

  Future<void> logQuickFood({
    required String name,
    required double calories,
    required double proteinG,
    double carbsG = 0,
    double fatG = 0,
    required MealType mealType,
    DateTime? date,
  }) async {
    final product = FoodProduct(
      id: _uuid.v4(),
      barcode: '',
      name: name.trim().isEmpty ? 'Comida rápida' : name.trim(),
      brand: '',
      imageUrl: '',
      caloriesPer100g: calories,
      proteinPer100g: proteinG,
      carbsPer100g: carbsG,
      fatPer100g: fatG,
      servingQuantityG: 100,
      servingLabel: '1 ración',
      isUserCreated: true,
    );
    final entry = FoodLogEntry(
      id: _uuid.v4(),
      product: product,
      loggedAt: date ?? DateTime.now(),
      mealType: mealType,
      quantityGrams: 100,
      servings: 1,
      calories: max<double>(0, calories),
      proteinG: max<double>(0, proteinG),
      carbsG: max<double>(0, carbsG),
      fatG: max<double>(0, fatG),
    );
    state = state.copyWith(
      foodLogs: [entry, ...state.foodLogs],
      clearError: true,
    );
    await _persist();
  }

  Future<void> logCustomMeal({
    required CustomMeal meal,
    required MealType mealType,
    double portion = 1.0,
    DateTime? date,
  }) async {
    final factor = max<double>(0.1, portion);
    final calories = meal.calories * factor;
    final protein = meal.proteinG * factor;
    final carbs = meal.carbsG * factor;
    final fat = meal.fatG * factor;
    final product = FoodProduct(
      id: 'custom-meal-${meal.id}',
      barcode: '',
      name: meal.name,
      brand: '',
      imageUrl: meal.photoUrl,
      localFrontImagePath: meal.localPhotoPath,
      caloriesPer100g: meal.calories,
      proteinPer100g: meal.proteinG,
      carbsPer100g: meal.carbsG,
      fatPer100g: meal.fatG,
      servingQuantityG: 100,
      servingLabel: portion == 1.0 ? '1 ración' : '${portion}x ración',
      isUserCreated: true,
    );
    final entry = FoodLogEntry(
      id: _uuid.v4(),
      product: product,
      loggedAt: date ?? DateTime.now(),
      mealType: mealType,
      quantityGrams: 100 * factor,
      servings: factor,
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
      customMealId: meal.id,
    );
    state = state.copyWith(
      foodLogs: [entry, ...state.foodLogs],
      clearError: true,
    );
    await _persist();
  }

  Future<void> saveCustomMeal(CustomMeal meal) async {
    final existingIndex = state.customMeals.indexWhere((m) => m.id == meal.id);
    final next = [...state.customMeals];
    if (existingIndex >= 0) {
      next[existingIndex] = meal;
    } else {
      next.insert(0, meal);
    }
    state = state.copyWith(customMeals: next, clearError: true);
    await _persist();
  }

  Future<void> deleteCustomMeal(String id) async {
    _syncService?.softDelete('tf_custom_meals', id);
    state = state.copyWith(
      customMeals: state.customMeals.where((m) => m.id != id).toList(),
    );
    await _persist();
  }

  /// Saves an existing [FoodLogEntry] as a reusable [CustomMeal] template.
  Future<CustomMeal> saveFoodLogAsCustomMeal(FoodLogEntry entry) async {
    final existing = state.customMeals
        .where(
          (m) =>
              m.name.trim().toLowerCase() ==
                  entry.product.name.trim().toLowerCase() &&
              (m.calories - entry.calories).abs() < 1.0,
        )
        .firstOrNull;
    if (existing != null) {
      return existing;
    }

    final meal = CustomMeal(
      id: _uuid.v4(),
      name: entry.product.name,
      photoUrl: entry.product.imageUrl,
      localPhotoPath: entry.product.localFrontImagePath,
      notes: '${entry.mealType.label} · ${entry.quantityGrams.round()} g',
      ingredients: [
        CustomMealIngredient(
          id: _uuid.v4(),
          name: entry.product.name,
          quantityGrams: entry.quantityGrams,
          calories: entry.calories,
          proteinG: entry.proteinG,
          carbsG: entry.carbsG,
          fatG: entry.fatG,
        ),
      ],
      calories: entry.calories,
      proteinG: entry.proteinG,
      carbsG: entry.carbsG,
      fatG: entry.fatG,
      createdAt: DateTime.now(),
      isManual: entry.product.isUserCreated,
    );
    await saveCustomMeal(meal);
    return meal;
  }

  /// Returns entries from the most recent prior calendar day before
  /// [targetDate] for the given [mealType] (e.g. yesterday's breakfast).
  List<FoodLogEntry> previousMealEntriesForType({
    required MealType mealType,
    required DateTime targetDate,
  }) {
    return findPreviousMealEntriesForType(
      state.foodLogs,
      mealType: mealType,
      targetDate: targetDate,
    );
  }

  /// Duplicates the most recent prior meal entries of [mealType] onto
  /// [targetDate], scaled by [portionMultiplier]. Returns count of added logs.
  Future<int> repeatPreviousMeal({
    required MealType mealType,
    required DateTime targetDate,
    double portionMultiplier = 1.0,
  }) async {
    final source = previousMealEntriesForType(
      mealType: mealType,
      targetDate: targetDate,
    );
    if (source.isEmpty) {
      return 0;
    }
    final factor = portionMultiplier.clamp(0.25, 5.0);
    final now = DateTime.now();
    final stampedAt = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      now.hour,
      now.minute,
    );

    final duplicates = source.map((entry) {
      return FoodLogEntry(
        id: _uuid.v4(),
        product: entry.product,
        loggedAt: stampedAt,
        mealType: mealType,
        quantityGrams: entry.quantityGrams * factor,
        servings: entry.servings * factor,
        calories: entry.calories * factor,
        proteinG: entry.proteinG * factor,
        carbsG: entry.carbsG * factor,
        fatG: entry.fatG * factor,
        customMealId: entry.customMealId,
      );
    }).toList();

    state = state.copyWith(
      foodLogs: [...duplicates, ...state.foodLogs],
      clearError: true,
    );
    await _persist();
    return duplicates.length;
  }

  /// Imports parsed Hevy-style completed workout sessions avoiding duplicates,
  /// deriving reusable routines, persisting to Isar and syncing with Supabase.
  Future<int> importHevyWorkoutSessions(List<WorkoutSession> sessions) async {
    final toAdd = sessions
        .where(
          (candidate) => !state.completedSessions.any(
            (existing) => isDuplicateWorkoutSession(candidate, existing),
          ),
        )
        .map((candidate) {
          final looksLikeHevy =
              candidate.routineId == 'hevy_import' ||
              candidate.id.startsWith('hevy_') ||
              candidate.sets.any((s) => s.exerciseId.startsWith('hevy_'));
          if (looksLikeHevy && !candidate.id.startsWith('hevy_')) {
            return candidate.copyWith(id: 'hevy_${candidate.id}');
          }
          return candidate;
        })
        .toList();
    if (toAdd.isEmpty) {
      return 0;
    }

    final isEnglish =
        (state.profile?.exerciseLanguage ?? state.deviceLanguage) ==
        ExerciseCatalogLanguage.english;
    final routineMerge = buildRoutinesFromImportedSessions(
      importedSessions: toAdd,
      existingRoutines: state.routines,
      generateId: _uuid.v4,
      isEnglish: isEnglish,
    );

    final existingExerciseIds = state.exercises.map((e) => e.id).toSet();
    final addedExercises = <Exercise>[];
    for (final session in routineMerge.updatedSessions) {
      for (final set in session.sets) {
        if (existingExerciseIds.add(set.exerciseId)) {
          final isCardio =
              set.weightKg <= 0 &&
              set.reps <= 0 &&
              (set.durationSeconds > 0 || set.distanceKm > 0);
          addedExercises.add(
            Exercise(
              id: set.exerciseId,
              name: set.exerciseName,
              muscleGroup: MuscleGroup.fullBody,
              type: isCardio ? ExerciseType.cardio : ExerciseType.strength,
              description: '',
              equipment: isCardio ? 'Cardio' : 'Barra',
              instructions: const [],
              commonMistakes: const [],
              mediaLabel: '',
              imageAsset: '',
            ),
          );
        }
      }
    }

    final merged = [...routineMerge.updatedSessions, ...state.completedSessions]
      ..sort(
        (a, b) => (b.completedAt ?? b.startedAt).compareTo(
          a.completedAt ?? a.startedAt,
        ),
      );
    state = state.copyWith(
      completedSessions: merged,
      routines: routineMerge.routines,
      exercises: addedExercises.isEmpty
          ? state.exercises
          : [...state.exercises, ...addedExercises],
      clearError: true,
    );
    await _persist();
    return routineMerge.updatedSessions.length;
  }

  /// Number of completed workout sessions identified as imported from Hevy.
  int get hevyImportedSessionsCount => state.completedSessions
      .where((s) => isHevyImportedSession(s, routines: state.routines))
      .length;

  /// Safely deletes only sessions imported from Hevy while preserving manual
  /// sessions and user routines (`Pierna 1`, `Torso 1`, `Torso 2`, etc.).
  Future<int> deleteHevyImportedSessions() async {
    final toDelete = state.completedSessions
        .where((s) => isHevyImportedSession(s, routines: state.routines))
        .toList();
    if (toDelete.isEmpty) {
      return 0;
    }
    final deleteIds = toDelete.map((s) => s.id).toSet();
    for (final session in toDelete) {
      unawaited(_syncService?.softDelete('tf_workout_sessions', session.id));
    }
    final remaining = state.completedSessions
        .where((s) => !deleteIds.contains(s.id))
        .toList();
    state = state.copyWith(completedSessions: remaining, clearError: true);
    await _persist();
    return toDelete.length;
  }

  /// Deletes a single completed workout session by [sessionId], persisting to
  /// Isar and soft-deleting in Supabase when authenticated.
  Future<bool> deleteWorkoutSession(String sessionId) async {
    final exists = state.completedSessions.any((s) => s.id == sessionId);
    if (!exists) {
      return false;
    }
    unawaited(_syncService?.softDelete('tf_workout_sessions', sessionId));
    final remaining = state.completedSessions
        .where((s) => s.id != sessionId)
        .toList();
    state = state.copyWith(completedSessions: remaining, clearError: true);
    await _persist();
    return true;
  }

  /// Permanently deletes all completed workout sessions locally (Isar & state)
  /// and in Supabase when authenticated so they do not return on next sync.
  Future<int> deleteAllWorkoutHistory() async {
    final deletedCount = state.completedSessions.length;
    if (_syncService != null &&
        (state.isAuthenticated || _syncService.hasActiveUser)) {
      await _syncService.deleteAllWorkoutHistory();
    }
    if (deletedCount == 0) {
      return 0;
    }
    state = state.copyWith(completedSessions: const [], clearError: true);
    await _persist();
    return deletedCount;
  }

  Future<void> updateFoodLogEntry({
    required String id,
    required double quantityGrams,
    required double calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) async {
    state = state.copyWith(
      foodLogs: state.foodLogs.map((entry) {
        if (entry.id != id) return entry;
        return entry.copyWith(
          quantityGrams: quantityGrams,
          calories: calories,
          proteinG: proteinG,
          carbsG: carbsG,
          fatG: fatG,
        );
      }).toList(),
    );
    await _persist();
  }

  Future<void> deleteFoodLog(String id) async {
    _syncService?.softDelete('tf_food_logs', id);
    state = state.copyWith(
      foodLogs: state.foodLogs.where((entry) => entry.id != id).toList(),
    );
    await _persist();
  }

  Future<void> toggleFavoriteFood(FoodProduct product) async {
    final exists = state.favoriteFoods.any((food) => food.id == product.id);
    state = state.copyWith(
      favoriteFoods: exists
          ? state.favoriteFoods.where((food) => food.id != product.id).toList()
          : [product, ...state.favoriteFoods],
    );
    await _persist();
  }

  Future<void> toggleFavoriteRecipe(String recipeId) async {
    final next = [...state.favoriteRecipeIds];
    if (next.contains(recipeId)) {
      next.remove(recipeId);
    } else {
      next.insert(0, recipeId);
    }
    state = state.copyWith(favoriteRecipeIds: next);
    await _persist();
  }

  bool isFavoriteRecipe(String recipeId) {
    return state.favoriteRecipeIds.contains(recipeId);
  }

  Future<void> toggleFollowFriend(String friendId) async {
    state = state.copyWith(
      friends: state.friends.map((friend) {
        if (friend.id != friendId) {
          return friend;
        }
        return friend.copyWith(following: !friend.following);
      }).toList(),
    );
    await _persist();
  }

  List<WorkoutSharePost> visibleWorkoutPosts() {
    final visibleFriendIds = state.friends
        .where((friend) => friend.following)
        .map((friend) => friend.id)
        .toSet();
    final profileId = state.profile?.id;
    final posts = state.workoutPosts.where((post) {
      if (profileId != null && post.authorId == profileId) {
        return true;
      }
      if (post.privacy == WorkoutPrivacy.public) {
        return true;
      }
      if (post.privacy == WorkoutPrivacy.friends &&
          visibleFriendIds.contains(post.authorId)) {
        return true;
      }
      return false;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return posts;
  }

  Future<FoodProduct> saveCustomFood(FoodProduct product) async {
    final stored = product.isUserCreated
        ? product
        : FoodProduct(
            id: product.id,
            barcode: product.barcode,
            name: product.name,
            brand: product.brand,
            imageUrl: product.imageUrl,
            caloriesPer100g: product.caloriesPer100g,
            proteinPer100g: product.proteinPer100g,
            carbsPer100g: product.carbsPer100g,
            fatPer100g: product.fatPer100g,
            servingQuantityG: product.servingQuantityG,
            servingLabel: product.servingLabel,
            sugarsPer100g: product.sugarsPer100g,
            fiberPer100g: product.fiberPer100g,
            saltPer100g: product.saltPer100g,
            sodiumPer100g: product.sodiumPer100g,
            saturatedFatPer100g: product.saturatedFatPer100g,
            isUserCreated: true,
            localFrontImagePath: product.localFrontImagePath,
            localNutritionImagePath: product.localNutritionImagePath,
          );
    state = state.copyWith(
      customFoods: [
        stored,
        ...state.customFoods.where((food) => food.id != stored.id),
      ],
      recentFoods: _upsertRecentFood(stored),
      clearError: true,
    );
    await _persist();
    return stored;
  }

  bool isFavoriteFood(String foodId) {
    return state.favoriteFoods.any((food) => food.id == foodId);
  }

  List<FoodLogEntry> foodLogsForDay(DateTime date) {
    final day = dateKey(date.toLocal());
    return state.foodLogs.where((entry) => entry.day == day).toList();
  }

  FoodMacroTotals foodTotalsForDay(DateTime date) {
    final logs = foodLogsForDay(date);
    return FoodMacroTotals(
      calories: logs.fold<double>(0, (sum, item) => sum + item.calories),
      proteinG: logs.fold<double>(0, (sum, item) => sum + item.proteinG),
      carbsG: logs.fold<double>(0, (sum, item) => sum + item.carbsG),
      fatG: logs.fold<double>(0, (sum, item) => sum + item.fatG),
    );
  }

  List<FoodProduct> _upsertRecentFood(FoodProduct product) {
    return [
      product,
      ...state.recentFoods.where((food) => food.id != product.id),
    ].take(12).toList();
  }

  List<FitnessHabit> _syncNutritionHabitTargets(
    List<FitnessHabit> habits,
    NutritionGoal goal,
  ) {
    return habits.map((habit) {
      if (habit.kind == HabitKind.water) {
        return habit.copyWith(target: goal.waterMl);
      }
      if (habit.kind == HabitKind.protein) {
        return habit.copyWith(target: goal.proteinG);
      }
      return habit;
    }).toList();
  }

  UserProfile _newProfile({required String email, required String name}) {
    return UserProfile(
      id: _uuid.v4(),
      email: email,
      displayName: name,
      username: _usernameFrom(name),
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
      exerciseLanguage: state.deviceLanguage,
      weightUnit: state.weightUnit,
      distanceUnit: state.distanceUnit,
    );
  }

  String _usernameFrom(String input) {
    final clean = input
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp('_+'), '_')
        .replaceAll(RegExp('^_|_\$'), '');
    return clean.isEmpty ? 'atleta' : clean;
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    try {
      state = state.copyWith(clearError: true, clearNotice: true);
      await action();
    } on AuthException catch (error) {
      state = state.copyWith(errorMessage: error.message);
    } catch (error) {
      state = state.copyWith(errorMessage: 'No se pudo completar la acción.');
    }
  }

  bool _isSupabaseEmailVerified(User user) {
    return user.emailConfirmedAt != null;
  }

  void _scheduleSync() {
    if (_syncService == null || !state.isAuthenticated) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 2), () {
      unawaited(syncWithSupabase());
    });
  }

  Future<void> _enqueueSave(AppState snapshot) {
    final task = _saveQueue.then((_) => _repository.save(snapshot));
    _saveQueue = task.catchError((Object error, StackTrace stackTrace) {
      debugPrint('TrazofitController._enqueueSave error: $error\n$stackTrace');
    });
    return task;
  }

  Future<void> _persist() async {
    _localMutationVersion++;
    final snapshot = state.copyWith(bootstrapped: true);
    await _enqueueSave(snapshot);
    _scheduleSync();
  }

  List<PersonalRecord> _buildPersonalRecords(WorkoutSession session) {
    return calculateSessionPersonalRecords(session, state.completedSessions);
  }

  List<WorkoutSharePost> _syncWorkoutPost(
    List<WorkoutSharePost> existing,
    WorkoutSession session,
  ) {
    final profile = state.profile;
    if (profile == null) {
      return existing;
    }

    if (session.privacy == WorkoutPrivacy.privateOnly) {
      return existing
          .where((post) => post.workoutSessionId != session.id)
          .toList();
    }

    final post = WorkoutSharePost(
      id: 'post_${session.id}',
      workoutSessionId: session.id,
      authorId: profile.id,
      authorName: profile.displayName,
      authorUsername: profile.username,
      authorPhotoUrl: profile.photoUrl,
      routineName: session.routineName,
      createdAt: session.completedAt ?? DateTime.now(),
      durationSeconds: session.elapsed.inSeconds,
      volumeKg: session.totalVolume,
      personalRecordCount: session.personalRecords.length,
      comment: session.comment,
      photoPath: session.photoPath,
      privacy: session.privacy,
    );

    return [
      post,
      ...existing.where((item) => item.workoutSessionId != session.id),
    ];
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
}

class RestTimerState {
  const RestTimerState({
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.running,
    this.targetEndTime,
    this.pausedRemaining,
  });

  final int totalSeconds;
  final int remainingSeconds;
  final bool running;
  final DateTime? targetEndTime;
  final Duration? pausedRemaining;

  bool get active => totalSeconds > 0 && remainingSeconds > 0;

  double get progress {
    if (totalSeconds == 0) {
      return 0;
    }
    return (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  String get label {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  RestTimerState copyWith({
    int? totalSeconds,
    int? remainingSeconds,
    bool? running,
    DateTime? targetEndTime,
    bool clearTargetEndTime = false,
    Duration? pausedRemaining,
    bool clearPausedRemaining = false,
  }) {
    return RestTimerState(
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      running: running ?? this.running,
      targetEndTime: clearTargetEndTime
          ? null
          : (targetEndTime ?? this.targetEndTime),
      pausedRemaining: clearPausedRemaining
          ? null
          : (pausedRemaining ?? this.pausedRemaining),
    );
  }

  static const idle = RestTimerState(
    totalSeconds: 0,
    remainingSeconds: 0,
    running: false,
  );
}

class RestTimerController extends StateNotifier<RestTimerState> {
  RestTimerController(
    this._notifications,
    this._ref, {
    DateTime Function()? now,
  }) : _now = now ?? (() => clock.now()),
       super(RestTimerState.idle);

  final NotificationService _notifications;
  final Ref _ref;
  final DateTime Function() _now;
  Timer? _timer;

  int _ceilSeconds(Duration duration) {
    if (duration <= Duration.zero) {
      return 0;
    }
    return (duration.inMilliseconds + 999) ~/ 1000;
  }

  void _startRefreshTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      syncWithClock();
    });
  }

  void _finishRest() {
    _timer?.cancel();
    _timer = null;
    state = RestTimerState.idle;
    unawaited(syncActiveWorkoutNotification());
    unawaited(_safeCancelRestNotification());
    final AppState appState;
    try {
      appState = _ref.read(trazofitControllerProvider);
    } on UnimplementedError {
      return;
    }
    if (appState.notificationSettings.restTimerEnabled) {
      final tr = _ref.read(appTranslationsProvider);
      unawaited(
        _safeNotifyRestDone(
          title: tr.restFinishedTitle,
          body: tr.restFinishedBody,
        ),
      );
    }
  }

  Future<void> _safeNotifyRestDone({
    required String title,
    required String body,
  }) async {
    try {
      await _notifications.showWorkoutRestDone(title: title, body: body);
    } catch (_) {
      // Ignore notification plugin errors in headless or restricted hosts.
    }
  }

  Future<void> _safeScheduleRestNotification(DateTime targetEnd) async {
    try {
      final appState = _ref.read(trazofitControllerProvider);
      if (!appState.notificationSettings.restTimerEnabled) {
        return;
      }
      final tr = _ref.read(appTranslationsProvider);
      await _notifications.scheduleWorkoutRestDone(
        scheduledAt: targetEnd,
        title: tr.restFinishedTitle,
        body: tr.restFinishedBody,
      );
    } catch (_) {
      // Ignore notification or standalone container errors in tests/headless hosts.
    }
  }

  Future<void> _safeCancelRestNotification() async {
    try {
      await _notifications.cancelWorkoutRestDone();
    } catch (_) {
      // Ignore notification plugin errors in headless or restricted hosts.
    }
  }

  Future<void> syncActiveWorkoutNotification() async {
    final WorkoutSession? session;
    try {
      session = _ref.read(trazofitControllerProvider).activeSession;
    } on UnimplementedError {
      return;
    }
    if (session == null) {
      try {
        await _notifications.cancelActiveWorkout();
      } catch (error) {
        debugPrint('Could not cancel active workout notification: $error');
      }
      return;
    }

    final nextSet = _resolveNotificationTargetSet(session);
    if (nextSet == null) {
      await _notifications.cancelActiveWorkout();
      return;
    }

    final totalExerciseSets = session.sets
        .where((set) => set.exerciseId == nextSet.exerciseId)
        .length;
    final AppTranslations tr;
    try {
      tr = _ref.read(appTranslationsProvider);
    } on UnimplementedError {
      return;
    }
    _notifications.updateTranslations(tr);
    final weight = nextSet.weightKg > 0
        ? '${nextSet.weightKg == nextSet.weightKg.roundToDouble() ? nextSet.weightKg.toInt() : nextSet.weightKg.toStringAsFixed(1)} kg'
        : tr.bodyweightBadge;
    try {
      await _notifications.showActiveWorkout(
        title: nextSet.exerciseName,
        body:
            '${tr.workoutSetProgress(nextSet.setNumber, totalExerciseSets)} ($weight x ${nextSet.reps})',
        targetEndTime: state.running ? state.targetEndTime : null,
      );
    } catch (error) {
      debugPrint('Could not update active workout notification: $error');
    }
  }

  /// Recomputes remaining seconds from wall-clock elapsed time against
  /// [RestTimerState.targetEndTime], avoiding timer tick drift.
  void syncWithClock() {
    if (!state.running) {
      return;
    }
    final targetEnd = state.targetEndTime;
    if (targetEnd == null) {
      return;
    }
    final remaining = targetEnd.difference(_now());
    if (remaining <= Duration.zero) {
      _finishRest();
      return;
    }
    final computedSeconds = _ceilSeconds(remaining);
    final nextSeconds = state.remainingSeconds > 0
        ? min(state.remainingSeconds, computedSeconds)
        : computedSeconds;
    if (nextSeconds != state.remainingSeconds) {
      state = state.copyWith(remainingSeconds: nextSeconds);
    }
  }

  void start(int seconds) {
    _timer?.cancel();
    _timer = null;
    unawaited(_safeCancelRestNotification());
    if (seconds <= 0) {
      state = RestTimerState.idle;
      unawaited(syncActiveWorkoutNotification());
      return;
    }
    final targetEnd = _now().add(Duration(seconds: seconds));
    state = RestTimerState(
      totalSeconds: seconds,
      remainingSeconds: seconds,
      running: true,
      targetEndTime: targetEnd,
    );
    _startRefreshTicker();
    unawaited(_safeScheduleRestNotification(targetEnd));
    unawaited(syncActiveWorkoutNotification());
  }

  void pause() {
    if (!state.running) {
      return;
    }
    final remaining = state.targetEndTime != null
        ? state.targetEndTime!.difference(_now())
        : Duration(seconds: state.remainingSeconds);
    _timer?.cancel();
    _timer = null;
    unawaited(_safeCancelRestNotification());
    if (remaining <= Duration.zero) {
      _finishRest();
      return;
    }
    state = RestTimerState(
      totalSeconds: state.totalSeconds,
      remainingSeconds: _ceilSeconds(remaining),
      running: false,
      pausedRemaining: remaining,
    );
    unawaited(syncActiveWorkoutNotification());
  }

  void resume() {
    if (state.running || !state.active) {
      return;
    }
    final remaining =
        state.pausedRemaining ?? Duration(seconds: state.remainingSeconds);
    if (remaining <= Duration.zero) {
      _finishRest();
      return;
    }
    final targetEnd = _now().add(remaining);
    state = RestTimerState(
      totalSeconds: state.totalSeconds,
      remainingSeconds: _ceilSeconds(remaining),
      running: true,
      targetEndTime: targetEnd,
    );
    _startRefreshTicker();
    unawaited(_safeScheduleRestNotification(targetEnd));
    unawaited(syncActiveWorkoutNotification());
  }

  void reset() {
    if (state.totalSeconds > 0) {
      start(state.totalSeconds);
    }
  }

  void skip() {
    _timer?.cancel();
    _timer = null;
    state = RestTimerState.idle;
    unawaited(_safeCancelRestNotification());
    unawaited(syncActiveWorkoutNotification());
  }

  void addSeconds(int delta) {
    if (!state.active) {
      return;
    }
    final currentRemaining = state.running && state.targetEndTime != null
        ? state.targetEndTime!.difference(_now())
        : (state.pausedRemaining ?? Duration(seconds: state.remainingSeconds));
    final nextDuration = currentRemaining + Duration(seconds: delta);
    if (nextDuration <= Duration.zero) {
      skip();
      return;
    }
    final nextRemainingSeconds = _ceilSeconds(nextDuration);
    final nextTotal = max(state.totalSeconds, nextRemainingSeconds);
    if (state.running) {
      final targetEnd = _now().add(nextDuration);
      state = RestTimerState(
        totalSeconds: nextTotal,
        remainingSeconds: nextRemainingSeconds,
        running: true,
        targetEndTime: targetEnd,
      );
      unawaited(_safeScheduleRestNotification(targetEnd));
      unawaited(syncActiveWorkoutNotification());
    } else {
      state = RestTimerState(
        totalSeconds: nextTotal,
        remainingSeconds: nextRemainingSeconds,
        running: false,
        pausedRemaining: nextDuration,
      );
      unawaited(syncActiveWorkoutNotification());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Pure lookup returning entries strictly from the previous calendar day
/// (yesterday relative to [targetDate]) matching [mealType].
List<FoodLogEntry> findPreviousMealEntriesForType(
  List<FoodLogEntry> foodLogs, {
  required MealType mealType,
  required DateTime targetDate,
}) {
  final localTarget = targetDate.toLocal();
  final yesterday = DateTime(
    localTarget.year,
    localTarget.month,
    localTarget.day - 1,
  );
  final yesterdayKey = dateKey(yesterday);
  final matching = foodLogs
      .where((entry) => entry.mealType == mealType && entry.day == yesterdayKey)
      .toList();
  if (matching.isEmpty) {
    return const [];
  }
  matching.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
  return matching;
}
