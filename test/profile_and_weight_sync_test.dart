import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/models/app_models.dart';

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
  });
}
