import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

class FakeTrazofitController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeTrazofitController(super.initialState);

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
    expect(find.text('72,0'), findsAtLeastNWidgets(1));
  });
}
