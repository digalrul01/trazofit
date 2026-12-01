import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Muscle mapping ES/EN', () {
    test('translates all dataset English & Spanish muscle names to SVG IDs', () {
      expect(mapMuscleNamesToSvgIds(['pectorals', 'Pecho']), {'chest'});
      expect(mapMuscleNamesToSvgIds(['lats', 'Dorsal ancho']), {'lats'});
      expect(mapMuscleNamesToSvgIds(['quads', 'Cuádriceps']), {'quads'});
      expect(
        mapMuscleNamesToSvgIds(['hamstrings', 'Isquiotibiales']),
        {'hamstrings'},
      );
      expect(
        mapMuscleNamesToSvgIds(['glutes', 'Glúteos']),
        {'glute_max', 'glute_med'},
      );
      expect(mapMuscleNamesToSvgIds(['calves', 'Gemelos', 'Sóleo']), {'calves'});
      expect(mapMuscleNamesToSvgIds(['abs', 'Abdominales']), {'abs'});
      expect(mapMuscleNamesToSvgIds(['obliques', 'Oblicuos']), {'obliques'});
      expect(mapMuscleNamesToSvgIds(['biceps', 'Bíceps']), {'biceps'});
      expect(mapMuscleNamesToSvgIds(['triceps', 'Tríceps']), {'triceps'});
      expect(
        mapMuscleNamesToSvgIds(['delts', 'Deltoides', 'Hombros']),
        {'front_delt', 'side_delt', 'rear_delt'},
      );
      expect(
        mapMuscleNamesToSvgIds(['forearms', 'Antebrazos']),
        {'forearm_front', 'forearm_back'},
      );
      expect(
        mapMuscleNamesToSvgIds(['traps', 'Trapecios', 'upper back', 'Romboides']),
        {'upper_traps', 'mid_traps'},
      );
      expect(
        mapMuscleNamesToSvgIds(['lower back', 'Espalda baja (lumbar)', 'spine']),
        {'lower_back'},
      );
      expect(mapMuscleNamesToSvgIds(['adductors', 'Aductores']), {'adductors'});
      expect(
        mapMuscleNamesToSvgIds(['hip flexors', 'Flexores de cadera']),
        {'hip_flexors'},
      );
    });

    test('uses MuscleGroup fallback when muscle lists are empty', () {
      expect(
        mapMuscleNamesToSvgIds(const [], fallbackGroup: MuscleGroup.back),
        {'lats', 'mid_traps', 'lower_back'},
      );
    });
  });

  group('SVG color template replacement', () {
    test('replaces every placeholder cleanly in front and back SVGs for light & dark themes',
        () async {
      final frontRaw =
          await rootBundle.loadString(MuscleMapWidget.frontAssetPath);
      final backRaw =
          await rootBundle.loadString(MuscleMapWidget.backAssetPath);

      final lightFront = applyMuscleMapColors(
        svgTemplate: frontRaw,
        primaryIds: const {'chest'},
        secondaryIds: const {'front_delt'},
        isDark: false,
      );
      final darkBack = applyMuscleMapColors(
        svgTemplate: backRaw,
        primaryIds: const {'lats'},
        secondaryIds: const {'triceps'},
        isDark: true,
      );

      expect(lightFront, isNot(contains('#SILHOUETTE_')));
      expect(lightFront, isNot(contains('#MUSCLE_STROKE')));
      expect(lightFront, isNot(contains('#M_')));
      expect(lightFront, contains('fill="#F7F4EB"'));
      expect(lightFront, contains('stroke="#111111"'));
      expect(lightFront, contains('id="chest" fill="#B4F72E"'));
      expect(lightFront, contains('id="front_delt" fill="#D9F99D"'));
      expect(lightFront, contains('id="abs" fill="#E5E2D9"'));

      expect(darkBack, isNot(contains('#SILHOUETTE_')));
      expect(darkBack, isNot(contains('#MUSCLE_STROKE')));
      expect(darkBack, isNot(contains('#M_')));
      expect(darkBack, contains('fill="#141414"'));
      expect(darkBack, contains('stroke="#424242"'));
      expect(darkBack, contains('id="lats" fill="#B4F72E"'));
      expect(darkBack, contains('id="triceps" fill="#4D6B14"'));
      expect(darkBack, contains('id="calves" fill="#242424"'));
    });
  });

  testWidgets('MuscleMapWidget renders front & back SVG views with legend',
      (tester) async {
    await tester.runAsync(() => MuscleMapWidget.loadTemplates());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('es'),
        localizationsDelegates: const [
          AppTranslations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es'), Locale('en')],
        home: const Scaffold(
          body: MuscleMapWidget(
            primaryMuscles: ['Pectorales'],
            secondaryMuscles: ['Tríceps', 'Deltoides'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsNWidgets(2));
    expect(find.text('Frontal'), findsOneWidget);
    expect(find.text('Posterior'), findsOneWidget);
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Secundario'), findsOneWidget);
  });
}
