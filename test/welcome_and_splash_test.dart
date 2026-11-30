import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/auth/presentation/pages/auth_page.dart';
import 'package:trazofit/features/auth/presentation/pages/splash_page.dart';
import 'package:trazofit/features/auth/presentation/pages/welcome_page.dart';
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

  Widget buildTestApp(Widget child, {AppState? state}) {
    return ProviderScope(
      overrides: [
        trazofitControllerProvider.overrideWith((ref) {
          return FakeTrazofitController(state ?? AppState.seeded());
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
        home: child,
      ),
    );
  }

  group('SplashPage', () {
    testWidgets('renders pure black background and TRAZOFIT wordmark', (tester) async {
      await tester.pumpWidget(buildTestApp(const SplashPage()));
      await tester.pump();

      expect(find.text('TRAZOFIT'), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(Colors.black));
    });
  });

  group('WelcomePage', () {
    testWidgets('renders TrazoFit brand and action buttons in Spanish', (tester) async {
      await tester.pumpWidget(buildTestApp(const WelcomePage()));
      await tester.pump();

      expect(find.text('TRAZOFIT', findRichText: true), findsOneWidget);
      expect(find.text('Entrena. Registra. Progresa.'), findsOneWidget);
      expect(find.text('Registrarse con correo'), findsOneWidget);
      expect(find.text('Continuar en modo local'), findsOneWidget);
      expect(find.text('¿Ya tienes cuenta? '), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });
  });

  group('AuthPage', () {
    testWidgets('renders in register mode with back button', (tester) async {
      await tester.pumpWidget(
        buildTestApp(const AuthPage(initialRegisterMode: true)),
      );
      await tester.pump();

      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Crear cuenta'), findsAtLeastNWidgets(1));
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña (mínimo 6 caracteres)'), findsOneWidget);
    });

    testWidgets('renders in login mode', (tester) async {
      await tester.pumpWidget(
        buildTestApp(const AuthPage(initialRegisterMode: false)),
      );
      await tester.pump();

      expect(find.text('Iniciar sesión'), findsAtLeastNWidgets(1));
      expect(find.text('¿No tienes cuenta? Regístrate gratis'), findsOneWidget);
    });
  });
}
