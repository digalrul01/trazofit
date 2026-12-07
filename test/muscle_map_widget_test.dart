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
    test(
      'translates all dataset English & Spanish muscle names to SVG IDs',
      () {
        expect(mapMuscleNamesToSvgIds(['pectorals', 'Pecho']), {
          'front-pectoralis-major-r',
          'front-pectoralis-major-l',
        });
        expect(mapMuscleNamesToSvgIds(['lats', 'Dorsal ancho']), {
          'back-latissimus-dorsi-l',
          'back-latissimus-dorsi-r',
          'front-latissimus-edge-r',
          'front-latissimus-edge-l',
        });
        expect(mapMuscleNamesToSvgIds(['quads', 'Cuádriceps']), {
          'front-rectus-femoris-r',
          'front-rectus-femoris-l',
          'front-vastus-lateralis-r',
          'front-vastus-lateralis-l',
          'front-vastus-medialis-r',
          'front-vastus-medialis-l',
          'front-vastus-intermedius-projection-r',
          'front-vastus-intermedius-projection-l',
          'front-sartorius-r',
          'front-sartorius-l',
        });
        expect(mapMuscleNamesToSvgIds(['hamstrings', 'Isquiotibiales']), {
          'back-biceps-femoris-l',
          'back-biceps-femoris-r',
          'back-semitendinosus-l',
          'back-semitendinosus-r',
          'back-semimembranosus-l',
          'back-semimembranosus-r',
        });
        expect(mapMuscleNamesToSvgIds(['glutes', 'Glúteos']), {
          'back-gluteus-maximus-l',
          'back-gluteus-maximus-r',
          'back-gluteus-medius-l',
          'back-gluteus-medius-r',
          'back-gluteus-minimus-projection-l',
          'back-gluteus-minimus-projection-r',
        });
        expect(mapMuscleNamesToSvgIds(['calves', 'Gemelos']), {
          'back-gastrocnemius-lateral-l',
          'back-gastrocnemius-lateral-r',
          'back-gastrocnemius-medial-l',
          'back-gastrocnemius-medial-r',
          'front-calf-medial-edge-r',
          'front-calf-medial-edge-l',
          'back-soleus-lateral-l',
          'back-soleus-lateral-r',
          'back-soleus-medial-l',
          'back-soleus-medial-r',
          'front-soleus-edge-r',
          'front-soleus-edge-l',
        });
        expect(mapMuscleNamesToSvgIds(['Sóleo']), {
          'back-soleus-lateral-l',
          'back-soleus-lateral-r',
          'back-soleus-medial-l',
          'back-soleus-medial-r',
          'front-soleus-edge-r',
          'front-soleus-edge-l',
        });
        expect(mapMuscleNamesToSvgIds(['abs', 'Abdominales']), {
          'front-rectus-abdominis-upper-r',
          'front-rectus-abdominis-upper-l',
          'front-rectus-abdominis-middle-r',
          'front-rectus-abdominis-middle-l',
          'front-rectus-abdominis-lower-r',
          'front-rectus-abdominis-lower-l',
          'front-rectus-abdominis-inferior-r',
          'front-rectus-abdominis-inferior-l',
        });
        expect(mapMuscleNamesToSvgIds(['obliques', 'Oblicuos']), {
          'front-external-oblique-r',
          'front-external-oblique-l',
          'back-external-oblique-edge-l',
          'back-external-oblique-edge-r',
        });
        expect(mapMuscleNamesToSvgIds(['biceps', 'Bíceps']), {
          'front-biceps-brachii-r',
          'front-biceps-brachii-l',
        });
        expect(mapMuscleNamesToSvgIds(['triceps', 'Tríceps']), {
          'back-triceps-lateral-l',
          'back-triceps-lateral-r',
          'back-triceps-long-l',
          'back-triceps-long-r',
          'front-triceps-edge-r',
          'front-triceps-edge-l',
        });
        expect(mapMuscleNamesToSvgIds(['delts', 'Deltoides', 'Hombros']), {
          'front-deltoid-r',
          'front-deltoid-l',
          'back-deltoid-l',
          'back-deltoid-r',
        });
        expect(mapMuscleNamesToSvgIds(['forearms', 'Antebrazos']), {
          'front-brachioradialis-r',
          'front-brachioradialis-l',
          'front-forearm-flexors-r',
          'front-forearm-flexors-l',
          'back-forearm-extensors-l',
          'back-forearm-extensors-r',
          'back-brachioradialis-edge-l',
          'back-brachioradialis-edge-r',
        });
        expect(
          mapMuscleNamesToSvgIds([
            'traps',
            'Trapecios',
            'upper back',
            'Romboides',
          ]),
          {
            'front-trapezius-upper-r',
            'front-trapezius-upper-l',
            'back-trapezius-upper-l',
            'back-trapezius-upper-r',
            'back-trapezius-middle-l',
            'back-trapezius-middle-r',
            'back-trapezius-lower-l',
            'back-trapezius-lower-r',
            'back-rhomboid-projection-l',
            'back-rhomboid-projection-r',
          },
        );
        expect(
          mapMuscleNamesToSvgIds([
            'lower back',
            'Espalda baja (lumbar)',
            'spine',
          ]),
          {
            'back-lumbar-erectors-l',
            'back-lumbar-erectors-r',
            'back-quadratus-lumborum-projection-l',
            'back-quadratus-lumborum-projection-r',
            'back-multifidus-projection-l',
            'back-multifidus-projection-r',
          },
        );
        expect(mapMuscleNamesToSvgIds(['adductors', 'Aductores']), {
          'front-adductors-r',
          'front-adductors-l',
          'front-gracilis-r',
          'front-gracilis-l',
          'back-adductor-magnus-edge-l',
          'back-adductor-magnus-edge-r',
        });
        expect(mapMuscleNamesToSvgIds(['hip flexors', 'Flexores de cadera']), {
          'front-iliopsoas-projection-r',
          'front-iliopsoas-projection-l',
          'front-tensor-fasciae-latae-r',
          'front-tensor-fasciae-latae-l',
          'front-sartorius-r',
          'front-sartorius-l',
          'front-rectus-femoris-r',
          'front-rectus-femoris-l',
        });
      },
    );

    test('uses MuscleGroup fallback when muscle lists are empty', () {
      expect(
        mapMuscleNamesToSvgIds(const [], fallbackGroup: MuscleGroup.back),
        {
          'back-latissimus-dorsi-l',
          'back-latissimus-dorsi-r',
          'front-latissimus-edge-r',
          'front-latissimus-edge-l',
          'back-trapezius-middle-l',
          'back-trapezius-middle-r',
          'back-trapezius-lower-l',
          'back-trapezius-lower-r',
          'back-lumbar-erectors-l',
          'back-lumbar-erectors-r',
        },
      );
    });
  });

  group('SVG color template replacement', () {
    test(
      'replaces every placeholder cleanly in front and back SVGs for light & dark themes',
      () async {
        final frontRaw = await rootBundle.loadString(
          MuscleMapWidget.frontAssetPath,
        );
        final backRaw = await rootBundle.loadString(
          MuscleMapWidget.backAssetPath,
        );

        final lightFront = applyMuscleMapColors(
          svgTemplate: frontRaw,
          primaryIds: mapMuscleNamesToSvgIds(['Pecho']),
          secondaryIds: mapMuscleNamesToSvgIds(['Deltoides anterior']),
          isDark: false,
        );
        final darkBack = applyMuscleMapColors(
          svgTemplate: backRaw,
          primaryIds: mapMuscleNamesToSvgIds(['Dorsal ancho']),
          secondaryIds: mapMuscleNamesToSvgIds(['Tríceps']),
          isDark: true,
        );

        expect(lightFront, isNot(contains('#SILHOUETTE_')));
        expect(lightFront, isNot(contains('#MUSCLE_STROKE')));
        expect(lightFront, isNot(contains('#M_')));
        expect(lightFront, isNot(contains('#S_')));
        expect(lightFront, contains('fill="#FFFFFF"'));
        expect(lightFront, contains('stroke="#0A0A0A"'));
        expect(
          lightFront,
          matches(
            RegExp(
              r'<path[^>]*id="front-pectoralis-major-r"[^>]*fill="#B4F000"',
            ),
          ),
        );
        expect(
          lightFront,
          matches(RegExp(r'<path[^>]*id="front-deltoid-r"[^>]*fill="#CEF542"')),
        );
        expect(
          lightFront,
          matches(
            RegExp(
              r'<path[^>]*id="front-rectus-abdominis-upper-r"[^>]*fill="#E7E5E4"',
            ),
          ),
        );
        // Inactive deep projection stays invisible.
        expect(
          lightFront,
          matches(
            RegExp(
              r'<path[^>]*id="front-iliopsoas-projection-r"[^>]*fill="none"[^>]*stroke="none"',
            ),
          ),
        );

        expect(darkBack, isNot(contains('#SILHOUETTE_')));
        expect(darkBack, isNot(contains('#MUSCLE_STROKE')));
        expect(darkBack, isNot(contains('#M_')));
        expect(darkBack, isNot(contains('#S_')));
        expect(darkBack, contains('fill="#171717"'));
        expect(darkBack, contains('stroke="#A8A29E"'));
        expect(darkBack, contains('stroke="#78716C"'));
        expect(
          darkBack,
          matches(
            RegExp(
              r'<path[^>]*id="back-latissimus-dorsi-l"[^>]*fill="#B4F000"',
            ),
          ),
        );
        expect(
          darkBack,
          matches(
            RegExp(r'<path[^>]*id="back-triceps-lateral-l"[^>]*fill="#7FA808"'),
          ),
        );
        expect(
          darkBack,
          matches(
            RegExp(
              r'<path[^>]*id="back-gastrocnemius-lateral-l"[^>]*fill="#333333"',
            ),
          ),
        );
        // Inactive deep projection stays invisible in dark theme too.
        expect(
          darkBack,
          matches(
            RegExp(
              r'<path[^>]*id="back-rhomboid-projection-l"[^>]*fill="none"[^>]*stroke="none"',
            ),
          ),
        );

        // Active deep projection renders with primary fill & visible dark stroke.
        final activeDeepFront = applyMuscleMapColors(
          svgTemplate: frontRaw,
          primaryIds: mapMuscleNamesToSvgIds(['Flexores de cadera']),
          secondaryIds: const {},
          isDark: false,
        );
        expect(
          activeDeepFront,
          matches(
            RegExp(
              r'<path[^>]*id="front-iliopsoas-projection-r"[^>]*fill="#B4F000"[^>]*stroke="#0A0A0A"',
            ),
          ),
        );
      },
    );
  });

  testWidgets('MuscleMapWidget renders front & back SVG views with legend', (
    tester,
  ) async {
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
