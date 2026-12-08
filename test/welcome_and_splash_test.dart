import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/features/auth/presentation/pages/auth_page.dart';
import 'package:trazofit/features/auth/presentation/pages/welcome_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/onboarding/presentation/pages/onboarding_page.dart';

class FakeTrazofitController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeTrazofitController(super.initialState);

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) => FoodMacroTotals.zero;

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) => const [];

  @override
  int waterForDay(DateTime date) => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget buildTestApp(FakeTrazofitController controller) {
    return ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabaseAnonKey: '',
            authRedirectUrl: 'trazofit://auth',
            environment: 'test',
          ),
        ),
        trazofitControllerProvider.overrideWith((ref) => controller),
      ],
      child: const TrazofitApp(),
    );
  }

  testWidgets('shows only the theme background while app state is loading', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'trazofit_theme_mode': 'dark'});
    final controller = FakeTrazofitController(AppState.loading());
    await tester.pumpWidget(buildTestApp(controller));
    await tester.pumpAndSettle();

    expect(find.byType(Scaffold), findsNothing);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byType(HomePage), findsNothing);
    final background = tester.widget<ColoredBox>(find.byType(ColoredBox));
    expect(background.color, AppTheme.dark().scaffoldBackgroundColor);
  });

  testWidgets('router redirects signed-out users to welcome after bootstrap', (
    tester,
  ) async {
    final controller = FakeTrazofitController(AppState.cleanSignedOut());
    await tester.pumpWidget(buildTestApp(controller));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(AuthPage), findsNothing);
  });

  testWidgets(
    'router directs signed-in users through onboarding and then home',
    (tester) async {
      final seeded = AppState.seeded();
      final controller = FakeTrazofitController(
        seeded.copyWith(
          profile: seeded.profile!.copyWith(onboardingCompleted: false),
        ),
      );
      await tester.pumpWidget(buildTestApp(controller));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);

      controller.state = seeded;
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('TRAZOFIT'), findsOneWidget);
    },
  );

  testWidgets('WelcomePage renders Spanish account and local-mode actions', (
    tester,
  ) async {
    final controller = FakeTrazofitController(AppState.cleanSignedOut());
    await tester.pumpWidget(buildTestApp(controller));
    await tester.pumpAndSettle();

    expect(find.text('Registrarse con correo'), findsOneWidget);
    expect(find.text('Continuar en modo local'), findsOneWidget);
    expect(find.text('¿Ya tienes cuenta? '), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.byKey(const ValueKey('welcome_units_selector')), findsNothing);
    expect(find.text('lbs'), findsNothing);
  });
}
