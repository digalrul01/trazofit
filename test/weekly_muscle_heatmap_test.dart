import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';
import 'package:trazofit/core/workout/muscle_heatmap_logic.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const benchExercise = Exercise(
    id: 'ex_bench',
    name: 'Bench Press',
    nameTranslations: {'es': 'Press de banca'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    target: 'pectorals',
    primaryMuscles: ['pectorals'],
    secondaryMuscles: ['triceps', 'front delts'],
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
  );

  const rowExercise = Exercise(
    id: 'ex_row',
    name: 'Barbell Row',
    nameTranslations: {'es': 'Remo con barra'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    target: 'lats',
    primaryMuscles: ['lats'],
    secondaryMuscles: ['biceps'],
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
  );

  group('calculateWeeklyMuscleHeatmap pure logic', () {
    test(
      'weights +1.0 primary and +0.5 secondary, excludes warmups and excludes >7d sessions',
      () {
        final now = DateTime(2026, 12, 2, 18, 0);

        // Recent session (2 days ago): 2 warmup sets (ignored) + 4 working bench sets + 10 working row sets.
        final recentSession = WorkoutSession(
          id: 'recent_1',
          routineId: 'r1',
          routineName: 'Torso',
          startedAt: now.subtract(const Duration(days: 2)),
          completedAt: now.subtract(const Duration(days: 2, hours: -1)),
          notes: '',
          sets: [
            // Warmup sets must be ignored!
            for (var i = 1; i <= 2; i++)
              WorkoutSetEntry(
                id: 'w_$i',
                exerciseId: 'ex_bench',
                exerciseName: 'Press de banca',
                setNumber: i,
                isWarmup: true,
                weightKg: 40,
                reps: 12,
                restSeconds: 60,
                completed: true,
                completedAt: now.subtract(const Duration(days: 2)),
              ),
            // 4 effective bench sets -> chest = 4.0 (medium), triceps = 2.0 (low), front delts = 2.0 (low)
            for (var i = 1; i <= 4; i++)
              WorkoutSetEntry(
                id: 'b_$i',
                exerciseId: 'ex_bench',
                exerciseName: 'Press de banca',
                setNumber: i,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 120,
                completed: true,
                completedAt: now.subtract(const Duration(days: 2)),
              ),
            // 10 effective row sets -> lats = 10.0 (high), biceps = 5.0 (medium)
            for (var i = 1; i <= 10; i++)
              WorkoutSetEntry(
                id: 'r_$i',
                exerciseId: 'ex_row',
                exerciseName: 'Remo con barra',
                setNumber: i,
                isWarmup: false,
                weightKg: 70,
                reps: 10,
                restSeconds: 120,
                completed: true,
                completedAt: now.subtract(const Duration(days: 2)),
              ),
          ],
        );

        // Old session (8 days ago): must be excluded completely from 7-day window.
        final oldSession = WorkoutSession(
          id: 'old_1',
          routineId: 'r1',
          routineName: 'Pierna vieja',
          startedAt: now.subtract(const Duration(days: 8)),
          completedAt: now.subtract(const Duration(days: 8)),
          notes: '',
          sets: [
            for (var i = 1; i <= 6; i++)
              WorkoutSetEntry(
                id: 'old_sq_$i',
                exerciseId: 'ex_squat',
                exerciseName: 'Sentadilla',
                setNumber: i,
                isWarmup: false,
                weightKg: 100,
                reps: 5,
                restSeconds: 180,
                completed: true,
                completedAt: now.subtract(const Duration(days: 8)),
              ),
          ],
        );

        final result = calculateWeeklyMuscleHeatmap(
          [recentSession, oldSession],
          exercises: const [benchExercise, rowExercise],
          now: now,
        );

        expect(result.sessionsCount, equals(1));
        expect(result.effectiveSetsCount, equals(14));
        expect(result.hasData, isTrue);

        // Primary 1.0 & secondary 0.5 exact scores & thresholds
        expect(result.regionLoads['back-latissimus-dorsi-l'], equals(10.0));
        expect(
          result.regionLevels['back-latissimus-dorsi-l'],
          equals(MuscleHeatLevel.high),
        );

        expect(result.regionLoads['front-biceps-brachii-l'], equals(5.0));
        expect(
          result.regionLevels['front-biceps-brachii-l'],
          equals(MuscleHeatLevel.medium),
        );

        expect(result.regionLoads['front-pectoralis-major-r'], equals(4.0));
        expect(
          result.regionLevels['front-pectoralis-major-r'],
          equals(MuscleHeatLevel.medium),
        );

        expect(result.regionLoads['back-triceps-lateral-l'], equals(2.0));
        expect(
          result.regionLevels['back-triceps-lateral-l'],
          equals(MuscleHeatLevel.low),
        );

        expect(result.regionLoads['front-deltoid-r'], equals(2.0));
        expect(
          result.regionLevels['front-deltoid-r'],
          equals(MuscleHeatLevel.low),
        );

        // Excluded >7d session (quads remain none)
        expect(result.regionLoads['front-rectus-femoris-r'], isNull);
        expect(
          result.regionLevels['front-rectus-femoris-r'],
          equals(MuscleHeatLevel.none),
        );

        // Top groups sorted descending: Back (10.0), Biceps (5.0), Chest (4.0)
        expect(result.topGroups.length, equals(3));
        expect(result.topGroups[0].group, equals(MuscleGroup.back));
        expect(result.topGroups[0].equivalentSets, equals(10.0));
        expect(result.topGroups[1].group, equals(MuscleGroup.biceps));
        expect(result.topGroups[2].group, equals(MuscleGroup.chest));
        expect(result.underworkedGroups, contains(MuscleGroup.legs));
      },
    );
  });

  group('MuscleMapWidget heatmap SVG colors & HistoryPage rendering', () {
    test(
      'applyMuscleHeatmapColors renders 3 distinct dataLime intensities with crisp dark outline in light and dark themes',
      () async {
        final frontRaw = await rootBundle.loadString(
          MuscleMapWidget.frontAssetPath,
        );

        final levels = <String, MuscleHeatLevel>{
          'front-pectoralis-major-r': MuscleHeatLevel.high,
          'front-biceps-brachii-r': MuscleHeatLevel.medium,
          'front-deltoid-r': MuscleHeatLevel.low,
        };

        final lightSvg = applyMuscleHeatmapColors(
          svgTemplate: frontRaw,
          heatmapLevels: levels,
          isDark: false,
        );
        final darkSvg = applyMuscleHeatmapColors(
          svgTemplate: frontRaw,
          heatmapLevels: levels,
          isDark: true,
        );

        expect(lightSvg, isNot(contains('#SILHOUETTE_')));
        expect(lightSvg, isNot(contains('#M_')));
        expect(lightSvg, isNot(contains('#S_')));
        expect(lightSvg, contains('stroke="#0A0A0A"'));

        final lightLow = muscleHeatColorForLevel(MuscleHeatLevel.low, isDark: false);
        final lightMedium = muscleHeatColorForLevel(MuscleHeatLevel.medium, isDark: false);
        final lightHigh = muscleHeatColorForLevel(MuscleHeatLevel.high, isDark: false);
        expect({lightLow, lightMedium, lightHigh}.length, equals(3));

        expect(
          lightSvg,
          matches(
            RegExp(
              r'<path[^>]*id="front-pectoralis-major-r"[^>]*fill="#B4F000"[^>]*stroke="#0A0A0A"',
            ),
          ),
        );
        expect(
          lightSvg,
          matches(
            RegExp(r'<path[^>]*id="front-biceps-brachii-r"[^>]*fill="#CEF542"'),
          ),
        );
        expect(
          lightSvg,
          matches(RegExp(r'<path[^>]*id="front-deltoid-r"[^>]*fill="#E6FA9C"')),
        );
        expect(
          lightSvg,
          matches(
            RegExp(
              r'<path[^>]*id="front-rectus-abdominis-upper-r"[^>]*fill="#E7E5E4"',
            ),
          ),
        );

        final darkLow = muscleHeatColorForLevel(MuscleHeatLevel.low, isDark: true);
        final darkMedium = muscleHeatColorForLevel(MuscleHeatLevel.medium, isDark: true);
        final darkHigh = muscleHeatColorForLevel(MuscleHeatLevel.high, isDark: true);
        expect({darkLow, darkMedium, darkHigh}.length, equals(3));

        expect(darkSvg, contains('stroke="#A8A29E"'));
        expect(
          darkSvg,
          matches(
            RegExp(
              r'<path[^>]*id="front-pectoralis-major-r"[^>]*fill="#B4F000"[^>]*stroke="#A8A29E"',
            ),
          ),
        );
        expect(
          darkSvg,
          matches(
            RegExp(r'<path[^>]*id="front-biceps-brachii-r"[^>]*fill="#7FA808"'),
          ),
        );
        expect(
          darkSvg,
          matches(RegExp(r'<path[^>]*id="front-deltoid-r"[^>]*fill="#4B610D"')),
        );
        expect(
          darkSvg,
          matches(
            RegExp(
              r'<path[^>]*id="front-rectus-abdominis-upper-r"[^>]*fill="#333333"',
            ),
          ),
        );
      },
    );

    testWidgets(
      'HistoryPage renders weekly muscle heatmap card with legend, top groups and empty state',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        final now = DateTime.now();
        final inWeekDate = calendarWeekBounds(
          now,
        ).start.add(const Duration(hours: 12));
        final recentSession = WorkoutSession(
          id: 'hist_recent',
          routineId: 'r1',
          routineName: 'Empuje',
          startedAt: inWeekDate,
          completedAt: inWeekDate,
          notes: '',
          sets: [
            for (var i = 1; i <= 4; i++)
              WorkoutSetEntry(
                id: 'hb_$i',
                exerciseId: 'ex_bench',
                exerciseName: 'Press de banca',
                setNumber: i,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 120,
                completed: true,
                completedAt: inWeekDate,
              ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise, rowExercise],
          ).copyWith(completedSessions: [recentSession]),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => controller),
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
              home: const HistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mapa muscular semanal (Lun–Dom)'), findsOneWidget);
        expect(find.text('Baja'), findsOneWidget);
        expect(find.text('Media'), findsOneWidget);
        expect(find.text('Alta'), findsOneWidget);
        expect(find.text('Pectorales · 4'), findsOneWidget);
        expect(find.byType(SvgPicture), findsNWidgets(2));
      },
    );

    testWidgets(
      'HistoryPage renders weekly muscle heatmap empty state in dark theme',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        final emptyRepo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise, rowExercise],
          ).copyWith(completedSessions: const []),
        );
        final emptyController = TrazofitController(
          repository: emptyRepo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await emptyController.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => emptyController),
            ],
            child: MaterialApp(
              theme: AppTheme.dark(),
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const HistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mapa muscular semanal (Lun–Dom)'), findsOneWidget);
        expect(
          find.text(
            'Completa un entrenamiento esta semana (Lun–Dom) para ver tu carga muscular semanal.',
          ),
          findsOneWidget,
        );
        expect(find.byType(SvgPicture), findsNWidgets(2));
      },
    );

    testWidgets(
      'HistoryPage shows 0 workouts in 7–13 Dic when last session was Sat 5 Dic and navigates back to previous week',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        await withClock(Clock.fixed(DateTime(2026, 12, 9, 12, 0)), () async {
          final dec5Session = WorkoutSession(
            id: 'dec5_session',
            routineId: 'r1',
            routineName: 'Torso Sábado',
            startedAt: DateTime(2026, 12, 5, 17, 0),
            completedAt: DateTime(2026, 12, 5, 18, 0),
            notes: '',
            sets: [
              for (var i = 1; i <= 4; i++)
                WorkoutSetEntry(
                  id: 'dec5_$i',
                  exerciseId: 'ex_bench',
                  exerciseName: 'Press de banca',
                  setNumber: i,
                  isWarmup: false,
                  weightKg: 80,
                  reps: 8,
                  restSeconds: 120,
                  completed: true,
                  completedAt: DateTime(2026, 12, 5, 17, 15 + i),
                ),
            ],
          );

          final repo = _InMemoryRepo(
            AppState.seeded(
              exercises: const [benchExercise, rowExercise],
            ).copyWith(completedSessions: [dec5Session]),
          );
          final controller = TrazofitController(
            repository: repo,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await controller.load();

          expect(controller.state.weeklyWorkouts, equals(0));
          expect(controller.state.weeklyVolume, equals(0));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith((ref) => controller),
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
                home: const HistoryPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Esta semana (Lun–Dom) · 7–13 Dic'),
            findsOneWidget,
          );
          expect(find.text('0 series efectivas'), findsOneWidget);
          expect(find.text('0 kg'), findsOneWidget);
          expect(find.text('0'), findsOneWidget);
          expect(find.text('Torso Sábado'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('history_prev_week_btn')));
          await tester.pumpAndSettle();

          expect(find.text('Lun–Dom · 30 Nov – 6 Dic'), findsOneWidget);
          expect(find.text('4 series efectivas'), findsOneWidget);
          expect(find.text('1'), findsOneWidget);
          expect(find.text('2.560 kg'), findsAtLeastNWidgets(1));

          await tester.tap(find.byKey(const ValueKey('history_next_week_btn')));
          await tester.pumpAndSettle();

          expect(
            find.text('Esta semana (Lun–Dom) · 7–13 Dic'),
            findsOneWidget,
          );
          expect(find.text('0 series efectivas'), findsOneWidget);
        });
      },
    );
  });
}
