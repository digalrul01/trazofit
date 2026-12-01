import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/app_shell.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';

class FakeThemeTestController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeThemeTestController(super.initialState);

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) =>
      const FoodMacroTotals(calories: 0, proteinG: 0, carbsG: 0, fatG: 0);

  @override
  int waterForDay(DateTime date) => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AppTheme.light uses Neobrutalist tokens (#F7F4EB, #FFFFFF, #111111, #B4F72E)',
      (tester) async {
    expect(AppColors.lightBackground, equals(const Color(0xFFF7F4EB)));
    expect(AppColors.lightSurface, equals(const Color(0xFFFFFFFF)));
    expect(AppColors.ink, equals(const Color(0xFF111111)));
    expect(AppColors.primary, equals(const Color(0xFFB4F72E)));

    late ThemeData capturedTheme;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) {
            capturedTheme = Theme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(capturedTheme.brightness, equals(Brightness.light));
    expect(capturedTheme.scaffoldBackgroundColor, equals(const Color(0xFFF7F4EB)));
    expect(capturedTheme.cardColor, equals(const Color(0xFFFFFFFF)));
    expect(capturedTheme.colorScheme.primary, equals(const Color(0xFFB4F72E)));
    expect(capturedTheme.colorScheme.onPrimary, equals(const Color(0xFF111111)));
    expect(capturedTheme.colorScheme.onSurface, equals(const Color(0xFF111111)));
    expect(capturedTheme.colorScheme.onSurfaceVariant, equals(const Color(0xFF4B5563)));
  });

  test('themeModeProvider defaults to ThemeMode.light and switches to dark', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), equals(ThemeMode.light));
    await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
    expect(container.read(themeModeProvider), equals(ThemeMode.dark));
  });

  testWidgets('HomePage and AppShell render cleanly in Neobrutalist light theme',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith(
            (ref) => FakeThemeTestController(AppState.seeded()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.light,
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
          home: const AppShell(
            currentIndex: 0,
            child: HomePage(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('TRAZOFIT'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets('AppTheme.dark uses Pure-Black Neobrutalist tokens (#0D0D0D, #1A1A1A, #B4F72E)',
      (tester) async {
    expect(AppColors.darkBackground, equals(const Color(0xFF0D0D0D)));
    expect(AppColors.darkSurface, equals(const Color(0xFF1A1A1A)));
    expect(AppColors.darkBorder, equals(const Color(0xFF2E2E2E)));
    expect(AppColors.darkHardShadow, equals(const Color(0xFF424242)));
    expect(AppColors.darkTextPrimary, equals(const Color(0xFFFFFFFF)));
    expect(AppColors.darkTextSecondary, equals(const Color(0xFFA1A1AA)));

    late ThemeData capturedTheme;
    late BoxDecoration cardDecoration;
    late BoxDecoration buttonShadow;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) {
            capturedTheme = Theme.of(context);
            cardDecoration = AppDecorations.primaryCard(context);
            buttonShadow = AppDecorations.primaryButtonShadow(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(capturedTheme.brightness, equals(Brightness.dark));
    expect(capturedTheme.scaffoldBackgroundColor, equals(const Color(0xFF0D0D0D)));
    expect(capturedTheme.cardColor, equals(const Color(0xFF1A1A1A)));
    expect(capturedTheme.colorScheme.primary, equals(const Color(0xFFB4F72E)));
    expect(capturedTheme.colorScheme.onPrimary, equals(const Color(0xFF111111)));
    expect(capturedTheme.colorScheme.onSurface, equals(const Color(0xFFFFFFFF)));
    expect(capturedTheme.colorScheme.onSurfaceVariant, equals(const Color(0xFFA1A1AA)));
    expect((cardDecoration.border as Border?)?.top.color, equals(const Color(0xFF424242)));
    expect((cardDecoration.border as Border?)?.top.width, equals(1.8));
    expect(cardDecoration.boxShadow?.first.color, equals(const Color(0xFF424242)));
    expect(cardDecoration.boxShadow?.first.offset, equals(const Offset(3, 4)));
    expect(cardDecoration.boxShadow?.first.blurRadius, equals(0));
    expect(buttonShadow.boxShadow?.first.color, equals(const Color(0xFF424242)));
    expect(buttonShadow.boxShadow?.first.offset, equals(const Offset(3, 4)));
    expect(buttonShadow.boxShadow?.first.blurRadius, equals(0));
  });

  testWidgets('HomePage and AppShell render cleanly in Pure-Black Neobrutalist dark theme',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith(
            (ref) => FakeThemeTestController(AppState.seeded()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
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
          home: const AppShell(
            currentIndex: 0,
            child: HomePage(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('TRAZOFIT'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
  });
}
