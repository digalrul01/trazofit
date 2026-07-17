import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trazofit/app/app.dart';

void main() {
  testWidgets('shows the splash screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TrazofitApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Trazofit'), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
  });
}
