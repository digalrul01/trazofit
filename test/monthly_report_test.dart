import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/reports/monthly_report_logic.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/reports/presentation/pages/monthly_report_page.dart';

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

  const bench = Exercise(
    id: 'ex_bench',
    name: 'Bench Press',
    nameTranslations: {'es': 'Press de banca', 'en': 'Bench Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
    target: 'pectorals',
    primaryMuscles: ['pectorals'],
    secondaryMuscles: ['triceps', 'delts'],
  );

  const row = Exercise(
    id: 'ex_row',
    name: 'Barbell Row',
    nameTranslations: {'es': 'Remo con barra', 'en': 'Barbell Row'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_remo_barra.png',
    target: 'upper back',
    primaryMuscles: ['upper back'],
    secondaryMuscles: ['biceps'],
  );

  const chicken = FoodProduct(
    id: 'p_chicken',
    barcode: '',
    name: 'Pollo',
    brand: '',
    imageUrl: '',
    caloriesPer100g: 200,
    proteinPer100g: 25,
    carbsPer100g: 0,
    fatPer100g: 5,
    servingQuantityG: 100,
    servingLabel: '100 g',
  );

  WorkoutSession buildCompletedSession({
    required String id,
    required DateTime start,
    required int durationMinutes,
    required double benchKg,
    bool includeRow = false,
  }) {
    return WorkoutSession(
      id: id,
      routineId: 'r_torso',
      routineName: 'Torso',
      startedAt: start,
      completedAt: start.add(Duration(minutes: durationMinutes)),
      notes: '',
      sets: [
        WorkoutSetEntry(
          id: '${id}_w1',
          exerciseId: 'ex_bench',
          exerciseName: 'Press de banca',
          setNumber: 1,
          isWarmup: true,
          weightKg: 40,
          reps: 10,
          restSeconds: 60,
          completed: true,
          completedAt: start.add(const Duration(minutes: 5)),
        ),
        WorkoutSetEntry(
          id: '${id}_s1',
          exerciseId: 'ex_bench',
          exerciseName: 'Press de banca',
          setNumber: 1,
          isWarmup: false,
          weightKg: benchKg,
          reps: 8,
          restSeconds: 120,
          completed: true,
          completedAt: start.add(const Duration(minutes: 10)),
        ),
        WorkoutSetEntry(
          id: '${id}_s2',
          exerciseId: 'ex_bench',
          exerciseName: 'Press de banca',
          setNumber: 2,
          isWarmup: false,
          weightKg: benchKg,
          reps: 8,
          restSeconds: 120,
          completed: true,
          completedAt: start.add(const Duration(minutes: 15)),
        ),
        if (includeRow)
          WorkoutSetEntry(
            id: '${id}_r1',
            exerciseId: 'ex_row',
            exerciseName: 'Remo con barra',
            setNumber: 1,
            isWarmup: false,
            weightKg: 70,
            reps: 10,
            restSeconds: 120,
            completed: true,
            completedAt: start.add(const Duration(minutes: 25)),
          ),
      ],
    );
  }

  group('MonthlyReport logic calculations', () {
    test(
      'computes monthly workout KPIs, deltas, streak, PRs, muscle breakdown, nutrition averages & body weight trend',
      () {
        // Previous month (October 2026): 1 workout (40m, 80kg bench -> 40*10 + 2*80*8 = 1680 kg)
        final octSession = buildCompletedSession(
          id: 'oct_1',
          start: DateTime(2026, 10, 15, 18),
          durationMinutes: 40,
          benchKg: 80,
        );

        // Target month (November 2026): 2 consecutive days (Nov 10 & Nov 11) with PR increase (90kg bench)
        final nov1 = buildCompletedSession(
          id: 'nov_1',
          start: DateTime(2026, 11, 10, 18),
          durationMinutes: 50,
          benchKg: 85,
          includeRow: true,
        );
        final nov2 = buildCompletedSession(
          id: 'nov_2',
          start: DateTime(2026, 11, 11, 18),
          durationMinutes: 60,
          benchKg: 90,
        );

        final foodLogs = [
          FoodLogEntry(
            id: 'f1',
            product: chicken,
            loggedAt: DateTime(2026, 11, 10, 13),
            mealType: MealType.lunch,
            quantityGrams: 500,
            servings: 1,
            calories: 2000,
            proteinG: 150,
            carbsG: 200,
            fatG: 60,
          ),
          FoodLogEntry(
            id: 'f2',
            product: chicken,
            loggedAt: DateTime(2026, 11, 11, 13),
            mealType: MealType.lunch,
            quantityGrams: 600,
            servings: 1,
            calories: 2400,
            proteinG: 170,
            carbsG: 240,
            fatG: 70,
          ),
        ];

        final bodyMetrics = const [
          BodyMetric(day: '2026-11-02', weightKg: 78.4),
          BodyMetric(day: '2026-11-28', weightKg: 77.6),
        ];

        final report = calculateMonthlyReport(
          targetMonth: DateTime(2026, 11, 1),
          completedSessions: [octSession, nov1, nov2],
          exercises: const [bench, row],
          foodLogs: foodLogs,
          bodyMetrics: bodyMetrics,
        );

        expect(report.monthKey, equals('2026-11'));
        expect(report.workoutsCount, equals(2));
        expect(report.workoutsDelta, equals(1)); // 2 vs 1 in October
        expect(report.totalDuration.inMinutes, equals(110));
        expect(report.durationDelta.inMinutes, equals(70));
        expect(
          report.effectiveSetsCount,
          equals(5),
        ); // 3 sets in nov1 + 2 sets in nov2
        expect(report.effectiveSetsDelta, equals(3)); // 5 vs 2 in October
        expect(report.trainedDays, equals({10, 11}));
        expect(report.longestStreakDays, equals(2));
        expect(report.yearlySeries.length, equals(12));
        expect(
          report.yearlySeries[10].workoutsCount,
          equals(2),
        ); // November (index 10)
        expect(
          report.yearlySeries[9].workoutsCount,
          equals(1),
        ); // October (index 9)

        // Top exercises & muscles
        expect(report.topExercises.first.exerciseId, equals('ex_bench'));
        expect(report.topExercises.first.sessionsCount, equals(2));
        expect(report.muscleBreakdown.first.group, equals(MuscleGroup.chest));
        expect(report.muscleBreakdown.first.effectiveSetsCount, equals(4));
        expect(
          report.muscleHeatmapLevels.values.any(
            (lvl) => lvl != MuscleHeatLevel.none,
          ),
          isTrue,
        );

        // PRs achieved in November (weight & 1RM improvements)
        expect(report.personalRecords, isNotEmpty);
        expect(
          report.personalRecords.any(
            (entry) =>
                entry.record.exerciseId == 'ex_bench' &&
                entry.record.value.contains('90'),
          ),
          isTrue,
        );

        // Nutrition & body weight
        expect(report.nutritionAndWeight.hasNutrition, isTrue);
        expect(report.nutritionAndWeight.nutritionDaysCount, equals(2));
        expect(report.nutritionAndWeight.avgDailyCalories, closeTo(2200, 0.01));
        expect(report.nutritionAndWeight.avgDailyProteinG, closeTo(160, 0.01));
        expect(report.nutritionAndWeight.hasWeight, isTrue);
        expect(report.nutritionAndWeight.startWeightKg, equals(78.4));
        expect(report.nutritionAndWeight.endWeightKg, equals(77.6));
        expect(report.nutritionAndWeight.weightDeltaKg, closeTo(-0.8, 0.01));

        // Home popup picks closed previous month (Nov when reference is Dec 2, 2026) and hides when dismissed
        final popup = resolveHomeMonthlyReportPopup(
          completedSessions: [octSession, nov1, nov2],
          exercises: const [bench, row],
          foodLogs: foodLogs,
          bodyMetrics: bodyMetrics,
          now: DateTime(2026, 12, 2),
        );
        expect(popup?.monthKey, equals('2026-11'));

        final dismissed = resolveHomeMonthlyReportPopup(
          completedSessions: [octSession, nov1, nov2],
          exercises: const [bench, row],
          foodLogs: foodLogs,
          bodyMetrics: bodyMetrics,
          dismissedMonthKeys: const {'2026-11'},
          now: DateTime(2026, 12, 2),
        );
        expect(dismissed, isNull);
      },
    );
  });

  group('Home MonthlyReport popup & MonthlyReportPage widget tests', () {
    testWidgets(
      'HomePage displays monthly report popup, opens MonthlyReportPage, switches metrics, shares safely, and dismisses cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(720, 2000);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final now = DateTime.now();
        final prevMonth = DateTime(now.year, now.month - 1, 10, 18);
        final prevSession = buildCompletedSession(
          id: 's_prev_popup',
          start: prevMonth,
          durationMinutes: 55,
          benchKg: 85,
          includeRow: true,
        );

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [bench, row]).copyWith(
            completedSessions: [prevSession],
            foodLogs: [
              FoodLogEntry(
                id: 'fl_prev',
                product: chicken,
                loggedAt: prevMonth,
                mealType: MealType.lunch,
                quantityGrams: 400,
                servings: 1,
                calories: 2100,
                proteinG: 155,
                carbsG: 180,
                fatG: 65,
              ),
            ],
            bodyMetrics: [
              BodyMetric(
                day:
                    '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}-05',
                weightKg: 79.0,
              ),
              BodyMetric(
                day:
                    '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}-20',
                weightKg: 78.2,
              ),
            ],
          ),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        final dismissedNotifier = DismissedMonthlyReportsNotifier(
          loadFromPrefs: false,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => controller),
              dismissedMonthlyReportsProvider.overrideWith(
                (ref) => dismissedNotifier,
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
              home: const HomePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Home popup appears with Ver informe and Descartar
        expect(
          find.byKey(const ValueKey('home_monthly_report_banner')),
          findsOneWidget,
        );
        expect(find.byTooltip('Ver informe'), findsOneWidget);
        expect(find.byTooltip('Descartar'), findsOneWidget);
        expect(find.text('Tu informe de noviembre está listo'), findsOneWidget);
        expect(
          tester
              .renderObject<RenderParagraph>(
                find.byKey(const ValueKey('home_monthly_report_title')),
              )
              .didExceedMaxLines,
          isFalse,
        );
        expect(
          tester
              .getSize(find.byKey(const ValueKey('home_monthly_report_banner')))
              .height,
          lessThan(72),
        );

        // Keep the report-page assertions at the established wide test size;
        // the narrow viewport above targets the Home banner specifically.
        tester.view.physicalSize = const Size(960, 2000);
        await tester.pumpAndSettle();

        // Tap Ver informe -> opens full MonthlyReportPage
        await tester.tap(find.byTooltip('Ver informe'));
        await tester.pumpAndSettle();

        expect(find.byType(MonthlyReportPage), findsOneWidget);
        expect(find.text('Informe mensual'), findsOneWidget);
        expect(find.text('Compartir'), findsOneWidget);
        expect(find.text('Evolución mensual'), findsOneWidget);
        expect(find.textContaining('Noviembre · '), findsOneWidget);

        // Switch metric chip to Volumen
        await tester.tap(find.text('Volumen').last);
        await tester.pump();

        // Scroll to verify nutrition, body weight, muscle map & PRs render cleanly
        await tester.scrollUntilVisible(
          find.byType(MuscleMapWidget),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(MuscleMapWidget), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Récords personales del mes'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Récords personales del mes'), findsOneWidget);

        // Navigate back to Home and dismiss popup
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Descartar'));
        await tester.pumpAndSettle();

        expect(find.text('Ver informe'), findsNothing);
        expect(
          dismissedNotifier.state.contains(monthReportKey(prevMonth)),
          isTrue,
        );
      },
    );

    testWidgets(
      'availableMonthlyReportMonths and MonthlyReportPage dropdown sort strictly by (year, month) descending across years',
      (tester) async {
        final sessions = [
          buildCompletedSession(
            id: 'y25_jul',
            start: DateTime(2025, 7, 10, 18),
            durationMinutes: 40,
            benchKg: 70,
          ),
          buildCompletedSession(
            id: 'y26_sep',
            start: DateTime(2026, 9, 14, 18),
            durationMinutes: 45,
            benchKg: 80,
          ),
          buildCompletedSession(
            id: 'y25_sep',
            start: DateTime(2025, 9, 5, 18),
            durationMinutes: 40,
            benchKg: 72.5,
          ),
          buildCompletedSession(
            id: 'y26_oct',
            start: DateTime(2026, 10, 12, 18),
            durationMinutes: 50,
            benchKg: 82.5,
          ),
        ];

        final months = availableMonthlyReportMonths(
          completedSessions: sessions,
          now: DateTime(2026, 12, 2),
        );

        expect(
          months.map(monthReportKey).toList(),
          equals([
            '2026-12',
            '2026-11',
            '2026-10',
            '2026-09',
            '2025-09',
            '2025-07',
          ]),
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [bench, row],
          ).copyWith(completedSessions: sessions),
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
              home: MonthlyReportPage(initialMonth: DateTime(2026, 11, 1)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open month selector dropdown
        await tester.tap(find.byIcon(Icons.arrow_drop_down_rounded));
        await tester.pumpAndSettle();

        final menuItems = tester
            .widgetList<PopupMenuItem<DateTime>>(
              find.byType(PopupMenuItem<DateTime>),
            )
            .map((item) => monthReportKey(item.value!))
            .toList();

        expect(
          menuItems.take(6).toList(),
          equals([
            '2026-12',
            '2026-11',
            '2026-10',
            '2026-09',
            '2025-09',
            '2025-07',
          ]),
        );
      },
    );

    test(
      'AppState weeklyWorkoutsAt & weeklyVolumeAt follow Monday–Sunday calendar week and reset on Monday',
      () {
        // Sunday Dec 6, 2026 vs Monday Dec 7, 2026
        final sundayNight = DateTime(2026, 12, 6, 21, 20);
        final mondayNight = DateTime(2026, 12, 7, 21, 20);
        final todayMorning = buildCompletedSession(
          id: 'dec_7_am',
          start: DateTime(2026, 12, 7, 9, 0),
          durationMinutes: 45,
          benchKg: 80,
        );
        final prevDec = buildCompletedSession(
          id: 'dec_4',
          start: DateTime(2026, 12, 4, 18, 0),
          durationMinutes: 50,
          benchKg: 85,
        );
        final olderNov = buildCompletedSession(
          id: 'nov_25',
          start: DateTime(2026, 11, 25, 18, 0),
          durationMinutes: 40,
          benchKg: 70,
        );

        final state = AppState.seeded(
          exercises: const [bench],
        ).copyWith(completedSessions: [todayMorning, prevDec, olderNov]);

        expect(state.weeklyWorkoutsAt(referenceDate: sundayNight), equals(1));
        expect(
          state.weeklyVolumeAt(referenceDate: sundayNight),
          equals(prevDec.totalVolume),
        );
        expect(state.weeklyWorkoutsAt(referenceDate: mondayNight), equals(1));
        expect(
          state.weeklyVolumeAt(referenceDate: mondayNight),
          equals(todayMorning.totalVolume),
        );
      },
    );

    testWidgets(
      'MonthlyReportPage renders month pill and positive KPI delta badges (+4, +3h 26m) with contrasting colors',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final novSessions = [
          buildCompletedSession(
            id: 'nov_1',
            start: DateTime(2026, 11, 3, 18, 0),
            durationMinutes: 50,
            benchKg: 80,
          ),
          buildCompletedSession(
            id: 'nov_2',
            start: DateTime(2026, 11, 10, 18, 0),
            durationMinutes: 52,
            benchKg: 82.5,
          ),
          buildCompletedSession(
            id: 'nov_3',
            start: DateTime(2026, 11, 17, 18, 0),
            durationMinutes: 52,
            benchKg: 85,
          ),
          buildCompletedSession(
            id: 'nov_4',
            start: DateTime(2026, 11, 24, 18, 0),
            durationMinutes: 52,
            benchKg: 87.5,
          ),
        ];

        final state = AppState.seeded(
          exercises: const [bench],
        ).copyWith(completedSessions: novSessions);
        final controller = TrazofitController(
          repository: _InMemoryRepo(state),
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((_) => controller),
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
              home: MonthlyReportPage(initialMonth: DateTime(2026, 11, 1)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('4'), findsWidgets);
        expect(find.text('3h 26m'), findsOneWidget);

        // Positive delta badges (+4 and +3h 26m) must use high-contrast text vs background
        for (final deltaLabel in ['+4', '+3h 26m']) {
          final text = tester.widget<Text>(find.text(deltaLabel));
          final container = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text(deltaLabel),
                  matching: find.byType(Container),
                )
                .first,
          );
          final box = container.decoration! as BoxDecoration;
          expect(box.color, isNotNull);
          expect(text.style?.color, isNotNull);
          expect(box.color, isNot(equals(text.style?.color)));
        }
      },
    );
  });
}
