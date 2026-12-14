import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

class FakeTrazofitController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeTrazofitController(super.initialState);

  @override
  WorkoutSetEntry? personalRecordForExercise(String exerciseId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestWidget({List<BodyMetric>? bodyMetrics}) {
    final state = AppState.seeded().copyWith(
      bodyMetrics: bodyMetrics ?? [],
    );

    return ProviderScope(
      overrides: [
        trazofitControllerProvider.overrideWith((ref) {
          return FakeTrazofitController(state);
        }),
      ],
      child: MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: const [
          AppTranslations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('es'),
          Locale('en'),
        ],
        home: const HistoryPage(),
      ),
    );
  }

  testWidgets('renders HistoryPage and switches to Body Weight tab with empty data',
      (tester) async {
    await tester.pumpWidget(buildTestWidget(bodyMetrics: []));
    await tester.pumpAndSettle();

    // Switch to Body Weight tab
    final bodyWeightTab = find.text('Peso corporal');
    expect(bodyWeightTab, findsOneWidget);
    await tester.tap(bodyWeightTab);
    await tester.pumpAndSettle();

    // Check elements
    expect(find.text('Báscula BLE'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('1M'), findsOneWidget);
    expect(find.text('3M'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
  });

  testWidgets('renders HistoryPage and switches to Body Weight tab with records',
      (tester) async {
    final metrics = [
      BodyMetric(day: '2026-11-20', weightKg: 73.0),
      BodyMetric(day: '2026-11-25', weightKg: 72.5),
      BodyMetric(day: '2026-11-28', weightKg: 72.0),
    ];

    await tester.pumpWidget(buildTestWidget(bodyMetrics: metrics));
    await tester.pumpAndSettle();

    final bodyWeightTab = find.text('Peso corporal');
    await tester.tap(bodyWeightTab);
    await tester.pumpAndSettle();

    expect(find.text('Báscula BLE'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('1M'), findsOneWidget);
    expect(find.text('3M'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('72,00'), findsAtLeastNWidgets(1));
  });

  testWidgets(
      'body weight keeps two decimals in summary, records, edit form and chart tooltip',
      (tester) async {
    final metrics = [
      BodyMetric(day: '2026-11-20', weightKg: 72.34),
      BodyMetric(day: '2026-11-27', weightKg: 72.88),
    ];

    await tester.pumpWidget(buildTestWidget(bodyMetrics: metrics));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peso corporal'));
    await tester.pumpAndSettle();

    expect(find.text('72,88'), findsOneWidget);
    expect(find.textContaining('+0,54 kg esta sem.'), findsOneWidget);

    final chartFinder = find.byType(LineChart);
    await tester.scrollUntilVisible(
      chartFinder,
      250,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ).first,
    );
    final chart = tester.widget<LineChart>(chartFinder);
    final sideTitles = chart.data.titlesData.leftTitles.sideTitles;
    expect(sideTitles.interval, equals(0.5));
    expect(chart.data.minY, lessThan(72.34));
    expect(chart.data.maxY, greaterThan(72.88));
    expect(
      (chart.data.maxY - chart.data.minY) / sideTitles.interval!,
      lessThanOrEqualTo(6),
    );

    final bar = chart.data.lineBarsData.single;
    final tooltip = chart.data.lineTouchData.touchTooltipData.getTooltipItems([
      LineBarSpot(bar, 0, bar.spots.first),
    ]).single!;
    expect(tooltip.children!.single.text, equals('72,34 kg'));

    await tester.scrollUntilVisible(
      find.text('72,88 kg'),
      250,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ).first,
    );
    await tester.tap(find.byTooltip('Editar').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      equals('72,88'),
    );
  });

  testWidgets(
      'History PR badge uses theme onSurface text and trophy icon in light & dark',
      (tester) async {
    final completedAt = DateTime(2026, 11, 28, 11, 0);
    final session = WorkoutSession(
      id: 'sess-pr-contrast',
      routineId: 'r1',
      routineName: 'Torso A',
      startedAt: DateTime(2026, 11, 28, 10, 0),
      completedAt: completedAt,
      notes: '',
      sets: [
        WorkoutSetEntry(
          id: 's1',
          exerciseId: 'bench_press',
          exerciseName: 'Press de banca',
          setNumber: 1,
          isWarmup: false,
          weightKg: 80,
          reps: 8,
          restSeconds: 90,
          completed: true,
          completedAt: completedAt,
        ),
      ],
    );

    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final state = AppState.seeded().copyWith(completedSessions: [session]);
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('history_${theme.brightness.name}'),
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeTrazofitController(state);
            }),
          ],
          child: MaterialApp(
            theme: theme,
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

      final verticalScrollable = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      final trophyFinder = find.byIcon(Icons.emoji_events_outlined);
      await tester.scrollUntilVisible(
        trophyFinder,
        300,
        scrollable: verticalScrollable.first,
      );
      await tester.pumpAndSettle();

      final trophyIcon = tester.widget<Icon>(trophyFinder);
      expect(trophyIcon.color, theme.colorScheme.onSurface);
      final prRowFinder = find.ancestor(
        of: trophyFinder,
        matching: find.byType(Row),
      );
      final prText = tester.widget<Text>(
        find.descendant(
          of: prRowFinder.first,
          matching: find.textContaining('PR'),
        ),
      );
      expect(prText.style?.color, theme.colorScheme.onSurface);
    }
  });

  testWidgets('HistoryPage formats volume with AppNumberFormat in ES and EN',
      (tester) async {
    final now = DateTime.now();
    final session = WorkoutSession(
      id: 'sess-volume-format',
      routineId: 'r1',
      routineName: 'Pierna',
      startedAt: now.subtract(const Duration(hours: 1)),
      completedAt: now,
      notes: '',
      sets: [
        WorkoutSetEntry(
          id: 's1',
          exerciseId: 'squat',
          exerciseName: 'Sentadilla',
          setNumber: 1,
          isWarmup: false,
          weightKg: 113,
          reps: 20,
          restSeconds: 90,
          completed: true,
          completedAt: now,
        ),
      ],
    );

    for (final entry in [
      (
        const Locale('es'),
        ExerciseCatalogLanguage.spanish,
        '2.260 kg',
      ),
      (
        const Locale('en'),
        ExerciseCatalogLanguage.english,
        '2,260 kg',
      ),
    ]) {
      final base = AppState.seeded();
      final state = base.copyWith(
        profile: base.profile!.copyWith(exerciseLanguage: entry.$2),
        deviceLanguage: entry.$2,
        completedSessions: [session],
      );
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('history_${entry.$1.languageCode}'),
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeTrazofitController(state);
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: entry.$1,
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

      final verticalScrollable = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      await tester.scrollUntilVisible(
        find.textContaining(entry.$3),
        300,
        scrollable: verticalScrollable.first,
      );
      expect(find.textContaining(entry.$3), findsAtLeastNWidgets(1));
    }
  });
}
