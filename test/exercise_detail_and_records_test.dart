import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/exercises/domain/exercise_records.dart';
import 'package:trazofit/features/exercises/presentation/pages/exercises_pages.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/shared/widgets/exercise_media_image.dart';

class _FakeExerciseDetailController extends StateNotifier<AppState>
    implements TrazofitController {
  _FakeExerciseDetailController(super.initialState);

  @override
  Exercise? exerciseById(String id) {
    return state.exercises.where((e) => e.id == id).firstOrNull;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Exercise media resolution & personal records calculations', () {
    test('Exercise.fromJson resolves relative gif_url and image paths', () {
      final ex = Exercise.fromJson({
        'id': '0001',
        'name': '3/4 sit-up',
        'image': 'images/0001-2gPfomN.jpg',
        'gif_url': 'videos/0001-2gPfomN.gif',
        'instruction_steps': {
          'es': ['Paso 1', 'Paso 2'],
          'en': ['Step 1', 'Step 2'],
        },
      });

      expect(
        ex.imageUrl,
        equals(
          'https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/images/0001-2gPfomN.jpg',
        ),
      );
      expect(
        ex.animationUrl,
        equals(
          'https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/videos/0001-2gPfomN.gif',
        ),
      );
      expect(ex.instructionsForLanguage('es'), equals(['Paso 1', 'Paso 2']));
      expect(ex.instructionsForLanguage('en'), equals(['Step 1', 'Step 2']));
    });

    test('estimateOneRepMaxEpley computes exact Epley 1RM', () {
      expect(estimateOneRepMaxEpley(100, 1), equals(100.0));
      expect(estimateOneRepMaxEpley(100, 10), closeTo(133.3333, 0.001));
      expect(estimateOneRepMaxEpley(0, 10), equals(0.0));
      expect(estimateOneRepMaxEpley(100, 0), equals(0.0));
    });

    test(
        'calculateExercisePersonalRecords and buildExerciseHistorySessions compute weight, Epley 1RM, set volume and session volume ignoring warmups',
        () {
      const exId = 'bench_001';
      final sessions = [
        WorkoutSession(
          id: 's1',
          routineId: 'r1',
          routineName: 'Push A',
          startedAt: DateTime(2026, 11, 10, 18, 0),
          completedAt: DateTime(2026, 11, 10, 19, 0),
          notes: '',
          sets: [
            // Warmup should be ignored by PRs, included in history
            WorkoutSetEntry(
              id: 'w1',
              exerciseId: exId,
              exerciseName: 'Press banca',
              setNumber: 1,
              weightKg: 60,
              reps: 12,
              isWarmup: true,
              completed: true,
              restSeconds: 60,
              completedAt: DateTime(2026, 11, 10, 18, 5),
            ),
            // 100 x 10 -> vol 1000, Epley 133.33
            WorkoutSetEntry(
              id: 's1_1',
              exerciseId: exId,
              exerciseName: 'Press banca',
              setNumber: 2,
              weightKg: 100,
              reps: 10,
              isWarmup: false,
              completed: true,
              restSeconds: 90,
              completedAt: DateTime(2026, 11, 10, 18, 10),
            ),
            // 100 x 8 -> vol 800 -> total session vol = 1800
            WorkoutSetEntry(
              id: 's1_2',
              exerciseId: exId,
              exerciseName: 'Press banca',
              setNumber: 3,
              weightKg: 100,
              reps: 8,
              isWarmup: false,
              completed: true,
              restSeconds: 90,
              completedAt: DateTime(2026, 11, 10, 18, 15),
            ),
          ],
        ),
        WorkoutSession(
          id: 's2',
          routineId: 'r2',
          routineName: 'Heavy Upper',
          startedAt: DateTime(2026, 11, 25, 19, 0),
          completedAt: DateTime(2026, 11, 25, 20, 0),
          notes: '',
          sets: [
            // Heaviest weight 120 x 2 -> Epley 128.0, set vol 240, session vol 240
            WorkoutSetEntry(
              id: 's2_1',
              exerciseId: exId,
              exerciseName: 'Press banca',
              setNumber: 1,
              weightKg: 120,
              reps: 2,
              isWarmup: false,
              completed: true,
              restSeconds: 120,
              completedAt: DateTime(2026, 11, 25, 19, 10),
            ),
            // Incomplete set must be ignored
            const WorkoutSetEntry(
              id: 's2_2',
              exerciseId: exId,
              exerciseName: 'Press banca',
              setNumber: 2,
              weightKg: 150,
              reps: 5,
              isWarmup: false,
              completed: false,
              restSeconds: 120,
              completedAt: null,
            ),
          ],
        ),
      ];

      final records = calculateExercisePersonalRecords(sessions, exId);
      expect(records.maxWeightKg, equals(120.0));
      expect(records.maxWeightReps, equals(2));
      expect(records.bestEstimated1RmKg, closeTo(133.3333, 0.001));
      expect(records.bestSetVolumeKg, equals(1000.0));
      expect(records.bestSessionVolumeKg, equals(1800.0));

      final history = buildExerciseHistorySessions(sessions, exId);
      expect(history.length, equals(2));
      // Newest session first
      expect(history.first.session.routineName, equals('Heavy Upper'));
      expect(history.first.sets.length, equals(1));
      expect(history.last.session.routineName, equals('Push A'));
      expect(history.last.sets.length, equals(3));
    });
  });

  group('ExerciseDetailPage Hevy-style 3 tabs', () {
    testWidgets(
        'renders white-backed GIF preview, muscles, PRs, History table and Instructions tab',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const exercise = Exercise(
        id: 'bench_001',
        name: 'Barbell Bench Press',
        nameTranslations: {
          'es': 'Press de banca con barra',
          'en': 'Barbell Bench Press',
        },
        muscleGroup: MuscleGroup.chest,
        type: ExerciseType.strength,
        description: 'Movimiento compuesto de empuje horizontal.',
        equipment: 'Barra',
        bodyPart: 'chest',
        primaryMuscles: ['Pectoral mayor'],
        secondaryMuscles: ['Tríceps', 'Deltoides anterior'],
        instructions: ['Fallback step'],
        instructionStepsByLanguage: {
          'es': ['Apoya escápulas en el banco.', 'Baja controlado al pecho.'],
          'en': ['Retract shoulder blades.', 'Lower bar to chest.'],
        },
        commonMistakes: ['Despegar los glúteos del banco.'],
        mediaLabel: '',
        imageAsset: 'assets/images/Pepe_press_banca.png',
      );

      final seededState = AppState.seeded(exercises: const [exercise]).copyWith(
        completedSessions: [
          WorkoutSession(
            id: 's1',
            routineId: 'r1',
            routineName: 'Torso Fuerza',
            startedAt: DateTime(2026, 11, 20, 18, 30),
            completedAt: DateTime(2026, 11, 20, 19, 15),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'set1',
                exerciseId: 'bench_001',
                exerciseName: 'Press de banca con barra',
                setNumber: 1,
                weightKg: 100,
                reps: 10,
                isWarmup: false,
                completed: true,
                restSeconds: 90,
                completedAt: DateTime(2026, 11, 20, 18, 40),
              ),
              WorkoutSetEntry(
                id: 'set2',
                exerciseId: 'bench_001',
                exerciseName: 'Press de banca con barra',
                setNumber: 2,
                weightKg: 120,
                reps: 2,
                isWarmup: false,
                completed: true,
                restSeconds: 120,
                completedAt: DateTime(2026, 11, 20, 18, 45),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith(
              (ref) => _FakeExerciseDetailController(seededState),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const ExerciseDetailPage(exerciseId: 'bench_001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 1: Resumen
      expect(find.text('Resumen'), findsOneWidget);
      expect(find.text('Historial'), findsOneWidget);
      expect(find.text('Indicaciones'), findsOneWidget);
      expect(find.byType(ExerciseMediaImage), findsOneWidget);
      expect(find.text('Pectoral mayor'), findsOneWidget);
      expect(find.text('Tríceps'), findsOneWidget);
      expect(find.text('Récords personales'), findsOneWidget);
      expect(find.text('Mayor peso'), findsOneWidget);
      expect(find.text('120 kg'), findsOneWidget);
      expect(find.text('Mejor 1RM est.'), findsOneWidget);
      expect(find.text('133.3 kg'), findsOneWidget);
      expect(find.text('Mejor vol. serie'), findsOneWidget);
      expect(find.text('1000 kg'), findsOneWidget);
      expect(find.text('Mejor vol. sesión'), findsOneWidget);
      expect(find.text('1240 kg'), findsOneWidget);

      // Tab 2: Historial
      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();
      expect(find.text('Torso Fuerza'), findsOneWidget);
      expect(find.text('SERIE'), findsOneWidget);
      expect(find.text('PESO Y REPS'), findsOneWidget);
      expect(find.text('100 kg × 10'), findsOneWidget);
      expect(find.text('120 kg × 2'), findsOneWidget);

      // Tab 3: Indicaciones
      await tester.tap(find.text('Indicaciones'));
      await tester.pumpAndSettle();
      expect(find.text('Técnica paso a paso'), findsOneWidget);
      expect(find.text('Apoya escápulas en el banco.'), findsOneWidget);
      expect(find.text('Baja controlado al pecho.'), findsOneWidget);
      expect(find.text('Errores comunes'), findsOneWidget);
      expect(find.text('Despegar los glúteos del banco.'), findsOneWidget);
    });
  });
}
