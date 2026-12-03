import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/shared/widgets/app_components.dart';

void main() {
  testWidgets('TrazoMark paints as an accessible vector in light and dark themes',
      (tester) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const Scaffold(body: TrazoMark())),
      );

      expect(find.byType(TrazoMark), findsOneWidget);
      expect(find.bySemanticsLabel('TrazoFit'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    }
  });

  test('source credits are localized in Spanish and English', () {
    const es = AppTranslations(ExerciseCatalogLanguage.spanish);
    const en = AppTranslations(ExerciseCatalogLanguage.english);

    expect(es.dataSourcesTitle, 'Fuentes y atribuciones');
    expect(es.openFoodFactsAttribution, contains('Open Food Facts'));
    expect(es.gymVisualAttribution, contains('Gym visual'));
    expect(en.dataSourcesTitle, 'Data sources & credits');
    expect(en.openFoodFactsAttribution, contains('Open Food Facts'));
    expect(en.gymVisualAttribution, contains('Gym visual'));
  });
}
