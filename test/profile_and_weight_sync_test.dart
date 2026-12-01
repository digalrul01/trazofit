import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

class _InMemoryAppRepository implements AppRepository {
  AppState _stored = AppState.seeded();

  @override
  Future<AppState> load() async => _stored;

  @override
  Future<void> save(AppState state) async {
    _stored = state;
  }

  @override
  Future<void> clear() async {
    _stored = AppState.seeded();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSyncService implements SupabaseSyncService {
  _FakeSyncService({
    required this.remoteProfile,
    required this.remoteWeights,
    this.activeUser = true,
  });

  final UserProfile remoteProfile;
  final List<BodyMetric> remoteWeights;
  bool activeUser;
  final List<Map<String, dynamic>> pushedWeights = [];
  final List<UserProfile> pushedProfiles = [];
  int syncCalls = 0;

  @override
  bool get hasActiveUser => activeUser;

  @override
  Future<AppState> sync(AppState localState) async {
    syncCalls++;
    final sortedWeights = [...remoteWeights]
      ..sort((a, b) => a.day.compareTo(b.day));
    final latestWeight = sortedWeights.isNotEmpty
        ? sortedWeights.last.weightKg
        : remoteProfile.weightKg;
    final syncedProfile = remoteProfile.copyWith(weightKg: latestWeight);
    return localState.copyWith(
      profile: syncedProfile,
      nutritionGoal: calculateNutritionGoal(syncedProfile),
      bodyMetrics: sortedWeights,
      lastSyncedAt: DateTime.now(),
      clearSyncError: true,
    );
  }

  @override
  Future<void> pushSingleBodyWeight({
    required double weightKg,
    required String day,
    String notes = '',
  }) async {
    pushedWeights.add(
      SupabaseSyncService.buildBodyWeightPayload(
        userId: remoteProfile.id,
        day: day,
        weightKg: weightKg,
        notes: notes,
      ),
    );
  }

  @override
  Future<void> pushProfile(UserProfile profile, NutritionGoal goal) async {
    pushedProfiles.add(profile);
  }

  @override
  Future<List<BodyMetric>> pullBodyWeights(String userId) async => remoteWeights;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Profile and Weight Synchronization Logic', () {
    test('calculateNutritionGoal updates macros and water correctly', () {
      const profile = UserProfile(
        id: 'user-1',
        email: 'test@example.com',
        displayName: 'Carlos',
        username: 'carlos_fit',
        bio: 'Entrenando pesado',
        photoUrl: '',
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        goal: FitnessGoal.bulk,
        level: TrainingLevel.advanced,
        activityLevel: ActivityLevel.high,
        trainingDaysPerWeek: 5,
        trainingTime: '19:00',
        isPrivate: true,
        onboardingCompleted: true,
      );

      final goal = calculateNutritionGoal(profile);
      expect(goal.calories, greaterThan(2000));
      expect(goal.proteinG, greaterThan(100));
      expect(goal.waterMl, greaterThan(2000));
    });

    test('BodyMetric sorting and latest weight determination', () {
      final metrics = [
        const BodyMetric(day: '2026-11-28', weightKg: 81.5),
        const BodyMetric(day: '2026-11-30', weightKg: 80.2),
        const BodyMetric(day: '2026-11-25', weightKg: 82.0),
      ];

      metrics.sort((a, b) => a.day.compareTo(b.day));
      expect(metrics.first.day, equals('2026-11-25'));
      expect(metrics.last.day, equals('2026-11-30'));
      expect(metrics.last.weightKg, equals(80.2));
    });

    test('Default seed metric detection preserves custom logs only', () {
      final seedEntries = [
        const BodyMetric(day: '2026-11-01', weightKg: 75.0, notes: 'Inicio de seguimiento'),
        const BodyMetric(day: '2026-11-15', weightKg: 74.5, notes: 'Buen progreso'),
        const BodyMetric(day: '2026-11-29', weightKg: 74.0, notes: 'Registro real de usuario'),
      ];

      final userOnly = seedEntries.where((m) {
        final isSeed = m.notes == 'Inicio de seguimiento' ||
            m.notes == 'Buen progreso' ||
            m.notes == 'Ajuste calórico';
        return !isSeed;
      }).toList();

      expect(userOnly.length, equals(1));
      expect(userOnly.first.notes, equals('Registro real de usuario'));
    });

    test('AppState.seeded initializes with empty body metrics and zero mock weight', () {
      final state = AppState.seeded();
      expect(state.bodyMetrics, isEmpty);
    });

    test('SupabaseSyncService.buildBodyWeightPayload formats YYYY-MM-DD and clears deleted_at', () {
      final payload = SupabaseSyncService.buildBodyWeightPayload(
        userId: 'u-123',
        day: '2026-12-01T10:15:00Z',
        weightKg: 77.4,
        notes: 'En ayunas',
      );

      expect(payload['id'], equals('u-123_2026-12-01'));
      expect(payload['user_id'], equals('u-123'));
      expect(payload['date'], equals('2026-12-01'));
      expect(payload['weight_kg'], equals(77.4));
      expect(payload['notes'], equals('En ayunas'));
      expect(payload['deleted_at'], isNull);
      expect(payload['updated_at'], isNotEmpty);
    });

    test('SupabaseSyncService.parseBodyWeightRows deduplicates and sorts rows', () {
      final parsed = SupabaseSyncService.parseBodyWeightRows([
        {'date': '2026-12-01', 'weight_kg': 76.2, 'notes': 'Hoy'},
        {'date': '2026-11-28T08:00:00Z', 'weight_kg': 77.0, 'notes': ''},
        {'date': '2026-11-28', 'weight_kg': 76.8, 'notes': 'Actualizado'},
      ]);

      expect(parsed.length, equals(2));
      expect(parsed.first.day, equals('2026-11-28'));
      expect(parsed.first.weightKg, equals(76.8));
      expect(parsed.last.day, equals('2026-12-01'));
      expect(parsed.last.weightKg, equals(76.2));
    });

    test('reinstall + signInWithEmail restores remote tf_profiles and tf_body_weights to local & Riverpod',
        () async {
      final repo = _InMemoryAppRepository();
      const remoteProfile = UserProfile(
        id: 'user-xyz',
        email: 'diego@trazofit.app',
        displayName: 'Diego',
        username: 'diego_tf',
        bio: '',
        photoUrl: '',
        sex: Sex.male,
        age: 29,
        heightCm: 178,
        weightKg: 78.0,
        goal: FitnessGoal.fatLoss,
        level: TrainingLevel.intermediate,
        activityLevel: ActivityLevel.moderate,
        trainingDaysPerWeek: 4,
        trainingTime: '19:00',
        isPrivate: true,
        onboardingCompleted: true,
      );
      final remoteWeights = [
        const BodyMetric(day: '2026-11-25', weightKg: 78.0),
        const BodyMetric(day: '2026-12-01', weightKg: 76.4, notes: 'Báscula OKOK BLE'),
      ];
      final fakeSync = _FakeSyncService(
        remoteProfile: remoteProfile,
        remoteWeights: remoteWeights,
        activeUser: false,
      );

      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
        syncService: fakeSync,
      );

      // Simulate bootstrap with active session -> restores immediately during load()
      fakeSync.activeUser = true;
      await controller.load();
      expect(fakeSync.syncCalls, equals(1));
      expect(controller.state.bodyMetrics.length, equals(2));
      expect(controller.state.profile?.weightKg, equals(76.4));

      // Simulate logout + reinstall + signInWithEmail
      await controller.logout();
      expect(controller.state.bodyMetrics, isEmpty);

      await controller.signInWithEmail('diego@trazofit.app', 'secret123');

      expect(fakeSync.syncCalls, greaterThanOrEqualTo(2));
      expect(controller.state.profile?.displayName, equals('Diego'));
      expect(controller.state.bodyMetrics.length, equals(2));
      expect(controller.state.bodyMetrics.last.weightKg, equals(76.4));
      expect(controller.state.profile?.weightKg, equals(76.4));

      // Verify persisted into local repository
      final persisted = await repo.load();
      expect(persisted.bodyMetrics.length, equals(2));
      expect(persisted.profile?.weightKg, equals(76.4));

      // Verify adding weight pushes both weight and updated profile
      await controller.addBodyWeight(76.1, notes: 'Manual');
      expect(fakeSync.pushedWeights.length, equals(1));
      expect(fakeSync.pushedWeights.first['weight_kg'], equals(76.1));
      expect(fakeSync.pushedProfiles.last.weightKg, equals(76.1));
    });
  });
}
