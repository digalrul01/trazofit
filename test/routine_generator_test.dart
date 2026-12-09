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
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/routines/domain/routine_generator.dart';
import 'package:trazofit/features/routines/presentation/pages/routine_generator_page.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<void> clear() async => stored = AppState.cleanSignedOut();

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async => stored = state;
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

Exercise _ex({
  required String id,
  required String name,
  required String nameEs,
  required MuscleGroup group,
  required String equipment,
  String target = '',
  String difficulty = 'Intermedio',
}) {
  return Exercise(
    id: id,
    name: name,
    nameTranslations: {'en': name, 'es': nameEs},
    muscleGroup: group,
    type: ExerciseType.strength,
    description: '',
    equipment: equipment,
    difficulty: difficulty,
    target: target,
    instructions: const [],
    commonMistakes: const [],
    mediaLabel: '',
  );
}

List<Exercise> _sampleCatalog() {
  return [
    _ex(
      id: 'ex_squat_barbell',
      name: 'Barbell Full Squat',
      nameEs: 'Sentadilla con barra',
      group: MuscleGroup.legs,
      equipment: 'Barra',
      target: 'quads',
    ),
    _ex(
      id: 'ex_squat_db',
      name: 'Dumbbell Goblet Squat',
      nameEs: 'Sentadilla copa con mancuerna',
      group: MuscleGroup.legs,
      equipment: 'Mancuernas',
      target: 'quads',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_rdl_barbell',
      name: 'Barbell Romanian Deadlift',
      nameEs: 'Peso muerto rumano con barra',
      group: MuscleGroup.legs,
      equipment: 'Barra',
      target: 'hamstrings',
    ),
    _ex(
      id: 'ex_rdl_db',
      name: 'Dumbbell Romanian Deadlift',
      nameEs: 'Peso muerto rumano con mancuernas',
      group: MuscleGroup.legs,
      equipment: 'Mancuernas',
      target: 'hamstrings',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_bench_barbell',
      name: 'Barbell Bench Press',
      nameEs: 'Press de banca con barra',
      group: MuscleGroup.chest,
      equipment: 'Barra',
      target: 'pectorals',
    ),
    _ex(
      id: 'ex_pushup_bw',
      name: 'Push-up',
      nameEs: 'Flexiones',
      group: MuscleGroup.chest,
      equipment: 'Peso corporal',
      target: 'pectorals',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_incline_db',
      name: 'Dumbbell Incline Press',
      nameEs: 'Press inclinado con mancuernas',
      group: MuscleGroup.chest,
      equipment: 'Mancuernas',
      target: 'pectorals',
    ),
    _ex(
      id: 'ex_row_barbell',
      name: 'Barbell Bent Over Row',
      nameEs: 'Remo con barra',
      group: MuscleGroup.back,
      equipment: 'Barra',
      target: 'upper back',
    ),
    _ex(
      id: 'ex_row_db',
      name: 'Dumbbell One Arm Row',
      nameEs: 'Remo a una mano con mancuerna',
      group: MuscleGroup.back,
      equipment: 'Mancuernas',
      target: 'upper back',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_pulldown_cable',
      name: 'Cable Lat Pulldown',
      nameEs: 'Jalón al pecho en polea',
      group: MuscleGroup.back,
      equipment: 'Polea',
      target: 'lats',
    ),
    _ex(
      id: 'ex_pullup_bw',
      name: 'Pull-up',
      nameEs: 'Dominadas',
      group: MuscleGroup.back,
      equipment: 'Peso corporal',
      target: 'lats',
    ),
    _ex(
      id: 'ex_ohp_db',
      name: 'Dumbbell Shoulder Press',
      nameEs: 'Press de hombro con mancuernas',
      group: MuscleGroup.shoulders,
      equipment: 'Mancuernas',
      target: 'delts',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_lat_raise_db',
      name: 'Dumbbell Lateral Raise',
      nameEs: 'Elevaciones laterales con mancuernas',
      group: MuscleGroup.shoulders,
      equipment: 'Mancuernas',
      target: 'delts',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_curl_db',
      name: 'Dumbbell Biceps Curl',
      nameEs: 'Curl de bíceps con mancuernas',
      group: MuscleGroup.biceps,
      equipment: 'Mancuernas',
      target: 'biceps',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_tri_cable',
      name: 'Cable Triceps Pushdown',
      nameEs: 'Extensión de tríceps en polea',
      group: MuscleGroup.triceps,
      equipment: 'Polea',
      target: 'triceps',
    ),
    _ex(
      id: 'ex_tri_bw',
      name: 'Bench Dip',
      nameEs: 'Fondos para tríceps',
      group: MuscleGroup.triceps,
      equipment: 'Peso corporal',
      target: 'triceps',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_calf_bw',
      name: 'Standing Calf Raise',
      nameEs: 'Elevación de talones',
      group: MuscleGroup.calves,
      equipment: 'Peso corporal',
      target: 'calves',
      difficulty: 'Principiante',
    ),
    _ex(
      id: 'ex_plank_bw',
      name: 'Front Plank',
      nameEs: 'Plancha frontal',
      group: MuscleGroup.core,
      equipment: 'Peso corporal',
      target: 'abs',
      difficulty: 'Principiante',
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RoutineGenerator domain logic', () {
    test(
      'generates a coherent 2-day 60-min Full Body split respecting duration budget and editable flags',
      () {
        final catalog = _sampleCatalog();
        var seq = 0;
        final plans = RoutineGenerator.generate(
          config: const RoutineGeneratorConfig(
            daysPerWeek: 2,
            sessionMinutes: 60,
            level: TrainingLevel.intermediate,
            experience: TrainingExperience.sixTo24Months,
            equipment: {
              RoutineEquipmentOption.bodyweight,
              RoutineEquipmentOption.dumbbells,
              RoutineEquipmentOption.barbell,
              RoutineEquipmentOption.machinesAndCables,
            },
            goal: FitnessGoal.recomposition,
          ),
          exercises: catalog,
          generateId: () => 'id_${++seq}',
          isEnglish: false,
        );

        expect(plans.length, equals(2));
        expect(plans[0].routine.name, equals('Full Body A'));
        expect(plans[1].routine.name, equals('Full Body B'));
        for (final plan in plans) {
          expect(plan.routine.isTemplate, isFalse);
          expect(plan.routine.exercises.length, inInclusiveRange(4, 6));
          expect(plan.estimatedMinutes, lessThanOrEqualTo(64));
          // Exercises within the same day are distinct
          final ids = plan.routine.exercises.map((e) => e.exerciseId).toSet();
          expect(ids.length, equals(plan.routine.exercises.length));
        }
        // Day A & Day B prioritize distinct compound/accessory picks
        final dayAIds = plans[0].routine.exercises
            .map((e) => e.exerciseId)
            .toSet();
        final dayBIds = plans[1].routine.exercises
            .map((e) => e.exerciseId)
            .toSet();
        expect(dayAIds.intersection(dayBIds).length, lessThan(dayAIds.length));
      },
    );

    test(
      'filters exercises strictly by available equipment and scales volume by time/level/experience',
      () {
        final catalog = _sampleCatalog();
        var seq1 = 0;
        final homeShortPlans = RoutineGenerator.generate(
          config: const RoutineGeneratorConfig(
            daysPerWeek: 2,
            sessionMinutes: 30,
            level: TrainingLevel.beginner,
            experience: TrainingExperience.lessThan6Months,
            equipment: {
              RoutineEquipmentOption.bodyweight,
              RoutineEquipmentOption.dumbbells,
            },
          ),
          exercises: catalog,
          generateId: () => 'home_${++seq1}',
          isEnglish: false,
        );

        final byId = {for (final e in catalog) e.id: e};
        for (final plan in homeShortPlans) {
          expect(plan.estimatedMinutes, lessThanOrEqualTo(34));
          for (final item in plan.routine.exercises) {
            final ex = byId[item.exerciseId]!;
            expect(
              ex.equipment,
              isIn(['Peso corporal', 'Mancuernas']),
              reason: 'Selected equipment excluded barbell and cable',
            );
          }
        }

        var seq2 = 0;
        final advancedLongPlans = RoutineGenerator.generate(
          config: const RoutineGeneratorConfig(
            daysPerWeek: 4,
            sessionMinutes: 90,
            level: TrainingLevel.advanced,
            experience: TrainingExperience.moreThan2Years,
            equipment: {
              RoutineEquipmentOption.bodyweight,
              RoutineEquipmentOption.dumbbells,
              RoutineEquipmentOption.barbell,
              RoutineEquipmentOption.machinesAndCables,
            },
            goal: FitnessGoal.bulk,
          ),
          exercises: catalog,
          generateId: () => 'adv_${++seq2}',
          isEnglish: false,
        );

        expect(advancedLongPlans.length, equals(4));
        expect(advancedLongPlans[0].routine.name, equals('Torso A'));
        expect(advancedLongPlans[1].routine.name, equals('Pierna A'));
        expect(
          advancedLongPlans.first.routine.totalSets,
          greaterThan(homeShortPlans.first.routine.totalSets),
        );
      },
    );
  });

  group('RoutinesPage -> RoutineGeneratorPage editable save flow', () {
    testWidgets(
      'generates a 2-day 60-min home routine, saves it cleanly, and allows editing inside RoutineEditorPage',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final catalog = _sampleCatalog();
        final repo = _InMemoryRepo(
          AppState.seeded(exercises: catalog).copyWith(routines: const []),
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
              home: const RoutinesPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('routines_open_generator_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(RoutineGeneratorPage), findsOneWidget);
        final genScaffold = tester.widget<Scaffold>(
          find.descendant(
            of: find.byType(RoutineGeneratorPage),
            matching: find.byType(Scaffold),
          ),
        );
        expect(
          genScaffold.backgroundColor,
          equals(AppTheme.light().scaffoldBackgroundColor),
        );

        // Configure 2 days/week, 60 min, Beginner, < 6 months, Home preset
        await tester.tap(find.byKey(const ValueKey('gen_days_2')));
        await tester.tap(find.byKey(const ValueKey('gen_minutes_60')));
        await tester.tap(find.byKey(const ValueKey('gen_level_beginner')));
        await tester.tap(find.byKey(const ValueKey('gen_exp_lessThan6Months')));
        await tester.tap(find.byKey(const ValueKey('gen_preset_home')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('gen_preview_card_0')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const ValueKey('gen_preview_card_0')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('gen_preview_card_1')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const ValueKey('gen_preview_card_1')), findsOneWidget);
        // Barbell & cable exercises excluded under Home preset
        expect(find.text('Press de banca con barra'), findsNothing);
        expect(find.text('Jalón al pecho en polea'), findsNothing);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('gen_save_routines_btn')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('gen_save_routines_btn')));
        await tester.pumpAndSettle();

        // Back on RoutinesPage with both generated routines saved & persisted
        expect(find.byType(RoutinesPage), findsOneWidget);
        expect(find.text('Full Body A'), findsOneWidget);
        expect(find.text('Full Body B'), findsOneWidget);
        expect(controller.state.routines.length, equals(2));
        final persisted = await repo.load();
        expect(persisted.routines.length, equals(2));
        expect(persisted.routines.every((r) => !r.isTemplate), isTrue);

        // Open RoutineDetail -> Edit to confirm generated routine is fully editable
        await tester.tap(find.text('Full Body A'));
        await tester.pumpAndSettle();
        expect(find.byType(RoutineDetailPage), findsOneWidget);
        await tester.tap(find.byTooltip('Editar'));
        await tester.pumpAndSettle();
        expect(find.byType(RoutineEditorPage), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).first,
          'Full Body A Personalizada',
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Guardar rutina'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar rutina'));
        await tester.pumpAndSettle();

        expect(find.text('Full Body A Personalizada'), findsOneWidget);
        expect(
          controller.state.routines.any(
            (r) => r.name == 'Full Body A Personalizada',
          ),
          isTrue,
        );
      },
    );
  });
}
