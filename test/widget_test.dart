import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/core/providers/app_providers.dart';

void main() {
  testWidgets('renders TrazofitApp', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig.fromEnvironment(),
          ),
        ],
        child: const TrazofitApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(TrazofitApp), findsOneWidget);
  });
}
