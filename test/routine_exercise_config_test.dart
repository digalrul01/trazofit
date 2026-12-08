import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';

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

  Widget buildTestWidget() {
    final state = AppState.seeded();

    return ProviderScope(
      overrides: [
        trazofitControllerProvider.overrideWith((ref) {
          return FakeTrazofitController(state);
        }),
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
        supportedLocales: const [
          Locale('es'),
          Locale('en'),
        ],
        home: const RoutineEditorPage(),
      ),
    );
  }

  testWidgets('Routine editor opens config modal before adding exercise and updates tile badge',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Initial state: No exercises added
    expect(find.text('Añadir primer ejercicio'), findsOneWidget);

    // 2. Tap to open exercise picker
    await tester.tap(find.text('Añadir primer ejercicio'));
    await tester.pumpAndSettle();

    // Exercise search modal is displayed
    expect(find.text('Buscar ejercicio'), findsOneWidget);

    // 3. Find first exercise tile in the search modal and tap it
    final firstTile = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'exercise_picker_tile_',
          ),
    ).first;
    await tester.tap(firstTile);
    await tester.pumpAndSettle();

    // 4. Config modal is displayed with sets, reps, rest selectors
    expect(find.text('Series'), findsOneWidget);
    expect(find.text('Repeticiones'), findsOneWidget);
    expect(find.text('Añadir a la rutina'), findsOneWidget);
    expect(find.text('3'), findsAtLeastNWidgets(1));
    expect(find.text('10'), findsAtLeastNWidgets(1));
    expect(find.text('90s'), findsAtLeastNWidgets(1));

    // 5. Confirm add to routine
    final addButton = find.text('Añadir a la rutina');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // 6. Visual feedback: badge 3×10 is shown with check icon
    expect(find.byIcon(Icons.check_rounded), findsAtLeastNWidgets(1));
    expect(find.text('3×10'), findsAtLeastNWidgets(1));

    // Bottom counter bar is shown
    expect(find.text('1 ejercicio añadido'), findsOneWidget);
    expect(find.text('Listo'), findsOneWidget);

    // 7. Tap on the added badge to edit
    await tester.tap(find.text('3×10'));
    await tester.pumpAndSettle();

    // Modal now shows 'Actualizar' and 'Quitar de la rutina'
    expect(find.text('Actualizar'), findsOneWidget);
    expect(find.text('Quitar de la rutina'), findsOneWidget);

    // Tap 'Listo' by closing modal and tapping 'Listo' in search modal
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();

    // Back on RoutineEditorPage: exercise is in the routine!
    expect(find.text('Ejercicios de la rutina'), findsOneWidget);
  });

  testWidgets(
      'Config sheet supports high-contrast rest label in light theme, rep ranges, warmup sets, 2m 30s and ±15s',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Añadir primer ejercicio'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'exercise_picker_tile_',
            ),
      ).first,
    );
    await tester.pumpAndSettle();

    // High contrast in light mode: '1 min 30s' uses #0A0A0A ink, NOT lime green.
    final restText = tester.widget<Text>(find.text('1 min 30s'));
    expect(restText.style?.color, equals(AppColors.ink));

    // Warmup counter: 0 -> 1 -> 2
    expect(find.text('Series de calentamiento'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).at(1));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_rounded).at(1));
    await tester.pump();

    // Switch to Range mode and choose 8-12
    await tester.tap(find.text('Rango'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8-12'));
    await tester.pump();

    // Rest chips: 60s, 90s, 2m, 2m 30s, 3m and -15s / +15s
    expect(find.text('2m'), findsOneWidget);
    expect(find.text('2m 30s'), findsOneWidget);
    expect(find.text('3m'), findsOneWidget);
    expect(find.text('-15s'), findsOneWidget);
    expect(find.text('+15s'), findsOneWidget);

    await tester.tap(find.text('2m 30s'));
    await tester.pump();
    expect(find.text('2 min 30s'), findsOneWidget);

    await tester.tap(find.text('+15s'));
    await tester.pump();
    expect(find.text('2 min 45s'), findsOneWidget);

    final addButton = find.text('Añadir a la rutina');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('3×8-12'), findsOneWidget);
  });

  testWidgets(
      'exercise picker shows a fixed multi-select counter', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir primer ejercicio'));
    await tester.pumpAndSettle();

    final addSelectors = find.byIcon(Icons.add_circle_outline_rounded);
    expect(addSelectors, findsAtLeastNWidgets(2));
    await tester.tap(addSelectors.at(0));
    await tester.pump();
    expect(find.text('Añadir 1 ejercicio'), findsOneWidget);

    await tester.tap(addSelectors.at(1));
    await tester.pump();
    expect(find.text('Añadir 2 ejercicios'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('batch_add_exercises_btn')),
      findsOneWidget,
    );
  });
}
