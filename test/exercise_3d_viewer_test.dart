import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/features/exercises/domain/exercise_3d_pose.dart';
import 'package:trazofit/features/exercises/presentation/pages/exercise_3d_viewer_page.dart';
import 'package:trazofit/features/exercises/presentation/pages/exercises_pages.dart';
import 'package:trazofit/features/exercises/presentation/widgets/pepe_3d_viewport.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const flatBench = Exercise(
    id: 'bench_press',
    name: 'Press de banca con barra',
    nameTranslations: {'en': 'Barbell Bench Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: 'Básico de pectoral en banco plano.',
    equipment: 'Barra y banco plano',
    instructions: ['Retrae escápulas'],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );

  const inclineBench = Exercise(
    id: 'incline_barbell_press',
    name: 'Press inclinado con barra',
    nameTranslations: {'en': 'Barbell Incline Bench Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: 'Enfasis pectoral superior.',
    equipment: 'Barra y banco inclinado',
    instructions: ['Sujeta la barra'],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );

  const barbellSquat = Exercise(
    id: 'squat',
    name: 'Sentadilla con barra',
    nameTranslations: {'en': 'Barbell Full Squat'},
    muscleGroup: MuscleGroup.legs,
    type: ExerciseType.strength,
    description: 'Movimiento base de pierna.',
    equipment: 'Barra',
    instructions: ['Baja controlado'],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_sentadilla.png',
  );

  const latPulldown = Exercise(
    id: 'lat_pulldown',
    name: 'Jalón al pecho',
    nameTranslations: {'en': 'Lat Pulldown'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.machine,
    description: '',
    equipment: 'Polea',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );

  const inclineDumbbell = Exercise(
    id: 'incline_dumbbell_press',
    name: 'Press inclinado con mancuernas',
    nameTranslations: {'en': 'Incline Dumbbell Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Mancuernas',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );

  group('Exercise 3D prototype domain model', () {
    test(
        'resolveExercise3dPrototype enables bench press, incline barbell press & barbell squat',
        () {
      expect(
        resolveExercise3dPrototype(flatBench),
        equals(Exercise3dType.flatBenchPress),
      );
      expect(
        resolveExercise3dPrototype(inclineBench),
        equals(Exercise3dType.inclineBenchPress),
      );
      expect(
        resolveExercise3dPrototype(barbellSquat),
        equals(Exercise3dType.barbellSquat),
      );
      expect(resolveExercise3dPrototype(latPulldown), isNull);
      expect(resolveExercise3dPrototype(inclineDumbbell), isNull);
    });

    test(
        'buildPepe3dSceneSnapshot animates bar position cleanly across phases and grip focus increases zoom',
        () {
      final benchTop = buildPepe3dSceneSnapshot(
        type: Exercise3dType.inclineBenchPress,
        phase: 0.0,
      );
      final benchBottom = buildPepe3dSceneSnapshot(
        type: Exercise3dType.inclineBenchPress,
        phase: 0.5,
      );
      expect(benchTop.repFactor, closeTo(0.0, 1e-6));
      expect(benchBottom.repFactor, closeTo(1.0, 1e-6));
      expect(benchBottom.gripMidpoint.y, lessThan(benchTop.gripMidpoint.y));

      final squatTop = buildPepe3dSceneSnapshot(
        type: Exercise3dType.barbellSquat,
        phase: 0.0,
      );
      final squatBottom = buildPepe3dSceneSnapshot(
        type: Exercise3dType.barbellSquat,
        phase: 0.5,
      );
      expect(squatBottom.gripMidpoint.y, lessThan(squatTop.gripMidpoint.y));

      final overview = Exercise3dCameraState.forPreset(
        Exercise3dType.inclineBenchPress,
        Exercise3dCameraPreset.overview,
      );
      final grip = Exercise3dCameraState.forPreset(
        Exercise3dType.inclineBenchPress,
        Exercise3dCameraPreset.gripFocus,
      );
      expect(grip.zoom, greaterThan(overview.zoom));
    });
  });

  group('ExerciseDetailPage & Exercise3dViewerPage integration', () {
    testWidgets(
        'ExerciseDetailPage opens 3D viewer for incline bench press, rotates 360°, focuses grip and toggles Play/Pause',
        (tester) async {
      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [inclineBench, barbellSquat, latPulldown]),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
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
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const ExerciseDetailPage(exerciseId: 'incline_barbell_press'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Entry CTA visible on supported exercise
      final openBtn = find.byKey(const ValueKey('open_3d_viewer_btn'));
      expect(openBtn, findsOneWidget);
      expect(find.text('Ver en 3D (Pepe 360º)'), findsOneWidget);

      // Tap navigates to Exercise3dViewerPage (animation is repeating, so pump frames cleanly)
      await tester.tap(openBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(Exercise3dViewerPage), findsOneWidget);
      expect(find.byType(Pepe3dViewport), findsOneWidget);
      expect(find.byKey(const ValueKey('pepe_3d_canvas')), findsOneWidget);

      // Pause / Play toggle
      expect(find.text('Pausar'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('viewer_3d_play_pause')));
      await tester.pump();
      expect(find.text('Reproducir'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('viewer_3d_play_pause')));
      await tester.pump();
      expect(find.text('Pausar'), findsOneWidget);

      // Pause again so drag/preset state assertions are completely calm
      await tester.tap(find.byKey(const ValueKey('viewer_3d_play_pause')));
      await tester.pump();

      // Switch to Grip focus preset
      await tester.tap(find.byKey(const ValueKey('preset_grip_focus')));
      await tester.pump();
      expect(
        tester.widget<Pepe3dViewport>(find.byType(Pepe3dViewport)).camera.preset,
        equals(Exercise3dCameraPreset.gripFocus),
      );
      expect(find.textContaining('1.9×'), findsOneWidget);

      // Drag viewport horizontally to rotate 360°
      final beforeDragAngle =
          tester.widget<Pepe3dViewport>(find.byType(Pepe3dViewport)).camera.yaw;
      await tester.drag(
        find.byKey(const ValueKey('pepe_3d_canvas')),
        const Offset(120, 0),
      );
      await tester.pump();
      final afterDragAngle =
          tester.widget<Pepe3dViewport>(find.byType(Pepe3dViewport)).camera.yaw;
      expect(afterDragAngle, isNot(equals(beforeDragAngle)));
    });

    testWidgets(
        'Unsupported exercise shows friendly unavailable state on detail page and fallback viewer in EN',
        (tester) async {
      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [inclineBench, latPulldown]).copyWith(
          deviceLanguage: ExerciseCatalogLanguage.english,
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            appTranslationsProvider.overrideWithValue(
              const AppTranslations(ExerciseCatalogLanguage.english),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const ExerciseDetailPage(exerciseId: 'lat_pulldown'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('open_3d_viewer_btn')), findsNothing);
      expect(find.byKey(const ValueKey('unavailable_3d_banner')), findsOneWidget);
      expect(
        find.textContaining('3D model not available yet'),
        findsOneWidget,
      );

      // Direct fallback viewer also renders politely
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            appTranslationsProvider.overrideWithValue(
              const AppTranslations(ExerciseCatalogLanguage.english),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const Exercise3dViewerPage(exercise: latPulldown),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3D model not available yet'), findsOneWidget);
      expect(find.text('Back to exercise'), findsOneWidget);
    });

    testWidgets(
        'Press de banca con barra shows active 3D button without ellipsis on narrow screen and opens flat bench 3D viewer',
        (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2.0; // 320 logical px wide
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [flatBench, latPulldown]),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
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
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const ExerciseDetailPage(exerciseId: 'bench_press'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openBtn = find.byKey(const ValueKey('open_3d_viewer_btn'));
      expect(openBtn, findsOneWidget);
      expect(find.byKey(const ValueKey('unavailable_3d_banner')), findsNothing);
      final labelWidget = tester.widget<Text>(
        find.text('Ver en 3D (Pepe 360º)'),
      );
      expect(labelWidget.maxLines, equals(1));
      expect(labelWidget.softWrap, isFalse);
      expect(labelWidget.overflow, isNot(equals(TextOverflow.ellipsis)));

      await tester.tap(openBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(Exercise3dViewerPage), findsOneWidget);
      expect(find.byType(Pepe3dViewport), findsOneWidget);
      expect(find.textContaining('Banco plano (0º)'), findsOneWidget);
    });
  });
}
