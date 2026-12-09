import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_models.dart';
import '../../features/home/presentation/controllers/app_controller.dart';

/// Proveedor Riverpod para acceder reactivamente a las traducciones
final appTranslationsProvider = Provider<AppTranslations>((ref) {
  final controllerState = ref.watch(trazofitControllerProvider);
  final lang =
      controllerState.profile?.exerciseLanguage ??
      controllerState.deviceLanguage;
  return AppTranslations(lang);
});

/// Extensión en BuildContext para acceso directo en cualquier widget: `context.tr`
extension AppTranslationsContext on BuildContext {
  AppTranslations get tr =>
      Localizations.of<AppTranslations>(this, AppTranslations) ??
      const AppTranslations(ExerciseCatalogLanguage.spanish);
}

/// Delegado para registrar con MaterialApp y Localizations
class _AppTranslationsDelegate extends LocalizationsDelegate<AppTranslations> {
  const _AppTranslationsDelegate();

  @override
  bool isSupported(Locale locale) => ['es', 'en'].contains(locale.languageCode);

  @override
  Future<AppTranslations> load(Locale locale) {
    final lang = locale.languageCode == 'en'
        ? ExerciseCatalogLanguage.english
        : ExerciseCatalogLanguage.spanish;
    return SynchronousFuture<AppTranslations>(AppTranslations(lang));
  }

  @override
  bool shouldReload(_AppTranslationsDelegate old) => false;
}

class NotificationStrings {
  const NotificationStrings({
    required this.languageCode,
    required this.activeWorkoutChannelName,
    required this.activeWorkoutChannelDescription,
    required this.restChannelName,
    required this.restChannelDescription,
    required this.restWindowsSubtitle,
    required this.remindersChannelName,
    required this.remindersChannelDescription,
    required this.reminderWindowsSubtitle,
    required this.restFinishedTitle,
    required this.restFinishedBody,
  });

  final String languageCode;
  final String activeWorkoutChannelName;
  final String activeWorkoutChannelDescription;
  final String restChannelName;
  final String restChannelDescription;
  final String restWindowsSubtitle;
  final String remindersChannelName;
  final String remindersChannelDescription;
  final String reminderWindowsSubtitle;
  final String restFinishedTitle;
  final String restFinishedBody;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is NotificationStrings &&
            other.languageCode == languageCode &&
            other.activeWorkoutChannelName == activeWorkoutChannelName &&
            other.activeWorkoutChannelDescription ==
                activeWorkoutChannelDescription &&
            other.restChannelName == restChannelName &&
            other.restChannelDescription == restChannelDescription &&
            other.restWindowsSubtitle == restWindowsSubtitle &&
            other.remindersChannelName == remindersChannelName &&
            other.remindersChannelDescription ==
                remindersChannelDescription &&
            other.reminderWindowsSubtitle == reminderWindowsSubtitle &&
            other.restFinishedTitle == restFinishedTitle &&
            other.restFinishedBody == restFinishedBody;
  }

  @override
  int get hashCode => Object.hash(
    languageCode,
    activeWorkoutChannelName,
    activeWorkoutChannelDescription,
    restChannelName,
    restChannelDescription,
    restWindowsSubtitle,
    remindersChannelName,
    remindersChannelDescription,
    reminderWindowsSubtitle,
    restFinishedTitle,
    restFinishedBody,
  );
}

/// Diccionario completo de traducciones español/inglés para TrazoFit
class AppTranslations {
  final ExerciseCatalogLanguage language;

  const AppTranslations(this.language);

  static const LocalizationsDelegate<AppTranslations> delegate =
      _AppTranslationsDelegate();

  static AppTranslations of(BuildContext context) {
    return Localizations.of<AppTranslations>(context, AppTranslations) ??
        const AppTranslations(ExerciseCatalogLanguage.spanish);
  }

  bool get isEnglish => language == ExerciseCatalogLanguage.english;

  // ==========================================
  // Navegación y Shell (Tabs inferiores)
  // ==========================================
  String get tabHome => isEnglish ? 'Home' : 'Inicio';
  String get tabRoutines => isEnglish ? 'Routines' : 'Rutinas';
  String get tabNutrition => isEnglish ? 'Nutrition' : 'Nutrición';
  String get tabHistory => isEnglish ? 'History' : 'Historial';
  String get tabProfile => isEnglish ? 'Profile' : 'Perfil';
  String get activeWorkoutMiniBar =>
      isEnglish ? 'Workout in progress' : 'Entreno en curso';
  String get openActiveWorkoutLabel =>
      isEnglish ? 'Open active workout' : 'Abrir entrenamiento activo';
  String get resumeWorkout =>
      isEnglish ? 'Resume workout' : 'Volver al entreno';

  // ==========================================
  // Inicio (Home Page)
  // ==========================================
  String get appTitle => 'Trazofit';
  String get tooltipExercises =>
      isEnglish ? 'Exercise library' : 'Biblioteca de ejercicios';
  String get tooltipProfile =>
      isEnglish ? 'Profile and Settings' : 'Perfil y Ajustes';
  String helloAthlete(String name) =>
      isEnglish ? 'Hello, $name' : 'Hola, $name';
  String get defaultGuidance => isEnglish
      ? 'Ready for your next workout.'
      : 'Todo listo para tu siguiente entreno.';
  String get workoutInProgress =>
      isEnglish ? 'Workout in progress' : 'Entreno en curso';
  String startRoutine(String name) =>
      isEnglish ? 'Start $name' : 'Iniciar $name';
  String get weeklyWorkouts =>
      isEnglish ? 'Weekly workouts' : 'Entrenos semana';
  String get volume => isEnglish ? 'Volume' : 'Volumen';
  String get proteinToday => isEnglish ? 'Protein today' : 'Proteína hoy';
  String get caloriesToday => isEnglish ? 'Calories' : 'Calorías';
  String get exerciseLibrary =>
      isEnglish ? 'Exercise library' : 'Biblioteca de ejercicios';
  String get exerciseLibrarySubtitle => isEnglish
      ? 'Step-by-step technique, common mistakes, and records'
      : 'Técnica paso a paso, errores comunes y récords';

  // ==========================================
  // Rutinas (Routines Page)
  // ==========================================
  String get routinesTitle => isEnglish ? 'Routines' : 'Rutinas';
  String get newRoutine => isEnglish ? 'New routine' : 'Nueva rutina';
  String get searchRoutineHint =>
      isEnglish ? 'Search routine' : 'Buscar rutina';
  String get noRoutinesTitle => isEnglish ? 'No routines' : 'Sin rutinas';
  String get noRoutinesMsg => isEnglish
      ? 'Create your first routine to train faster.'
      : 'Crea tu primera rutina para entrenar más rápido.';
  String get createRoutine => isEnglish ? 'Create routine' : 'Crear rutina';
  String get noResultsTitle => isEnglish ? 'No results' : 'Sin resultados';
  String get noResultsMsg => isEnglish
      ? 'Try searching with another routine name.'
      : 'Prueba con otro nombre de rutina.';
  String exercisesCount(int count) =>
      isEnglish ? '$count exercises' : '$count ejercicios';
  String get quickStart => isEnglish ? 'Start' : 'Iniciar';
  String get edit => isEnglish ? 'Edit' : 'Editar';
  String get duplicate => isEnglish ? 'Duplicate' : 'Duplicar';
  String get delete => isEnglish ? 'Delete' : 'Eliminar';
  String get customBadge => isEnglish ? 'Custom' : 'Personalizada';
  String get routineExercisesTitle =>
      isEnglish ? 'Routine exercises' : 'Ejercicios de la rutina';
  String routineExercisesSubtitle(int count) => isEnglish
      ? '$count ${count == 1 ? 'exercise' : 'exercises'} selected'
      : '$count ${count == 1 ? 'ejercicio seleccionado' : 'ejercicios seleccionados'}';
  String get addExercise => isEnglish ? 'Add exercise' : 'Añadir ejercicio';
  String get addFirstExercise =>
      isEnglish ? 'Add first exercise' : 'Añadir primer ejercicio';
  String get noExercisesAdded =>
      isEnglish ? 'No exercises added' : 'No hay ejercicios añadidos';
  String get noExercisesAddedSubtitle => isEnglish
      ? 'Tap the button below to search and add exercises.'
      : 'Pulsa el botón de abajo para buscar y añadir ejercicios.';
  String get configureExercise =>
      isEnglish ? 'Configure exercise' : 'Configurar ejercicio';
  String get addToRoutine =>
      isEnglish ? 'Add to routine' : 'Añadir a la rutina';
  String get updateInRoutine => isEnglish ? 'Update' : 'Actualizar';
  String get removeFromRoutine =>
      isEnglish ? 'Remove from routine' : 'Quitar de la rutina';
  String get reps => isEnglish ? 'Reps' : 'Repeticiones';
  String get restTime => isEnglish ? 'Rest' : 'Descanso';
  String exercisesAddedCount(int count) => isEnglish
      ? '$count ${count == 1 ? 'exercise added' : 'exercises added'}'
      : '$count ${count == 1 ? 'ejercicio añadido' : 'ejercicios añadidos'}';
  String addExercisesCount(int count) => isEnglish
      ? 'Add $count ${count == 1 ? 'exercise' : 'exercises'}'
      : 'Añadir $count ${count == 1 ? 'ejercicio' : 'ejercicios'}';
  String get allEquipmentLabel =>
      isEnglish ? 'All equipment' : 'Todo el equipo';
  String get allMusclesLabel =>
      isEnglish ? 'All muscles' : 'Todos los músculos';
  String get lastMarkLabel => isEnglish ? 'Last mark' : 'Última marca';
  String get finishWorkoutConfirmTitle =>
      isEnglish ? 'Finish workout?' : '¿Finalizar entrenamiento?';
  String get finishWorkoutConfirmMsg => isEnglish
      ? 'You will review your workout summary before saving.'
      : 'Revisarás el resumen de tu sesión antes de guardarlo.';
  String get continueTrainingAction => isEnglish ? 'Keep training' : 'Seguir';
  String get done => isEnglish ? 'Done' : 'Listo';
  String get exerciseUpdated =>
      isEnglish ? 'Exercise updated' : 'Ejercicio actualizado';
  String get exerciseRemoved => isEnglish
      ? 'Exercise removed from routine'
      : 'Ejercicio quitado de la rutina';
  String get exerciseAdded =>
      isEnglish ? 'added to routine' : 'añadido a la rutina';

  // ==========================================
  // Nutrición (Nutrition Page)
  // ==========================================
  String get nutritionTitle => isEnglish ? 'Nutrition' : 'Nutrición';
  String get weeklySummary => isEnglish ? 'Weekly summary' : 'Resumen semanal';
  String get myMeals => isEnglish ? 'My Meals' : 'Mis Comidas';
  String get searchFoods => isEnglish ? 'Search foods' : 'Buscar alimentos';
  String get today => isEnglish ? 'Today' : 'Hoy';
  String get yesterday => isEnglish ? 'Yesterday' : 'Ayer';
  String get tomorrow => isEnglish ? 'Tomorrow' : 'Mañana';
  String get eaten => isEnglish ? 'Eaten' : 'Consumidas';
  String get left => isEnglish ? 'left' : 'restantes';
  String get over => isEnglish ? 'over' : 'de más';
  String get kcalLeft => isEnglish ? 'kcal left' : 'kcal restantes';
  String get kcalOver => isEnglish ? 'kcal over' : 'kcal de más';
  String get calories => isEnglish ? 'Calories' : 'Calorías';
  String get protein => isEnglish ? 'Protein' : 'Proteína';
  String get carbs => isEnglish ? 'Carbs' : 'Carbos';
  String get carbohydrates => isEnglish ? 'Carbohydrates' : 'Carbohidratos';
  String get fat => isEnglish ? 'Fat' : 'Grasas';
  String get macronutrients => isEnglish ? 'Macronutrients' : 'Macronutrientes';
  String get energyAndBalance =>
      isEnglish ? 'Energy & Balance' : 'Energía y Balance';
  String get calorieBalance =>
      isEnglish ? 'Calorie balance' : 'Balance calórico';
  String get macrosAndHydration => isEnglish
      ? 'Macronutrients & Hydration'
      : 'Macronutrientes e Hidratación';
  String get deficitLabel => isEnglish ? 'Deficit' : 'Déficit';
  String get surplusLabel => isEnglish ? 'Surplus' : 'Superávit';
  String get quickScan => isEnglish ? 'Scan' : 'Escanear';
  String get quickSearch => isEnglish ? 'Search' : 'Buscar';
  String get quickMyMeals => isEnglish ? 'My Meals' : 'Mis Comidas';
  String get manageMyMealsAction =>
      isEnglish ? 'Manage saved meals' : 'Gestionar comidas guardadas';
  String get quickAdd => isEnglish ? 'Quick Add' : 'Rápido';
  String get mealsToday => isEnglish ? 'Today\'s meals' : 'Comidas de hoy';
  String foodEntriesCount(int count) => isEnglish
      ? '$count ${count == 1 ? 'food logged' : 'foods logged'}'
      : '$count ${count == 1 ? 'comida registrada' : 'comidas registradas'}';
  String get foodEntriesLabel => isEnglish ? 'meals today' : 'comidas hoy';
  String get logFoodAction => isEnglish ? 'Log food' : 'Registrar comida';
  String get logBodyWeightAction => isEnglish ? 'Log weight' : 'Registrar peso';
  String get saveAction => isEnglish ? 'Save' : 'Guardar';
  String get bodyWeightDialogTitle =>
      isEnglish ? 'Log body weight' : 'Registrar peso corporal';
  String get invalidBodyWeight => isEnglish
      ? 'Enter a valid body weight.'
      : 'Indica un peso corporal válido.';
  String routineExerciseCount(int count) => isEnglish
      ? '$count ${count == 1 ? 'exercise' : 'exercises'}'
      : '$count ${count == 1 ? 'ejercicio' : 'ejerc.'}';
  String get noFoodsLogged =>
      isEnglish ? 'No foods logged' : 'Sin alimentos registrados';
  String get breakfast => isEnglish ? 'Breakfast' : 'Desayuno';
  String get lunch => isEnglish ? 'Lunch' : 'Comida';
  String get snack => isEnglish ? 'Snack' : 'Merienda';
  String get dinner => isEnglish ? 'Dinner' : 'Cena';
  String get extraMeal => isEnglish ? 'Extras / Snacks' : 'Extras / Picoteo';
  String get extrasPicoteo =>
      isEnglish ? 'Extras / Snacks' : 'Extras / Picoteo';
  String get water => isEnglish ? 'Water' : 'Agua';
  String get hydration => isEnglish ? 'Hydration' : 'Hidratación';
  String get waterOfGoal => isEnglish ? 'of' : 'de';
  String get waterGoalReached =>
      isEnglish ? 'Goal reached!' : '¡Objetivo alcanzado!';
  String get add250ml => isEnglish ? '+0.25 L' : '+0,25 L';
  String get add500ml => isEnglish ? '+0.5 L' : '+0,5 L';
  String get sub250ml => isEnglish ? '-0.25 L' : '-0,25 L';
  String get oneGlass => isEnglish ? '1 glass' : '1 vaso';

  // ==========================================
  // Historial (History Page)
  // ==========================================
  String get historyTitle => isEnglish ? 'History' : 'Historial';
  String get tabWorkouts => isEnglish ? 'Workouts' : 'Entrenamientos';
  String get tabBodyWeight => isEnglish ? 'Body weight' : 'Peso corporal';
  String get noWorkoutsTitle =>
      isEnglish ? 'No workouts yet' : 'Aún no hay entrenamientos';
  String get noWorkoutsMsg => isEnglish
      ? 'When you finish your first session, volume, records, and progress will appear here.'
      : 'Cuando termines tu primera sesión, aquí verás volumen, récords y progresión.';
  String get totalWorkouts => isEnglish ? 'Total workouts' : 'Total entrenos';
  String get totalVolume => isEnglish ? 'Total volume' : 'Volumen total';
  String get recentWorkouts =>
      isEnglish ? 'Recent workouts' : 'Últimos entrenamientos';
  String get duration => isEnglish ? 'Duration' : 'Duración';
  String get sets => isEnglish ? 'Sets' : 'Series';
  String get personalRecords => isEnglish ? 'Records' : 'Récords';
  String get logWeight => isEnglish ? 'Manual' : 'Manual';
  String get weightEvolution =>
      isEnglish ? 'Body weight evolution' : 'Evolución de peso corporal';
  String get noWeightRecordsTitle =>
      isEnglish ? 'No weight records' : 'Sin registros de peso';
  String get noWeightRecordsMsg => isEnglish
      ? 'Log your weight to see your progress chart over time.'
      : 'Registra tu peso para ver la gráfica de evolución temporal.';
  String get latestWeight => isEnglish ? 'Latest weight' : 'Último peso';
  String get weeklyAverage => isEnglish ? '7-day average' : 'Media 7 días';
  String get totalChange => isEnglish ? 'Total change' : 'Cambio total';
  String get weightHistory => isEnglish ? 'Weight log' : 'Historial de peso';
  String recordsCount(int count) =>
      isEnglish ? '$count records' : '$count registros';
  String get scaleBle => isEnglish ? 'BLE Scale' : 'Báscula BLE';
  String get scaleWaiting =>
      isEnglish ? 'Waiting for scale...' : 'Esperando báscula...';
  String scaleMeasuring(String weight) =>
      isEnglish ? '$weight kg (measuring...)' : '$weight kg (midiendo...)';
  String get scaleStabilized =>
      isEnglish ? 'Weight stabilized' : 'Peso estabilizado';
  String scaleWeightSaved(String weight) =>
      isEnglish ? 'Weight recorded: $weight kg' : 'Peso registrado: $weight kg';
  String get scaleBluetoothOff => isEnglish
      ? 'Turn on Bluetooth to connect the scale'
      : 'Activa el Bluetooth para conectar la báscula';
  String get scalePermissionDenied => isEnglish
      ? 'Bluetooth permission required'
      : 'Permiso de Bluetooth necesario';
  String get scaleBleNotes => isEnglish ? 'OKOK BLE Scale' : 'Báscula OKOK BLE';

  // ==========================================
  // Perfil y Ajustes (Profile Page)
  // ==========================================
  String get profileTitle =>
      isEnglish ? 'Profile & Settings' : 'Perfil y Ajustes';
  String get editProfileTooltip => isEnglish ? 'Edit profile' : 'Editar perfil';
  String get dataSourcesTitle =>
      isEnglish ? 'Data sources & credits' : 'Fuentes y atribuciones';
  String get dataSourcesSubtitle => isEnglish
      ? 'Open data, anatomical silhouettes and exercise media credits.'
      : 'Datos abiertos, siluetas anatómicas y créditos de medios de ejercicio.';
  String get openFoodFactsAttribution => isEnglish
      ? 'Food product data: Open Food Facts, available under ODbL 1.0; individual database contents under DbCL. Product images have their own CC BY-SA terms. Source: world.openfoodfacts.org.'
      : 'Datos de productos: Open Food Facts, disponibles bajo ODbL 1.0; los contenidos individuales bajo DbCL. Las imágenes de producto tienen sus propias condiciones CC BY-SA. Fuente: world.openfoodfacts.org.';
  String get gymVisualAttribution => isEnglish
      ? 'Exercise media attribution: © Gym visual — gymvisual.com. Use only assets covered by the applicable license; confirm each bundled or remotely loaded asset before release.'
      : 'Atribución de medios de ejercicio: © Gym visual — gymvisual.com. Usa solo recursos cubiertos por la licencia aplicable y verifica cada recurso local o remoto antes de publicar.';
  String get muscleMapAttribution => isEnglish
      ? 'Anatomical muscle map silhouettes: Adapted from MuscleMap (Copyright © 2026 Melih Colpan), under the MIT License.'
      : 'Siluetas anatómicas del mapa muscular: Adaptado de MuscleMap (Copyright © 2026 Melih Colpan), bajo Licencia MIT.';
  String get openSourceLicensesAction =>
      isEnglish ? 'View third-party licenses' : 'Ver licencias de terceros';
  String get editDetailsAndGoals =>
      isEnglish ? 'Edit details and goals' : 'Editar datos y objetivos';
  String get dailyNutritionGoalsTitle =>
      isEnglish ? 'Daily nutrition targets' : 'Objetivos diarios de nutrición';
  String get dailyNutritionGoalsSubtitle => isEnglish
      ? 'Macros and calories tailored to your goal.'
      : 'Macros y calorías calculados para tu objetivo.';
  String get targetCalories =>
      isEnglish ? 'Target calories' : 'Calorías objetivo';
  String get targetProtein =>
      isEnglish ? 'Target protein' : 'Proteína objetivo';
  String get targetCarbs => isEnglish ? 'Carbohydrates' : 'Carbohidratos';
  String get targetFats => isEnglish ? 'Fats' : 'Grasas';
  String get recommendedWater =>
      isEnglish ? 'Recommended water' : 'Agua recomendada';
  String get physicalStatsTitle =>
      isEnglish ? 'Physical & workout stats' : 'Datos físicos y entrenamiento';
  String get physicalStatsSubtitle => isEnglish
      ? 'Baseline information on your current fitness.'
      : 'Información base de tu estado físico actual.';
  String get physicalGoal => isEnglish ? 'Fitness goal' : 'Objetivo físico';
  String get currentWeight => isEnglish ? 'Current weight' : 'Peso actual';
  String get height => isEnglish ? 'Height' : 'Altura';
  String get level => isEnglish ? 'Level' : 'Nivel';
  String get dailyActivity => isEnglish ? 'Daily activity' : 'Actividad diaria';
  String get trainingDaysLabel =>
      isEnglish ? 'Training days / week' : 'Días de entreno / semana';
  String trainingDaysValue(int days) => isEnglish ? '$days days' : '$days días';
  String get typicalTime => isEnglish ? 'Typical time' : 'Hora habitual';

  // ==========================================
  // Notificaciones (Notifications)
  // ==========================================
  String get notificationsSectionTitle =>
      isEnglish ? 'Notifications' : 'Notificaciones';
  String get notificationsSectionSubtitle => isEnglish
      ? 'Manage timers and daily fitness reminders.'
      : 'Gestiona los avisos del temporizador y recordatorios.';
  String get restTimerNotificationTitle =>
      isEnglish ? 'Rest timer alert' : 'Aviso de fin de descanso';
  String get restTimerNotificationSubtitle => isEnglish
      ? 'Notifies you when your rest between sets ends.'
      : 'Te avisa al terminar el descanso entre series.';
  String get dailyTrainingNotificationTitle => isEnglish
      ? 'Daily workout reminder'
      : 'Recordatorio diario de entrenamiento';
  String get dailyTrainingNotificationSubtitle => isEnglish
      ? 'Reminder at your scheduled training time'
      : 'Aviso a tu hora habitual de entreno';
  String get weeklyWeightNotificationTitle =>
      isEnglish ? 'Weekly weigh-in reminder' : 'Recordatorio semanal de peso';
  String get weeklyWeightNotificationSubtitle => isEnglish
      ? 'Weekly reminder to log your weight and track progress'
      : 'Aviso semanal para registrar tu peso y ver tu evolución';
  String get restFinishedTitle =>
      isEnglish ? 'Rest finished' : 'Descanso terminado';
  String get restFinishedBody =>
      isEnglish ? 'Time for your next set.' : 'Vamos a por la siguiente serie.';
  String get dailyTrainingReminderTitle =>
      isEnglish ? 'Workout time' : 'Hora de entrenar';
  String get dailyTrainingReminderBody => isEnglish
      ? 'Your workout session is ready. Let\'s go!'
      : 'Tu sesión de entrenamiento está lista.';
  String get weeklyWeightReminderTitle =>
      isEnglish ? 'Weight check-in' : 'Registro de peso';
  String get weeklyWeightReminderBody => isEnglish
      ? 'Remember to log your weight to track your progress.'
      : 'Recuerda registrar tu peso para seguir tu evolución.';
  String habitReminderDefaultBody(String title) => isEnglish
      ? 'Time to stay on track with ${title.toLowerCase()}.'
      : 'Momento de cumplir con ${title.toLowerCase()}.';
  String get activeWorkoutChannelName =>
      isEnglish ? 'Active workout' : 'Entrenamiento activo';
  String get activeWorkoutChannelDescription => isEnglish
      ? 'Status of your ongoing workout'
      : 'Estado del entrenamiento en curso';
  String get restChannelName => isEnglish ? 'Rest alerts' : 'Descansos';
  String get restChannelDescription => isEnglish
      ? 'Rest timer completion notifications'
      : 'Avisos del temporizador de descanso';
  String get restWindowsSubtitle => isEnglish ? 'Rest' : 'Descanso';
  String get remindersChannelName =>
      isEnglish ? 'Fitness reminders' : 'Recordatorios fitness';
  String get remindersChannelDescription => isEnglish
      ? 'Habit and workout reminders'
      : 'Recordatorios de hábitos y entrenamientos';
  String get reminderWindowsSubtitle =>
      isEnglish ? 'Reminder' : 'Recordatorio';
  String get notificationPermissionDeniedWorkoutNotice => isEnglish
      ? 'Notifications are disabled. Enable them in Settings to see rest and active workout alerts.'
      : 'Las notificaciones están desactivadas. Actívalas en Ajustes para ver los avisos de descanso y entreno.';
  String get openSettingsAction => isEnglish ? 'Settings' : 'Ajustes';

  NotificationStrings get notificationStrings => NotificationStrings(
    languageCode: isEnglish ? 'en' : 'es',
    activeWorkoutChannelName: activeWorkoutChannelName,
    activeWorkoutChannelDescription: activeWorkoutChannelDescription,
    restChannelName: restChannelName,
    restChannelDescription: restChannelDescription,
    restWindowsSubtitle: restWindowsSubtitle,
    remindersChannelName: remindersChannelName,
    remindersChannelDescription: remindersChannelDescription,
    reminderWindowsSubtitle: reminderWindowsSubtitle,
    restFinishedTitle: restFinishedTitle,
    restFinishedBody: restFinishedBody,
  );

  String get languageSectionTitle =>
      isEnglish ? 'Language and Preferences' : 'Idioma y Preferencias';
  String get languageSectionSubtitle => isEnglish
      ? 'Select the language for the app interface and exercise library.'
      : 'Selecciona el idioma de la aplicación y la biblioteca de ejercicios.';
  String get systemLanguage =>
      isEnglish ? 'App language' : 'Idioma del sistema';
  String get systemLanguageSubtitle => isEnglish
      ? 'Updates the app interface and exercise names instantly.'
      : 'Español por defecto. Actualiza la interfaz al instante.';
  String get spanishLabel => 'Español 🇪🇸';
  String get englishLabel => 'English 🇬🇧';

  String get backupSectionTitle =>
      isEnglish ? 'Local backup' : 'Copia de seguridad local';
  String get backupSectionSubtitle => isEnglish
      ? 'Export your routines and logs to a JSON file or restore them anytime.'
      : 'Exporta tus rutinas y registros a un archivo JSON o restáuralos cuando quieras.';
  String get exportBackup =>
      isEnglish ? 'Export backup' : 'Exportar copia de seguridad';
  String get importBackup =>
      isEnglish ? 'Restore from file' : 'Restaurar desde archivo';

  String get cloudSyncTitle =>
      isEnglish ? 'Cloud synchronization' : 'Sincronización en la nube';
  String get cloudSyncActive => isEnglish
      ? 'Active cloud synchronization'
      : 'Sincronización activa con la nube';
  String get localModeTitle =>
      isEnglish ? 'Local mode (no sync)' : 'Modo local (sin sincronización)';
  String get localModeSubtitle => isEnglish
      ? 'Your data is only stored on this device. Connect an account to back up your data to the cloud.'
      : 'Tus datos solo se guardan en este dispositivo. Conecta una cuenta para respaldar tus datos en la nube.';
  String get syncNow => isEnglish ? 'Sync' : 'Sincronizar';
  String get logOut => isEnglish ? 'Log out' : 'Cerrar sesión';
  String get connectAccount => isEnglish
      ? 'Log in / Connect account'
      : 'Iniciar sesión / Conectar cuenta';
  String get logOutConfirmTitle => isEnglish ? 'Log out?' : '¿Cerrar sesión?';
  String get logOutConfirmMsg => isEnglish
      ? 'You will be logged out of this device and return to the login screen. Your cloud data remains backed up.'
      : 'Se cerrará tu sesión en este dispositivo y volverás a la pantalla de acceso. Tus datos en la nube seguirán respaldados.';
  String get deleteAccount => isEnglish ? 'Delete account' : 'Eliminar cuenta';
  String get deleteAccountConfirmTitle => isEnglish
      ? 'Delete account permanently?'
      : '¿Eliminar cuenta permanentemente?';
  String get deleteAccountConfirmMsg => isEnglish
      ? 'Your TrazoFit account, routines, workouts, nutrition logs and cloud backup will be permanently deleted. This action cannot be undone.'
      : 'Se eliminarán permanentemente tu cuenta de TrazoFit, tus rutinas, entrenos, registros de nutrición y copia en la nube. Esta acción no se puede deshacer.';
  String get deleteLocalAccountConfirmTitle => isEnglish
      ? 'Delete local account data?'
      : '¿Eliminar datos locales de la cuenta?';
  String get deleteLocalAccountConfirmMsg => isEnglish
      ? 'All routines, workouts, nutrition logs, body weights and preferences stored on this device will be permanently removed.'
      : 'Se eliminarán de forma permanente tus rutinas, entrenos, registros de nutrición, pesos y preferencias guardados en este dispositivo.';
  String get deleteAccountActionConfirm =>
      isEnglish ? 'Delete permanently' : 'Eliminar definitivamente';
  String get deletingAccount =>
      isEnglish ? 'Deleting account...' : 'Eliminando cuenta...';
  String get deleteAccountSuccess =>
      isEnglish ? 'Account deleted.' : 'Cuenta eliminada.';
  String get deleteAccountRpcMissingError => isEnglish
      ? 'Complete deletion in Supabase Auth requires deploying the server RPC tf_delete_own_account. Your active session and data were kept intact.'
      : 'La eliminación completa en Supabase Auth requiere tener configurada la función RPC tf_delete_own_account en el servidor. Tu sesión y tus datos se han mantenido intactos.';
  String get deleteAccountFailedError => isEnglish
      ? 'Could not complete account deletion. Your session and data remain intact.'
      : 'No se pudo completar la eliminación de la cuenta. Tu sesión y tus datos siguen intactos.';
  String deleteAccountFailedWithDetail(String detail) => isEnglish
      ? '$deleteAccountFailedError\n\nDetail: $detail'
      : '$deleteAccountFailedError\n\nDetalle: $detail';
  String get cancel => isEnglish ? 'Cancel' : 'Cancelar';

  // ==========================================
  // Helpers para Enums
  // ==========================================
  String mealTypeName(MealType meal) {
    return switch (meal) {
      MealType.breakfast => breakfast,
      MealType.lunch => lunch,
      MealType.snacks => snack,
      MealType.dinner => dinner,
      MealType.extra => extraMeal,
    };
  }

  String fitnessGoalName(FitnessGoal goal) {
    if (!isEnglish) return goal.label;
    return switch (goal) {
      FitnessGoal.bulk => 'Bulking',
      FitnessGoal.fatLoss => 'Fat loss',
      FitnessGoal.maintenance => 'Maintenance',
      FitnessGoal.recomposition => 'Recomposition',
      FitnessGoal.bikini => 'Summer Shape',
    };
  }

  String fitnessGoalGuidance(FitnessGoal goal) {
    if (!isEnglish) return goal.guidance;
    return switch (goal) {
      FitnessGoal.bulk =>
        'Increase weights steadily and prioritize eating enough.',
      FitnessGoal.fatLoss => 'Maintain your deficit and protect your strength.',
      FitnessGoal.maintenance => 'Consistency, proper form, and steady energy.',
      FitnessGoal.recomposition =>
        'High protein, progressive overload, and patience.',
      FitnessGoal.bikini => 'Moderate deficit, daily steps, and consistency.',
    };
  }

  String trainingLevelName(TrainingLevel level) {
    if (!isEnglish) return level.label;
    return switch (level) {
      TrainingLevel.beginner => 'Beginner',
      TrainingLevel.intermediate => 'Intermediate',
      TrainingLevel.advanced => 'Advanced',
    };
  }

  String activityLevelName(ActivityLevel level) {
    if (!isEnglish) return level.label;
    return switch (level) {
      ActivityLevel.sedentary => 'Sedentary',
      ActivityLevel.light => 'Light activity',
      ActivityLevel.moderate => 'Moderate activity',
      ActivityLevel.high => 'High activity',
      ActivityLevel.athlete => 'Very active',
    };
  }

  String sexName(Sex sex) {
    if (!isEnglish) return sex.label;
    return switch (sex) {
      Sex.male => 'Male',
      Sex.female => 'Female',
      Sex.other => 'Other',
    };
  }

  // ==========================================
  // Valoración de alimentos (Food Quality Score)
  // ==========================================
  String get foodQualitySectionTitle =>
      isEnglish ? 'Food quality score' : 'Valoración de alimentos';
  String get foodQualitySectionSubtitle => isEnglish
      ? 'How TrazoFit evaluates the nutritional quality of foods you scan or search.'
      : 'Cómo TrazoFit valora la calidad nutricional de los alimentos que escaneas o buscas.';
  String get foodQualityModeNormal => 'Normal';
  String get foodQualityModeFitness => 'Fitness';
  String get foodQualityModeNormalDesc => isEnglish
      ? 'Rates overall nutritional quality: rewards real foods, lean protein, fibre and low sugar; penalises high sugar, salt, saturated fat and ultra-processed junk, without punishing partial data or few benign additives.'
      : 'Valora la calidad nutricional global: premia comida real, proteína magra, fibra y bajo azúcar; penaliza azúcares altos, sal, grasas saturadas y ultraprocesados pobres, sin hundir la nota por datos parciales o aditivos menores.';
  String get foodQualityModeFitnessDesc => isEnglish
      ? 'Adds a clear performance boost for high-protein, protein-dense and clean foods, softens calorie-density penalties on whole foods (NOVA 1–2) and penalises sugary low-protein snacks.'
      : 'Suma un plus claro a alimentos ricos en proteína, alta densidad proteica y perfil limpio, suaviza la penalización calórica en comida real (NOVA 1–2) y penaliza snacks azucarados pobres en proteína.';
  String get foodQualityInfoExample => isEnglish
      ? 'Example: 95% turkey breast scores ~7/10 in Normal and ~9.5/10 in Fitness; 100% peanut butter jumps from ~6.5/10 in Normal to ~9.5/10 in Fitness.'
      : 'Ejemplo: una pechuga de pavo 95% puntúa ~7/10 en Normal y ~9,5/10 en Fitness; la crema de cacahuete 100% pasa de ~6,5/10 en Normal a ~9,5/10 en Fitness.';
  String get foodQualityNoData => isEnglish
      ? 'Not enough data to rate'
      : 'Sin datos suficientes para valorar';
  String get foodQualityGood => isEnglish ? 'Good' : 'Buena calidad';
  String get foodQualityModerate => isEnglish ? 'Moderate' : 'Calidad media';
  String get foodQualityPoor => isEnglish ? 'Poor' : 'Baja calidad';
  String get nutritionalQuality =>
      isEnglish ? 'Nutritional quality' : 'Calidad nutricional';
  String get foodQualityNoDataDesc => isEnglish
      ? 'Nutritional macros, NOVA group and Nutri-Score are missing in Open Food Facts.'
      : 'Faltan macros, grupo NOVA y Nutri-Score en Open Food Facts.';
  String get foodQualityReasonsTitle =>
      isEnglish ? 'Why this score' : 'Por qué esta nota';
  String get foodQualityRealFoodTag =>
      isEnglish ? 'Real food · NOVA 1' : 'Comida real · NOVA 1';
  String get foodQualityUltraProcessedTag =>
      isEnglish ? 'Ultra-processed · NOVA 4' : 'Ultraprocesado · NOVA 4';
  String get foodQualityHighProteinTag =>
      isEnglish ? 'High protein' : 'Alto en proteína';
  String foodQualityAdditivesTag(int count) =>
      isEnglish ? '$count additives' : '$count aditivos';
  String get foodQualityHighSugarTag =>
      isEnglish ? 'High sugar' : 'Alto en azúcar';
  String get foodQualityLowSugarTag =>
      isEnglish ? 'Low sugar' : 'Bajo en azúcar';
  String get foodQualityHighFiberTag =>
      isEnglish ? 'High fibre' : 'Rico en fibra';
  String get foodQualityHighSaltTag =>
      isEnglish ? 'High salt' : 'Alto en sal';
  String get foodQualityPartialBadge =>
      isEnglish ? 'Partial data' : 'Datos parciales';
  String get foodQualityEstimatedBadge =>
      isEnglish ? 'Estimated Nutri-Score' : 'Nutri-Score estimado';
  String get foodComponentNutritionLabel =>
      isEnglish ? 'Nutrition (60%)' : 'Nutrición (60%)';
  String get foodComponentProcessingLabel =>
      isEnglish ? 'Processing (25%)' : 'Procesado (25%)';
  String get foodComponentAdditivesLabel =>
      isEnglish ? 'Additives (15%)' : 'Aditivos (15%)';
  String get foodReasonNutriScoreEstimatedInsufficient => isEnglish
      ? 'Nutri-Score: insufficient data for beverage, fat, or cheese'
      : 'Nutri-Score: datos insuficientes para bebida, grasa o queso';
  String foodReasonNutriScoreEstimatedGrade(String grade) => isEnglish
      ? 'Estimated Nutri-Score $grade (2023)'
      : 'Nutri-Score $grade estimado (2023)';
  String get foodReasonRealFood =>
      isEnglish ? 'Minimally processed (NOVA 1)' : 'Mínimamente procesado (NOVA 1)';
  String get foodReasonProcessedNova3 =>
      isEnglish ? 'Processed food (NOVA 3)' : 'Alimento procesado (NOVA 3)';
  String get foodReasonUltraProcessedClean => isEnglish
      ? 'Packaged processing (NOVA 4 · moderated)'
      : 'Envasado (NOVA 4 · impacto moderado)';
  String get foodReasonUltraProcessed =>
      isEnglish ? 'Ultra-processed (NOVA 4)' : 'Ultraprocesado (NOVA 4)';
  String foodReasonNutriScoreGood(String grade) => 'Nutri-Score $grade';
  String foodReasonNutriScoreLow(String grade) => 'Nutri-Score $grade';
  String foodReasonHighLeanProtein(int grams) => isEnglish
      ? 'High lean protein ($grams g/100 g)'
      : 'Alta proteína magra ($grams g/100 g)';
  String foodReasonHighProtein(int grams) => isEnglish
      ? 'Good protein ($grams g/100 g)'
      : 'Buena proteína ($grams g/100 g)';
  String get foodReasonFitnessProteinBoost => isEnglish
      ? 'Fitness boost: high protein density'
      : 'Extra Fitness: alta densidad proteica';
  String get foodReasonFitnessCleanFuel => isEnglish
      ? 'Fitness boost: clean macro profile'
      : 'Extra Fitness: perfil limpio';
  String get foodReasonLowSugar =>
      isEnglish ? 'Low sugar' : 'Bajo en azúcar';
  String get foodReasonHighFiber =>
      isEnglish ? 'Good fibre content' : 'Buen aporte de fibra';
  String get foodReasonHighSugar =>
      isEnglish ? 'High sugar' : 'Azúcar elevado';
  String get foodReasonModerateSugar =>
      isEnglish ? 'Moderate sugar' : 'Azúcar moderado';
  String get foodReasonHighSalt =>
      isEnglish ? 'High salt content' : 'Sal elevada';
  String get foodReasonModerateSalt =>
      isEnglish ? 'Moderate-high salt' : 'Sal moderada-alta';
  String get foodReasonHighSatFat =>
      isEnglish ? 'High saturated fat' : 'Grasas saturadas altas';
  String foodReasonAdditives(int count) => isEnglish
      ? 'Contains $count additives'
      : 'Contiene $count aditivos';
  String get removeFavoriteTooltip =>
      isEnglish ? 'Remove from favorites' : 'Quitar favorito';
  String get saveFavoriteTooltip =>
      isEnglish ? 'Save to favorites' : 'Guardar favorito';
  String get incompleteOpenFoodFactsHint => isEnglish
      ? 'Incomplete data in Open Food Facts. Adjust the values:'
      : 'Datos incompletos en Open Food Facts. Ajusta los valores:';
  String get foodReasonPartialNoNovaNoNs => isEnglish
      ? 'Partial data: NOVA and Nutri-Score missing'
      : 'Datos parciales: sin NOVA ni Nutri-Score';
  String get foodReasonPartialNoNova => isEnglish
      ? 'Partial data: NOVA group not reported'
      : 'Datos parciales: sin grupo NOVA';
  String get foodReasonPartialNoNs => isEnglish
      ? 'Partial data: Nutri-Score not reported'
      : 'Datos parciales: sin Nutri-Score';
  String get rate => isEnglish ? 'Rate' : 'Valorar';
  String get rateProduct => isEnglish ? 'Rate product' : 'Valorar producto';
  String get rateScannerHint => isEnglish
      ? 'Point at a barcode to inspect its 1–10 quality rating.'
      : 'Apunta a un código de barras para ver su valoración del 1 al 10.';
  String get scanAnother => isEnglish ? 'Scan another' : 'Escanear otro';
  String get addToDiary => isEnglish ? 'Add to diary' : 'Añadir al diario';
  String get scanFromGalleryTooltip => isEnglish
      ? 'Scan barcode from gallery'
      : 'Escanear código desde galería';
  String get scanningGalleryImageNotice => isEnglish
      ? 'Reading barcode from image...'
      : 'Leyendo código de barras en la imagen...';
  String get barcodeNotFoundInImageNotice => isEnglish
      ? 'No readable barcode found in the selected image.'
      : 'No se detectó un código de barras legible en la imagen seleccionada.';

  // --- Welcome & Auth ---
  String get welcomeTagline =>
      isEnglish ? 'Train. Track. Progress.' : 'Entrena. Registra. Progresa.';
  String get signUpWithEmail =>
      isEnglish ? 'Sign up with email' : 'Registrarse con correo';
  String get continueOffline =>
      isEnglish ? 'Continue in offline mode' : 'Continuar en modo local';
  String get alreadyHaveAccount =>
      isEnglish ? 'Already have an account? ' : '¿Ya tienes cuenta? ';
  String get dontHaveAccount =>
      isEnglish ? "Don't have an account? " : '¿No tienes cuenta? ';
  String get logInAction => isEnglish ? 'Log in' : 'Iniciar sesión';
  String get signUpAction => isEnglish ? 'Sign up free' : 'Regístrate gratis';
  String get emailLabel => isEnglish ? 'Email address' : 'Correo electrónico';
  String get passwordLabel => isEnglish
      ? 'Password (at least 6 chars)'
      : 'Contraseña (mínimo 6 caracteres)';
  String get signInSubtitle => isEnglish
      ? 'Sign in to sync your progress and keep your data safe in the cloud.'
      : 'Inicia sesión para sincronizar tus progresos y mantener tus datos seguros.';
  String get signUpSubtitle => isEnglish
      ? 'Create your account to back up workouts, routines, and nutrition.'
      : 'Crea tu cuenta para respaldar tus entrenos, rutinas y nutrición en la nube.';

  // --- Workout Summary (Hevy style) ---
  String get workoutCompletedBadge =>
      isEnglish ? 'Workout completed!' : '¡Entrenamiento completado!';
  String get workoutSummaryTitle =>
      isEnglish ? 'Workout summary' : 'Resumen del entrenamiento';
  String get totalVolumeLabel => isEnglish ? 'Total volume' : 'Volumen total';
  String get completedSetsLabel => isEnglish ? 'Sets' : 'Series';
  String get exercisesCountLabel => isEnglish ? 'Exercises' : 'Ejercicios';
  String get exercisesBreakdown =>
      isEnglish ? 'Exercise breakdown' : 'Desglose rápido';
  String get bestSetLabel => isEnglish ? 'Best set' : 'Mejor serie';
  String get saveAndFinish =>
      isEnglish ? 'Save & finish' : 'Guardar y finalizar';
  String get saveChanges => isEnglish ? 'Save changes' : 'Guardar cambios';
  String get backToHistory => isEnglish ? 'Back to history' : 'Ir al historial';
  String get setsUnit => isEnglish ? 'sets' : 'series';
  String get exUnit => isEnglish ? 'ex.' : 'ej.';
  String get workoutNotFoundTitle =>
      isEnglish ? 'Summary not found' : 'Resumen no encontrado';
  String get workoutNotFoundMsg => isEnglish
      ? 'This workout session does not exist.'
      : 'No existe este entrenamiento.';
  String get notesAndPhoto =>
      isEnglish ? 'Photo & workout notes' : 'Foto y notas del entreno';
  String get galleryLabel => isEnglish ? 'Gallery' : 'Galería';
  String get cameraLabel => isEnglish ? 'Camera' : 'Cámara';
  String get sessionNotesLabel =>
      isEnglish ? 'Session notes' : 'Notas de la sesión';
  String get sessionNotesHint => isEnglish
      ? 'Feelings, weights, changes or fatigue...'
      : 'Sensaciones, pesos, cambios o fatiga...';
  String get emptySessionTitle => isEnglish ? 'Empty session' : 'Sesión vacía';
  String get emptySessionMsg => isEnglish
      ? 'You have not completed any sets. Empty workouts cannot be saved to history.'
      : 'No has completado ninguna serie. No se pueden guardar entrenamientos vacíos en el historial.';
  String get keepTraining => isEnglish ? 'Keep training' : 'Seguir entrenando';
  String get discardSession =>
      isEnglish ? 'Discard session' : 'Descartar sesión';
  String get discardWorkoutBtn =>
      isEnglish ? 'Discard workout' : 'Descartar entrenamiento';
  String get discardWorkoutShortBtn =>
      isEnglish ? 'Discard Workout' : 'Descartar Entreno';
  String get discardWorkoutConfirmTitle =>
      isEnglish ? 'Discard this workout?' : '¿Descartar este entrenamiento?';
  String get discardWorkoutConfirmMsg => isEnglish
      ? 'Completed sets from this session will not be saved to your history.'
      : 'Las series de esta sesión no se guardarán en tu historial.';
  String get workoutTitleFieldLabel =>
      isEnglish ? 'Workout title' : 'Título del entreno';
  String get celebrationWellDone => isEnglish ? 'Well done!' : '¡Bien hecho!';
  String workoutNumberSubtitle(int count) => isEnglish
      ? 'This is workout #$count'
      : 'Este es tu entreno número $count';
  String get celebrationTabSummary => isEnglish ? 'Summary' : 'Resumen';
  String get celebrationTabBreakdown => isEnglish ? 'Breakdown' : 'Desglose';
  String get celebrationTabVolume => isEnglish ? 'Volume' : 'Volumen';
  String get celebrationTabStreak => isEnglish ? 'Streak' : 'Racha';
  String get celebrationTabRecord => isEnglish ? 'Record' : 'Récord';
  String get musclesWorkedLabel =>
      isEnglish ? 'Muscles worked' : 'Músculos trabajados';
  String youLiftedTotal(String formattedVolume) => isEnglish
      ? 'You lifted a total of $formattedVolume'
      : 'Has levantado un total de $formattedVolume';
  String equivalentToLabel(String equivalence) => isEnglish
      ? 'Equivalent to lifting $equivalence'
      : 'Equivale a levantar $equivalence';
  String get weeklyStreakTitle => isEnglish ? 'Weekly streak' : 'Racha semanal';
  String consecutiveWeeksLabel(int weeks) => isEnglish
      ? '${weeks == 1 ? 'consecutive week' : 'consecutive weeks'} training'
      : '${weeks == 1 ? 'semana consecutiva' : 'semanas consecutivas'} entrenando';
  String get shareImageBtn => isEnglish ? 'Share image' : 'Compartir imagen';
  String get copyTextBtn => isEnglish ? 'Copy text' : 'Copiar texto';
  String get doneBtn => isEnglish ? 'Done' : 'Listo';
  String get workoutSummaryCopied => isEnglish
      ? 'Workout summary copied to clipboard.'
      : 'Resumen copiado al portapapeles.';
  String get workoutSavedNotice => isEnglish
      ? 'Workout saved to history.'
      : 'Entrenamiento guardado en el historial.';
  String get recordsLabel => isEnglish ? 'Records' : 'Récords';
  String get firstTimeLabel => isEnglish ? 'First time' : 'Primera vez';
  String get noRecordsLabel =>
      isEnglish ? 'No records for this workout yet.' : 'Aún no hay récords.';
  String recordMetricLabel(String type) => switch (type) {
    'weight' => isEnglish ? 'Weight' : 'Peso',
    'estimated_1rm' => isEnglish ? 'Estimated 1RM' : '1RM estimado',
    'volume' => isEnglish ? 'Set volume' : 'Volumen de serie',
    _ => isEnglish ? 'Record' : 'Récord',
  };
  String workoutSetProgress(int current, int total) =>
      isEnglish ? 'Set $current of $total' : 'Serie $current de $total';
  String shareImageSaved(String path) => isEnglish
      ? 'Card image saved to $path'
      : 'Imagen de la tarjeta guardada en $path';
  String get shareImageError => isEnglish
      ? 'Could not export card image.'
      : 'No se pudo generar la imagen de la tarjeta.';
  String get celebrationTabMuscles => isEnglish ? 'Muscles' : 'Músculos';
  String get muscleMapTitle => isEnglish ? 'Muscle map' : 'Mapa muscular';
  String get muscleViewFront => isEnglish ? 'Front' : 'Frontal';
  String get muscleViewBack => isEnglish ? 'Back' : 'Posterior';
  String get muscleLegendPrimary => isEnglish ? 'Primary' : 'Principal';
  String get muscleLegendSecondary => isEnglish ? 'Secondary' : 'Secundario';
  String get muscleDistributionTitle =>
      isEnglish ? 'Muscle distribution' : 'Distribución muscular';
  String get muscleDistributionEmpty => isEnglish
      ? 'Complete a set to see muscle distribution.'
      : 'Completa una serie para ver la distribución muscular.';
  String get finishAction => isEnglish ? 'Finish' : 'Finalizar';
  String get finishWorkoutAction => isEnglish ? 'Finish' : 'Terminar';
  String get finishWorkoutBtn =>
      isEnglish ? 'Finish workout' : 'Finalizar entrenamiento';

  // --- Gym Consistency Heat Map ---
  String get consistencyTitle =>
      isEnglish ? 'Gym consistency' : 'Constancia en el gimnasio';
  String get trainedLegend => isEnglish ? 'Trained' : 'Entrenado';
  String get restLegend => isEnglish ? 'Rest' : 'Descanso';
  String workoutsIn3Months(int count) => isEnglish
      ? '$count ${count == 1 ? 'workout' : 'workouts'} in 3 months'
      : '$count ${count == 1 ? 'entreno' : 'entrenos'} en 3 meses';
  String workoutsInYear(int count, int year) => isEnglish
      ? '$count ${count == 1 ? 'workout' : 'workouts'} in $year'
      : '$count ${count == 1 ? 'entreno' : 'entrenos'} en $year';
  String get consistencyExploreAction =>
      isEnglish ? 'View full year' : 'Ver año completo';
  String get previousYearTooltip =>
      isEnglish ? 'Previous year' : 'Año anterior';
  String get nextYearTooltip => isEnglish ? 'Next year' : 'Año siguiente';
  String noWorkoutsInYear(int year) => isEnglish
      ? 'No workouts recorded in $year.'
      : 'Sin entrenos registrados en $year.';
  List<String> get shortMonthNames => isEnglish
      ? const [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ]
      : const [
          'Ene',
          'Feb',
          'Mar',
          'Abr',
          'May',
          'Jun',
          'Jul',
          'Ago',
          'Sep',
          'Oct',
          'Nov',
          'Dic',
        ];

  // --- Compact Nutrition Header ---
  String get remainingLabel => isEnglish ? 'Remaining' : 'Restantes';
  String get excessLabel => isEnglish ? 'Over' : 'Exceso';
  String kcalRemainingText(int kcal) =>
      isEnglish ? '$kcal kcal remaining' : '$kcal kcal restantes';
  String kcalOverText(int kcal) =>
      isEnglish ? '$kcal kcal over' : '$kcal kcal de más';

  // --- Custom Nutrition Goals (Edit Profile) ---
  String get nutritionGoalsSectionTitle =>
      isEnglish ? 'Nutrition targets' : 'Objetivos nutricionales';
  String get nutritionGoalsSectionSubtitle => isEnglish
      ? 'Customize your daily calories and macros or recalculate them automatically.'
      : 'Personaliza tus calorías y macros diarios o recálculalos automáticamente.';
  String get caloriesKcalLabel =>
      isEnglish ? 'Calories (kcal)' : 'Calorías (kcal)';
  String get proteinGramsLabel => isEnglish ? 'Protein (g)' : 'Proteína (g)';
  String get carbsGramsLabel =>
      isEnglish ? 'Carbohydrates (g)' : 'Carbohidratos (g)';
  String get fatGramsLabel => isEnglish ? 'Fat (g)' : 'Grasas (g)';
  String get waterLitersLabel => isEnglish ? 'Water (L)' : 'Agua (L)';
  String get autoRecalculateMacros =>
      isEnglish ? 'Auto recalculate' : 'Recalcular automático';
  String get editNutritionGoalsTooltip =>
      isEnglish ? 'Edit nutrition targets' : 'Editar objetivos nutricionales';
  String get quickNutritionGoalsSaved => isEnglish
      ? 'Nutrition targets updated.'
      : 'Objetivos nutricionales actualizados.';

  // --- Modular Nutrition Engine & Explainability ---
  String get desiredPaceLabel => isEnglish ? 'Desired pace' : 'Ritmo deseado';
  String get nonGymActivityLabel => isEnglish
      ? 'Daily activity (outside gym)'
      : 'Actividad diaria (fuera del gimnasio)';
  String goalPaceName(GoalPace pace) {
    return switch (pace) {
      GoalPace.gentle => isEnglish ? 'Gentle' : 'Suave',
      GoalPace.moderate => isEnglish ? 'Moderate' : 'Moderado',
      GoalPace.aggressive => isEnglish ? 'Ambitious' : 'Exigente',
    };
  }

  String get howIsCalculated =>
      isEnglish ? 'How is this calculated?' : '¿Cómo se calcula?';
  String get howCalculatedTitle => isEnglish
      ? 'How your targets are calculated'
      : '¿Cómo se calculan tus objetivos?';
  String get bmrLabel =>
      isEnglish ? 'BMR (Mifflin-St Jeor)' : 'MB (Mifflin-St Jeor)';
  String get tdeeLabel => isEnglish ? 'Estimated TDEE' : 'GET estimado';
  String get activityFactorLabel =>
      isEnglish ? 'Unified activity factor' : 'Factor único de actividad';
  String get calorieAdjustmentLabel =>
      isEnglish ? 'Goal & pace adjustment' : 'Ajuste objetivo / ritmo';
  String get adjustedWeightProteinNote => isEnglish
      ? 'Protein uses adjusted body weight because BMI ≥ 30.'
      : 'La proteína usa peso ajustado por IMC ≥ 30.';
  String get sourcesTitle =>
      isEnglish ? 'Reference sources' : 'Fuentes de referencia';
  String get nutritionDisclaimer => isEnglish
      ? 'This is an initial indicative estimate and does not replace guidance from a healthcare professional or registered dietitian.'
      : 'Esta es una estimación inicial orientativa y no sustituye la valoración de un profesional sanitario ni dietista-nutricionista.';
  String get weeklyAdjustmentTitle =>
      isEnglish ? 'Weekly progress adjustment' : 'Ajuste semanal sugerido';
  String get applyAdjustment =>
      isEnglish ? 'Apply adjustment' : 'Aplicar ajuste';
  String get dismissAdjustment => isEnglish ? 'Dismiss' : 'Descartar';
  String get adjustmentAppliedSnack => isEnglish
      ? 'Weekly nutrition adjustment applied.'
      : 'Ajuste semanal aplicado.';

  // --- Ingredient Modal ---
  String get searchOpenFoodFactsHint =>
      isEnglish ? 'Search Open Food Facts' : 'Buscar en Open Food Facts';
  String get scanBarcodeTooltip =>
      isEnglish ? 'Scan barcode' : 'Escanear código de barras';
  String get macrosPer100g =>
      isEnglish ? 'Macros per 100 g' : 'Macros por 100 g';
  String get proteinShortLabel => 'Prot (g)';
  String get carbsShortLabel => 'Carbs (g)';
  String get fatShortLabel => isEnglish ? 'Fat (g)' : 'Grasas (g)';

  // --- Exercise Detail (Hevy-style Tabs & PRs) ---
  String get exercisesTitle => isEnglish ? 'Exercises' : 'Ejercicios';
  String get exerciseNotFoundTitle =>
      isEnglish ? 'Exercise not found' : 'Ejercicio no encontrado';
  String get exerciseNotFoundMsg => isEnglish
      ? 'This exercise is no longer available.'
      : 'Este ejercicio ya no está disponible.';
  String get exerciseTabSummary => isEnglish ? 'Summary' : 'Resumen';
  String get exerciseTabHistory => isEnglish ? 'History' : 'Historial';
  String get exerciseTabInstructions =>
      isEnglish ? 'Instructions' : 'Indicaciones';
  String get primaryMusclesLabel =>
      isEnglish ? 'Primary muscles' : 'Músculos principales';
  String get secondaryMusclesLabel =>
      isEnglish ? 'Secondary muscles' : 'Músculos secundarios';
  String get equipmentLabel => isEnglish ? 'Equipment' : 'Material';
  String get bodyPartLabel => isEnglish ? 'Target area' : 'Zona';
  String get personalRecordsTitle =>
      isEnglish ? 'Personal records' : 'Récords personales';
  String get prMaxWeight => isEnglish ? 'Heaviest weight' : 'Mayor peso';
  String get prEstimated1Rm => isEnglish ? 'Best est. 1RM' : 'Mejor 1RM est.';
  String get prBestSetVolume =>
      isEnglish ? 'Best set volume' : 'Mejor vol. serie';
  String get prBestSessionVolume =>
      isEnglish ? 'Best session volume' : 'Mejor vol. sesión';
  String get noExerciseHistoryTitle =>
      isEnglish ? 'No history yet' : 'Sin historial aún';
  String get noExerciseHistoryMsg => isEnglish
      ? 'Complete sets of this exercise in a workout to see your progress here.'
      : 'Completa series de este ejercicio en un entrenamiento para ver tu progreso aquí.';
  String get setColHeader => isEnglish ? 'SET' : 'SERIE';
  String get weightAndRepsColHeader =>
      isEnglish ? 'WEIGHT & REPS' : 'PESO Y REPS';
  String get volumeColHeader => isEnglish ? 'VOLUME' : 'VOLUMEN';
  String get warmupBadge => isEnglish ? 'W' : 'C';
  String get stepByStepTitle =>
      isEnglish ? 'Step-by-step technique' : 'Técnica paso a paso';
  String get commonMistakesTitle =>
      isEnglish ? 'Common mistakes' : 'Errores comunes';

  // --- Routine Exercise Config & Active Workout Live Editing ---
  String get fixedRepsLabel => isEnglish ? 'Fixed' : 'Fijo';
  String get rangeRepsLabel => isEnglish ? 'Range' : 'Rango';
  String get minRepsLabel => isEnglish ? 'Min' : 'Mín';
  String get maxRepsLabel => isEnglish ? 'Max' : 'Máx';
  String get warmupSetsLabel =>
      isEnglish ? 'Warmup sets' : 'Series de calentamiento';
  String get warmupSetsHint =>
      isEnglish ? 'Pre-created as W1, W2...' : 'Pre-creadas como C1, C2...';
  String get activeWorkoutTitle =>
      isEnglish ? 'Active workout' : 'Entrenamiento activo';
  String get minimizeWorkoutAction =>
      isEnglish ? 'Minimize workout' : 'Minimizar entrenamiento';
  String get restSettingsTitle =>
      isEnglish ? 'Rest settings' : 'Ajustes de descanso';
  String get restSettingsDescription => isEnglish
      ? 'Apply this rest time to every exercise in the workout.'
      : 'Aplica este descanso a todos los ejercicios del entrenamiento.';
  String get skipRestAction => isEnglish ? 'Skip' : 'Omitir';
  String get searchExerciseAction =>
      isEnglish ? 'Search exercise' : 'Buscar ejercicio';
  String get previousColumnLabel => isEnglish ? 'PREVIOUS' : 'ANTERIOR';
  String get setColumnLabel => isEnglish ? 'SET' : 'SERIE';
  String get addExerciseToWorkout =>
      isEnglish ? 'Add exercise' : 'Añadir ejercicio';
  String get seriesDeleted => isEnglish ? 'Set deleted' : 'Serie eliminada';
  String get undoAction => isEnglish ? 'Undo' : 'Deshacer';
  String get setTypeSheetTitle =>
      isEnglish ? 'Set options' : 'Opciones de la serie';
  String get switchToNormalSet =>
      isEnglish ? 'Switch to normal set' : 'Cambiar a serie normal';
  String get markAsWarmupSet =>
      isEnglish ? 'Mark as warmup (W)' : 'Marcar como calentamiento (C)';
  String get deleteSetAction => isEnglish ? 'Delete set' : 'Eliminar serie';
  String get reorderExercisesAction =>
      isEnglish ? 'Reorder exercises' : 'Reordenar ejercicios';
  String get replaceExerciseAction =>
      isEnglish ? 'Replace exercise' : 'Reemplazar ejercicio';
  String get removeExerciseAction =>
      isEnglish ? 'Remove exercise' : 'Eliminar ejercicio';
  String get removeExerciseConfirmTitle =>
      isEnglish ? 'Remove exercise?' : '¿Eliminar ejercicio?';
  String removeExerciseConfirmBody(String name) => isEnglish
      ? 'Remove $name and its sets from this active workout?'
      : '¿Quitar $name y sus series de este entrenamiento activo?';
  String get changeRestTitle =>
      isEnglish ? 'Exercise rest timer' : 'Descanso del ejercicio';
  String get doneAction => isEnglish ? 'Listo' : 'Listo';
  String get addSetAction => isEnglish ? 'Add set' : 'Añadir serie';
  String get addWarmupSetAction => isEnglish ? 'Warmup' : 'Calentamiento';
  String get cannotDeleteLastSetHint => isEnglish
      ? 'At least one set is required'
      : 'Debe quedar al menos una serie';
  String get viewExerciseInfoTooltip =>
      isEnglish ? 'Exercise details & records' : 'Ver ficha y récords';
  String get viewExerciseAnimationTooltip =>
      isEnglish ? 'View exercise animation' : 'Ver animación del ejercicio';
  String get exerciseAnimationLabel =>
      isEnglish ? 'Exercise animation' : 'Animación del ejercicio';
  String get closeAction => isEnglish ? 'Close' : 'Cerrar';
  String lastTimeReference(String weightKgLabel, int reps) => isEnglish
      ? 'Last time: $weightKgLabel kg × $reps'
      : 'Última vez: $weightKgLabel kg × $reps';
  String progressionSuggestionWeight(String incrementKgLabel) => isEnglish
      ? 'Suggestion: +$incrementKgLabel kg'
      : 'Sugerencia: +$incrementKgLabel kg';
  String progressionSuggestionReps(int incrementReps) => isEnglish
      ? 'Suggestion: +$incrementReps rep'
      : 'Sugerencia: +$incrementReps rep';
  String setTargetRepsLabel(String rangeLabel) =>
      isEnglish ? 'Target: $rangeLabel' : 'Objetivo: $rangeLabel';

  // --- Starter Routine Templates & Quick Card Actions ---
  String get loadTemplateAction =>
      isEnglish ? 'Load template' : 'Cargar plantilla';
  String get templatesSheetTitle =>
      isEnglish ? 'Routine templates & import' : 'Plantillas e importación';
  String get templatesTabLabel => isEnglish ? 'Templates' : 'Plantillas';
  String get importBlockTabLabel =>
      isEnglish ? 'Import block' : 'Importar bloque';
  String get templatesSubtitle => isEnglish
      ? 'Choose a starter strength template or paste a structured block. Every created routine is fully editable.'
      : 'Elige una plantilla base de fuerza o pega un bloque estructurado. Podrás editar la rutina por completo.';
  String get useAndEditTemplate =>
      isEnglish ? 'Load & edit' : 'Cargar y editar';
  String get addTemplateNow => isEnglish ? 'Add' : 'Añadir';
  String get importBlockHelper => isEnglish
      ? 'Optional title on line 1, then one exercise per line: Exercise | Sets×Reps | Rest'
      : 'Título opcional en la 1.ª línea y un ejercicio por línea: Ejercicio | Series×Reps | Descanso';
  String get importBlockHint => isEnglish
      ? 'Upper Strength\nBarbell bench press | 4x6-8 | 150s\nBarbell bent over row | 4x8 | 120s'
      : 'Torso Fuerza\nPress de banca con barra | 4x6-8 | 150s\nRemo con barra | 4x8 | 120s';
  String get importRoutineAction =>
      isEnglish ? 'Import routine' : 'Importar rutina';
  String get importRoutineError => isEnglish
      ? 'No matching exercises found. Check the exercise names and try again.'
      : 'No se reconocieron ejercicios del catálogo. Revisa los nombres e inténtalo de nuevo.';
  String get editRoutineAction => isEnglish ? 'Edit routine' : 'Editar rutina';
  String get startWorkoutAction =>
      isEnglish ? 'Start workout' : 'Empezar entrenamiento';
  String templateCreatedBanner(String name) => isEnglish
      ? 'Routine "$name" created and ready to edit.'
      : 'Rutina "$name" creada y lista para editar.';

  // --- Weekly Muscle Heatmap ---
  String get muscleHeatLow => isEnglish ? 'Low' : 'Baja';
  String get muscleHeatMedium => isEnglish ? 'Medium' : 'Media';
  String get muscleHeatHigh => isEnglish ? 'High' : 'Alta';
  String get weeklyMuscleHeatmapTitle => isEnglish
      ? 'Weekly muscle heatmap (Mon–Sun)'
      : 'Mapa muscular semanal (Lun–Dom)';
  String get weeklyMuscleHeatmapEmpty => isEnglish
      ? 'Complete a workout this week (Mon–Sun) to see your weekly muscle load.'
      : 'Completa un entrenamiento esta semana (Lun–Dom) para ver tu carga muscular semanal.';
  String get weeklyMuscleHeatmapPastEmpty => isEnglish
      ? 'No effective sets recorded in this Monday–Sunday week.'
      : 'No hay series efectivas registradas en esta semana (Lun–Dom).';
  String get weeklyVolumeTitle =>
      isEnglish ? 'Weekly volume' : 'Volumen semana';
  String get yourSessionsTitle => isEnglish ? 'Your sessions' : 'Tus sesiones';
  String get yourSessionsSubtitle => isEnglish
      ? 'Saved sessions with duration, volume and PRs.'
      : 'Sesiones guardadas con duración, volumen y PRs.';
  String allSessionsCountLabel(int count) =>
      isEnglish ? '$count saved' : '$count guardadas';
  String historyWeekCurrentBadge(String range) =>
      isEnglish ? 'This week (Mon–Sun) · $range' : 'Esta semana (Lun–Dom) · $range';
  String historyWeekPastBadge(String range) =>
      isEnglish ? 'Mon–Sun · $range' : 'Lun–Dom · $range';
  String get previousWeekTooltip =>
      isEnglish ? 'Previous week' : 'Semana anterior';
  String get nextWeekTooltip => isEnglish ? 'Next week' : 'Semana siguiente';
  String get resetToCurrentWeekTooltip =>
      isEnglish ? 'Back to current week' : 'Volver a esta semana';
  String get deleteAllHistoryAction =>
      isEnglish ? 'Delete all history' : 'Borrar todo el historial';
  String get deleteAllHistoryConfirmTitle =>
      isEnglish ? 'Delete all workout history?' : '¿Borrar todo el historial?';
  String deleteAllHistoryConfirmBody(int count) => isEnglish
      ? 'This will permanently delete all $count saved sessions and their sets from this device and your synced account. Your routines will not be deleted.'
      : 'Se eliminarán permanentemente las $count sesiones guardadas y todas sus series tanto de este dispositivo como de tu cuenta sincronizada. Tus rutinas no se borrarán.';
  String get deleteAllHistoryConfirmBtn =>
      isEnglish ? 'Delete all' : 'Borrar todo';
  String allHistoryDeletedSuccess(int count) => isEnglish
      ? 'Deleted $count workout sessions.'
      : 'Se eliminaron $count sesiones del historial.';
  String get noHistoryToDelete => isEnglish
      ? 'There are no saved workouts to delete.'
      : 'No hay entrenamientos guardados para borrar.';
  String get deleteWeightTitle =>
      isEnglish ? 'Delete entry' : 'Eliminar registro';
  String deleteWeightConfirmBody(String weightLabel, String day) => isEnglish
      ? 'Delete the $weightLabel entry from $day?'
      : '¿Eliminar el registro de $weightLabel del día $day?';
  String get topMusclesThisWeek => isEnglish ? 'Most worked' : 'Más trabajados';
  String get unstimulatedMusclesThisWeek =>
      isEnglish ? 'No stimulus (this week)' : 'Sin estímulo (semana)';
  String effectiveSetsCountLabel(int count) => isEnglish
      ? '$count ${count == 1 ? 'effective set' : 'effective sets'}'
      : '$count ${count == 1 ? 'serie efectiva' : 'series efectivas'}';
  String muscleGroupLocalized(MuscleGroup group) {
    return switch (group) {
      MuscleGroup.chest => isEnglish ? 'Chest' : 'Pectorales',
      MuscleGroup.back => isEnglish ? 'Back' : 'Espalda',
      MuscleGroup.shoulders => isEnglish ? 'Shoulders' : 'Hombros',
      MuscleGroup.legs => isEnglish ? 'Legs' : 'Piernas',
      MuscleGroup.biceps => isEnglish ? 'Biceps' : 'Bíceps',
      MuscleGroup.triceps => isEnglish ? 'Triceps' : 'Tríceps',
      MuscleGroup.core => isEnglish ? 'Core' : 'Abdomen',
      MuscleGroup.calves => isEnglish ? 'Calves' : 'Gemelos',
      MuscleGroup.arms => isEnglish ? 'Arms' : 'Brazos',
      MuscleGroup.fullBody => 'Full body',
    };
  }

  // --- Live Rep Range Editing ---
  String get editRepRangeAction =>
      isEnglish ? 'Edit rep range' : 'Editar rango de reps';
  String get repRangeSheetTitle =>
      isEnglish ? 'Target rep range' : 'Rango objetivo de reps';
  String repRangeChipLabel(String rangeLabel) =>
      isEnglish ? '$rangeLabel reps' : '$rangeLabel reps';
  String get setRepRangeHint => isEnglish ? 'Rep range' : 'Rango reps';

  // --- Support & User-Profile FAQ Guide ---
  String get supportSectionTitle => isEnglish ? 'Help & guide' : 'Ayuda y guía';
  String get supportSectionSubtitle => isEnglish
      ? 'Practical answers adapted to your training style and goal.'
      : 'Respuestas prácticas adaptadas a tu nivel y objetivo.';
  String get faqGuideTitle =>
      isEnglish ? 'Guide & FAQ' : 'Guía y dudas frecuentes';
  String get faqGuideEntrySubtitle => isEnglish
      ? 'By profile: beginner, weight control, advanced & quick mode'
      : 'Por perfil: principiante, control de peso, avanzado y poco tiempo';

  String get faqProfileBeginnerTitle => isEnglish ? 'Beginner' : 'Principiante';
  String get faqProfileBeginnerSubtitle => isEnglish
      ? 'Clear basics to start training and tracking without overwhelm.'
      : 'Lo esencial para empezar a entrenar y registrar sin complicarte.';
  String get faqQ1Beginner => isEnglish
      ? 'What are calories and macros (protein, carbs, fats)?'
      : '¿Qué significan calorías y macros (proteína, carbohidratos, grasas)?';
  String get faqA1Beginner => isEnglish
      ? 'Calories measure total daily energy. Protein (4 kcal/g) builds and protects muscle, carbohydrates (4 kcal/g) fuel workouts, and fats (9 kcal/g) support hormones and recovery.'
      : 'Las calorías miden tu energía diaria total. La proteína (4 kcal/g) repara y construye músculo, los carbohidratos (4 kcal/g) dan energía al entreno y las grasas (9 kcal/g) sostienen la recuperación hormonal.';
  String get faqQ2Beginner => isEnglish
      ? 'What are warmup sets (W) vs working sets?'
      : '¿Qué son las series de calentamiento (C) frente a las efectivas?';
  String get faqA2Beginner => isEnglish
      ? 'Warmup sets (C/W) prepare joints and technique with light weight and do NOT count toward your records or weekly muscle heatmap. Numbered sets (1, 2, 3...) are your effective sets.'
      : 'Las series de calentamiento (C) preparan articulaciones y técnica con poco peso y no cuentan en récords ni en el mapa muscular. Las series numeradas (1, 2, 3...) son tus series efectivas.';
  String get faqQ3Beginner => isEnglish
      ? 'How should I start without overcomplicating things?'
      : '¿Cómo empezar sin complicarme?';
  String get faqA3Beginner => isEnglish
      ? 'Go to Routines, tap "Load template" and pick a base split (Upper, Legs or Push/Pull). Log your weights honestly and focus on steady technique week after week.'
      : 'Entra en Rutinas, pulsa "Cargar plantilla" y elige una base (Torso, Pierna o Empuje/Tirón). Anota tus pesos reales y prioriza técnica constante semana a semana.';

  String get faqProfileWeightTitle =>
      isEnglish ? 'Weight control & fat loss' : 'Control y pérdida de peso';
  String get faqProfileWeightSubtitle => isEnglish
      ? 'Tools to track intake accurately and adjust your deficit smoothly.'
      : 'Herramientas para controlar tus calorías y evolución corporal.';
  String get faqQ1Weight => isEnglish
      ? 'How do I use the barcode scanner in Nutrition?'
      : '¿Cómo uso el escáner de códigos de barras?';
  String get faqA1Weight => isEnglish
      ? 'When adding a meal or ingredient, tap the barcode icon inside "Search Open Food Facts..." to scan the package label and auto-fill calories and macros per 100 g.'
      : 'Al añadir comida o ingrediente, pulsa el icono de código de barras dentro de "Buscar en Open Food Facts..." para escanear el envase y rellenar calorías y macros por 100 g al instante.';
  String get faqQ2Weight => isEnglish
      ? 'How does the weekly calorie adjustment work?'
      : '¿Cómo funciona el ajuste semanal de calorías?';
  String get faqA2Weight => isEnglish
      ? 'Log your weight regularly in Profile or History. Every 7 days, TrazoFit compares your real trend against your target pace (gentle, moderate or ambitious) and suggests small calorie tweaks when needed.'
      : 'Registra tu peso con regularidad en Perfil o Historial. Cada 7 días, TrazoFit compara tu tendencia real con el ritmo elegido (suave, moderado o exigente) y sugiere ajustes moderados de kcal si hace falta.';
  String get faqQ3Weight => isEnglish
      ? 'How often should I weigh in and log water?'
      : '¿Cómo llevar mejor el seguimiento de peso e hidratación?';
  String get faqA3Weight => isEnglish
      ? 'Weigh yourself in the morning under similar conditions 3–7 times a week so daily water fluctuations smooth out, and track water in liters from Nutrition or Home.'
      : 'Pésate por la mañana en condiciones similares varias veces por semana para suavizar oscilaciones diarias, y registra tu agua en litros desde Nutrición o Inicio.';

  String get faqProfileAdvancedTitle => isEnglish ? 'Advanced' : 'Avanzado';
  String get faqProfileAdvancedSubtitle => isEnglish
      ? 'Deep metrics behind PRs, double progression and 7-day volume maps.'
      : 'Métricas detalladas: récords Epley, progresión y carga semanal.';
  String get faqQ1Advanced => isEnglish
      ? 'How are PRs (weight, estimated 1RM and volume) calculated?'
      : '¿Cómo se calculan los PRs (peso, 1RM estimado y volumen)?';
  String get faqA1Advanced => isEnglish
      ? 'Only completed working sets count. Heaviest weight tracks top load, estimated 1RM uses the Epley formula w × (1 + reps/30), set volume measures kg × reps, and session volume sums the whole exercise.'
      : 'Solo cuentan series efectivas completadas. Mayor peso registra la carga máxima, 1RM estimado usa Epley w × (1 + reps/30), mejor volumen de serie mide kg × reps y el de sesión suma todo el ejercicio.';
  String get faqQ2Advanced => isEnglish
      ? 'When do load/rep progression suggestions appear?'
      : '¿Cómo funciona la progresión de cargas y rangos de reps?';
  String get faqA2Advanced => isEnglish
      ? 'If every working set in your previous completed session reached the upper limit of your rep range, TrazoFit suggests +2.5 kg on barbells/machines or +1 rep on bodyweight and light dumbbells. You can adjust the target rep range live mid-workout.'
      : 'Si en la sesión anterior completaste el límite superior del rango en todas las series efectivas, TrazoFit sugiere +2,5 kg en barra/máquina o +1 rep en peso corporal o mancuerna ligera. Puedes ajustar el rango en directo.';
  String get faqQ3Advanced => isEnglish
      ? 'How does the weekly (Mon–Sun) muscle heatmap score volume?'
      : '¿Cómo interpreta el mapa de calor muscular la semana (Lun–Dom)?';
  String get faqA3Advanced => isEnglish
      ? 'Each completed effective set adds 1.0 point to primary target muscles and 0.5 points to secondary muscles during the current week (Monday to Sunday): < 4 eq. sets (Low), 4–9 (Medium), ≥ 10 (High).'
      : 'Cada serie efectiva completada esta semana (de lunes a domingo) suma 1,0 punto al músculo principal y 0,5 a los secundarios: < 4 series eq. (Baja), 4–9 (Media) y ≥ 10 (Alta).';

  String get faqProfileBusyTitle => isEnglish ? 'Short on time' : 'Poco tiempo';
  String get faqProfileBusySubtitle => isEnglish
      ? 'Shortcuts to log food and launch workouts in seconds.'
      : 'Atajos para registrar comidas y empezar entrenos en segundos.';
  String get faqQ1Busy => isEnglish
      ? 'How can I log meals faster without searching every ingredient?'
      : '¿Cómo uso el registro rápido de comidas?';
  String get faqA1Busy => isEnglish
      ? 'Use Quick Log in Nutrition to type total kcal/macros directly, scan a barcode, or pick from your recent foods and saved recipes in one tap.'
      : 'Usa el registro rápido en Nutrición para introducir kcal/macros directos, escanear un código de barras o elegir entre alimentos recientes y recetas guardadas.';
  String get faqQ2Busy => isEnglish
      ? 'Can I repeat yesterday’s meals or favorite combos?'
      : '¿Puedo repetir comidas rápidamente?';
  String get faqA2Busy => isEnglish
      ? 'Yes: recent foods and your custom recipes stay saved so you can duplicate common breakfasts, shakes or dinners in a couple of taps.'
      : 'Sí: tus alimentos recientes y recetas guardadas permanecen accesibles para repetir desayunos, batidos o cenas habituales en un par de toques.';
  String get faqQ3Busy => isEnglish
      ? 'What is the fastest way to start a training session?'
      : '¿Cómo arranco una rutina en segundos?';
  String get faqA3Busy => isEnglish
      ? 'Load any starter template once, then tap "Start workout" directly on the routine card in Routines or on the Home screen. Your previous weights pre-fill automatically.'
      : 'Carga una plantilla una vez y luego pulsa "Empezar entrenamiento" directo en su tarjeta de Rutinas o desde Inicio: tus pesos anteriores se autorrellenan solos.';

  // --- Data Export (JSON / CSV) ---
  String get exportDataTitle =>
      isEnglish ? 'Export data (JSON / CSV)' : 'Exportar datos (JSON / CSV)';
  String get exportDataSubtitle => isEnglish
      ? 'Download or share a full JSON backup or CSV tables for workouts and body weight.'
      : 'Descarga o comparte un backup completo JSON o tablas CSV de entrenos y peso.';
  String get exportSheetTitle =>
      isEnglish ? 'Choose export format' : 'Elige formato de exportación';
  String get exportFormatJsonTitle =>
      isEnglish ? 'Full backup (JSON)' : 'Backup completo (JSON)';
  String get exportFormatJsonSubtitle => isEnglish
      ? 'Profile, goals, routines, workouts, nutrition and weight.'
      : 'Perfil, objetivos, rutinas, entrenamientos, nutrición y pesos.';
  String get exportFormatWorkoutsCsvTitle =>
      isEnglish ? 'Workouts (CSV)' : 'Entrenamientos (CSV)';
  String get exportFormatWorkoutsCsvSubtitle => isEnglish
      ? 'All completed sets, loads, reps, volume and PRs for Excel/Sheets.'
      : 'Todas las series completadas, cargas, reps, volumen y PRs para Excel/Sheets.';
  String get exportFormatWeightsCsvTitle =>
      isEnglish ? 'Body weight (CSV)' : 'Peso corporal (CSV)';
  String get exportFormatWeightsCsvSubtitle => isEnglish
      ? 'Daily body weight log and notes ready for spreadsheets.'
      : 'Registro diario de peso corporal y notas listo para hojas de cálculo.';
  String exportSuccessShared(String fileName) =>
      isEnglish ? 'Exported $fileName.' : 'Archivo $fileName exportado.';
  String exportSuccessClipboard(String fileName) => isEnglish
      ? 'Copied $fileName to clipboard.'
      : 'Contenido de $fileName copiado al portapapeles.';
  String get exportFailedMessage => isEnglish
      ? 'Could not export data right now.'
      : 'No se pudo exportar los datos ahora mismo.';

  // --- Saved Meals, Repeat Previous Meal & Hevy CSV Import ---
  String get saveToMyMealsAction =>
      isEnglish ? 'Save to My Meals' : 'Guardar en Mis Comidas';
  String get saveAlsoToMyMealsLabel =>
      isEnglish ? 'Also save to My Meals' : 'Guardar también en Mis Comidas';
  String savedToMyMealsSnack(String name) => isEnglish
      ? '"$name" saved to My Meals.'
      : '"$name" guardado en Mis Comidas.';
  String get repeatPreviousMealTitle =>
      isEnglish ? 'Repeat from yesterday' : 'Repetir de ayer';
  String get repeatMealAction => isEnglish ? 'Repeat' : 'Repetir';
  String repeatedMealSnack(int count, MealType mealType) => isEnglish
      ? 'Added $count ${count == 1 ? 'item' : 'items'} to ${mealTypeName(mealType)}.'
      : 'Repetido ($count) en ${mealTypeName(mealType)}.';

  String get hevyImportTitle =>
      isEnglish ? 'Coming from Hevy?' : '¿Vienes de Hevy?';
  String get hevyImportSubtitle => isEnglish
      ? 'Optionally import your past workout history from a Hevy CSV or TrazoFit JSON file so your PRs and charts start ready.'
      : 'Importa opcionalmente tu historial desde un archivo CSV de Hevy o JSON de TrazoFit para empezar con tus récords y gráficas listos.';
  String get hevySkipAction => isEnglish ? 'Skip' : 'Omitir';
  String get hevyLoadCsvFileAction =>
      isEnglish ? 'Load file (.csv / .json)' : 'Cargar archivo (.csv / .json)';
  String get importJsonFileAction =>
      isEnglish ? 'Load JSON file' : 'Cargar archivo (.json)';
  String get hevyPasteCsvLabel => isEnglish
      ? 'Or paste your CSV / JSON content here'
      : 'O pega aquí el contenido CSV o JSON';
  String get hevyPasteCsvHint => isEnglish
      ? 'title,start_time,exercise_title,set_index,set_type,weight_kg,reps\nPush,1 Dec 2026 18:00,Barbell Bench Press,0,normal,80,8'
      : 'title,start_time,exercise_title,set_index,set_type,weight_kg,reps\nEmpuje,1 Dec 2026 18:00,Press de banca con barra,0,normal,80,8';
  String get hevyAnalyzeCsvAction =>
      isEnglish ? 'Preview import' : 'Analizar archivo';
  String get hevyAnalyzingProgress =>
      isEnglish ? 'Analyzing workouts...' : 'Analizando entrenamientos...';
  String get hevyImportingProgress =>
      isEnglish ? 'Importing workouts and sets...' : 'Importando sesiones y series...';
  String hevyLargeFileNotice(int linesCount) => isEnglish
      ? 'Large file loaded ($linesCount lines processed smoothly in memory).'
      : 'Archivo grande cargado ($linesCount líneas preparadas en memoria para evitar bloqueos).';
  String get hevyConfirmImportAction =>
      isEnglish ? 'Confirm import' : 'Confirmar importación';
  String hevyPreviewSummary(int workouts, int sets, int duplicates) => isEnglish
      ? '$workouts workouts · $sets sets ready ($duplicates duplicates skipped)'
      : '$workouts entrenos · $sets series listas ($duplicates duplicados omitidos)';
  String get hevyNothingToImport => isEnglish
      ? 'No new workouts found in this file.'
      : 'No se encontraron entrenos nuevos en este archivo.';
  String get hevyFileReadError => isEnglish
      ? 'Could not read the selected file.'
      : 'No se pudo leer el archivo seleccionado.';
  String get importEmptyFileError => isEnglish
      ? 'The selected file is empty.'
      : 'El archivo seleccionado está vacío.';
  String get importInvalidCsvError => isEnglish
      ? 'Invalid CSV format. Check that it includes Hevy exercise columns and workout rows.'
      : 'Formato CSV no válido. Comprueba que incluya columnas de ejercicio de Hevy y filas de series.';
  String get importInvalidJsonError => isEnglish
      ? 'Invalid JSON file. Make sure it is a TrazoFit backup or workout history JSON.'
      : 'JSON no válido. Comprueba que sea una copia de seguridad de TrazoFit o una lista de entrenamientos.';
  String get jsonBackupPreviewTitle =>
      isEnglish ? 'TrazoFit JSON backup ready' : 'Copia JSON de TrazoFit lista';
  String jsonBackupPreviewSummary(
    int routines,
    int sessions,
    int bodyMetrics,
    int foodLogs,
  ) => isEnglish
      ? '$routines routines · $sessions workouts · $bodyMetrics weights · $foodLogs meals'
      : '$routines rutinas · $sessions entrenos · $bodyMetrics pesos · $foodLogs comidas';
  String get confirmJsonBackupRestore =>
      isEnglish ? 'Restore JSON backup' : 'Restaurar copia JSON';
  String get jsonBackupRestoredSuccess => isEnglish
      ? 'JSON backup restored successfully.'
      : 'Copia de seguridad JSON restaurada.';
  String hevyImportedSuccess(int count) => isEnglish
      ? 'Imported $count ${count == 1 ? 'workout' : 'workouts'}.'
      : 'Se importaron $count ${count == 1 ? 'entreno' : 'entrenos'}.';
  String hevyLoadedFileBadge(String filename) =>
      isEnglish ? 'File received: $filename' : 'Archivo recibido: $filename';
  String get deleteHevyImportsAction =>
      isEnglish ? 'Delete Hevy imports' : 'Borrar importaciones de Hevy';
  String get deleteHevyImportsTitle => isEnglish
      ? 'Delete imported Hevy sessions?'
      : '¿Borrar sesiones importadas de Hevy?';
  String deleteHevyImportsConfirmBody(int count) => isEnglish
      ? 'This will remove $count ${count == 1 ? 'session' : 'sessions'} imported from Hevy so you can re-import cleanly. Your manual workouts and routines will be kept.'
      : 'Se eliminarán $count ${count == 1 ? 'sesión importada' : 'sesiones importadas'} de Hevy para reimportar en limpio. Tus entrenamientos manuales y rutinas propias no se borrarán.';
  String get deleteHevyImportsConfirmBtn =>
      isEnglish ? 'Delete imports' : 'Borrar importaciones';
  String hevyImportsDeletedSuccess(int count) => isEnglish
      ? 'Deleted $count imported Hevy ${count == 1 ? 'session' : 'sessions'}.'
      : 'Se eliminaron $count ${count == 1 ? 'sesión importada' : 'sesiones importadas'} de Hevy.';
  String get noHevyImportsToDelete => isEnglish
      ? 'No imported Hevy sessions found.'
      : 'No hay sesiones importadas de Hevy para borrar.';
  String get deleteSessionAction =>
      isEnglish ? 'Delete workout' : 'Eliminar sesión';
  String get deleteSessionConfirmTitle =>
      isEnglish ? 'Delete workout session?' : '¿Eliminar sesión del historial?';
  String deleteSessionConfirmBody(String name) => isEnglish
      ? 'This will remove "$name" from your workout history.'
      : 'Se eliminará "$name" de tu historial de entrenamientos.';
  String get sessionDeletedSuccess => isEnglish
      ? 'Workout session deleted.'
      : 'Sesión eliminada del historial.';

  // --- Barcode Cache & Corrections ---
  String get barcodeFromCacheBadge => isEnglish ? 'From cache' : 'Desde caché';
  String get barcodeLocalCacheBadge =>
      isEnglish ? 'Offline cache' : 'Caché local';
  String get barcodeCorrectedCacheBadge =>
      isEnglish ? 'Cached · Corrected' : 'Caché · Corregido';
  String get scannerLookupHint => isEnglish
      ? 'Trazofit checks the fast cache first and falls back to Open Food Facts.'
      : 'Trazofit consulta la caché rápida y Open Food Facts para rellenar los macros.';
  String get adjustValuesPer100g =>
      isEnglish ? 'Adjust name / 100g' : 'Ajustar valores / 100g';
  String get editProductAndMacrosTitle => isEnglish
      ? 'Edit product & macros per 100 g'
      : 'Editar producto y macros por 100 g';
  String get productNameLabel =>
      isEnglish ? 'Product name' : 'Nombre del producto';
  String get updateBarcodeCacheAction =>
      isEnglish ? 'Save correction to cache' : 'Actualizar macros en caché';
  String get barcodeCacheUpdatedSnack => isEnglish
      ? 'Barcode macros updated in cache for future scans.'
      : 'Macros del código guardados en caché para futuros escaneos.';
  String get barcodeCacheSavedLocalOnlySnack => isEnglish
      ? 'Saved locally. It will sync once cloud cache is available.'
      : 'Guardado en caché local para este dispositivo.';
  String lookingUpBarcode(String code) =>
      isEnglish ? 'Looking up $code...' : 'Buscando $code...';
  String barcodeNotFoundNotice(String code) => isEnglish
      ? 'Barcode $code not found in cache or Open Food Facts. Try manual entry.'
      : 'No hemos encontrado $code en caché ni en Open Food Facts. Prueba con entrada manual.';
  String get barcodeLookupErrorNotice => isEnglish
      ? 'Could not look up that barcode. Try again.'
      : 'No se pudo consultar la base de datos. Inténtalo otra vez.';
  String get pointAtBarcodeTitle =>
      isEnglish ? 'Point at a barcode' : 'Apunta al código de barras';
  String get createManualFoodAction =>
      isEnglish ? 'Create product manually' : 'Crear producto manual';

  // --- Bodyweight Workout UI ---
  String get bodyweightBadge => isEnglish ? 'BW' : 'PC';
  String get addBallastAction =>
      isEnglish ? 'Add added weight (kg)' : 'Añadir lastre (kg)';
  String get useBodyweightOnlyAction =>
      isEnglish ? 'Use bodyweight only' : 'Usar solo peso corporal';

  // --- Monthly Report & Home Popup ---
  String get monthlyReportTitle =>
      isEnglish ? 'Monthly report' : 'Informe mensual';
  String monthlyReportReadyTitle(String monthLabel) => isEnglish
      ? 'Your $monthLabel report is ready'
      : 'Tu informe de $monthLabel está listo';
  String get viewReportAction => isEnglish ? 'View report' : 'Ver informe';
  String get dismissReportAction => isEnglish ? 'Dismiss' : 'Descartar';
  String get monthlyComparisonPrevLabel =>
      isEnglish ? 'vs prev. month' : 'vs mes anterior';
  String get workoutsMetricLabel => isEnglish ? 'Workouts' : 'Entrenamientos';
  String get durationMetricLabel => isEnglish ? 'Duration' : 'Duración';
  String get volumeMetricLabel => isEnglish ? 'Volume' : 'Volumen';
  String get effectiveSetsMetricLabel =>
      isEnglish ? 'Effective sets' : 'Series efectivas';
  String get yearlyTrendTitle =>
      isEnglish ? 'Monthly progress' : 'Evolución mensual';
  String get trainingCalendarTitle =>
      isEnglish ? 'Training calendar' : 'Calendario de entrenos';
  String bestStreakDaysLabel(int days) => isEnglish
      ? 'Best streak: $days ${days == 1 ? 'day' : 'days'}'
      : 'Racha máx.: $days ${days == 1 ? 'día' : 'días'}';
  String trainedDaysSummary(int days) => isEnglish
      ? '$days active ${days == 1 ? 'day' : 'days'}'
      : '$days ${days == 1 ? 'día activo' : 'días activos'}';
  String get monthlyPrsTitle => isEnglish
      ? 'Personal records of the month'
      : 'Récords personales del mes';
  String get noMonthlyPrsHint => isEnglish
      ? 'No personal records logged in this month yet.'
      : 'Sin récords personales registrados en este mes.';
  String get topExercisesTitle =>
      isEnglish ? 'Top exercises' : 'Ejercicios principales';
  String exerciseTimesLabel(int times) => isEnglish
      ? '$times ${times == 1 ? 'time' : 'times'}'
      : '$times ${times == 1 ? 'vez' : 'veces'}';
  String get muscleBreakdownTitle =>
      isEnglish ? 'Sets by muscle' : 'Series por músculo';
  String get monthlyNutritionBodyTitle =>
      isEnglish ? 'Nutrition & body weight' : 'Nutrición y peso corporal';
  String get avgDailyCaloriesLabel =>
      isEnglish ? 'Avg kcal / day' : 'Media kcal / día';
  String get avgDailyProteinLabel =>
      isEnglish ? 'Avg protein / day' : 'Media proteína / día';
  String get bodyWeightTrendLabel =>
      isEnglish ? 'Body weight trend' : 'Tendencia peso corporal';
  String get noMonthlyNutritionBodyHint => isEnglish
      ? 'No nutrition or weight records logged in this month.'
      : 'Sin registros de nutrición ni peso corporal en este mes.';
  String get shareReportAction => isEnglish ? 'Share' : 'Compartir';
  String get monthlyReportEmptyTitle => isEnglish
      ? 'No activity in this month'
      : 'Sin actividad registrada en este mes';
  String get monthlyReportEmptyBody => isEnglish
      ? 'Switch months above or log workouts, meals or weight to build your monthly report.'
      : 'Cambia de mes arriba o registra entrenamientos, comidas o peso para generar el resumen.';

  String fullMonthName(int month) {
    const es = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    const en = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final idx = (month - 1).clamp(0, 11);
    return isEnglish ? en[idx] : es[idx];
  }

  String shortMonthInitial(int month) {
    const es = ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    const en = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    final idx = (month - 1).clamp(0, 11);
    return isEnglish ? en[idx] : es[idx];
  }

  // --- Interactive 3D Viewer ---
  String get viewer3dBadge => isEnglish ? '3D View' : 'Vista 3D';
  String get open3dViewerAction =>
      isEnglish ? 'View in 3D (Pepe 360°)' : 'Ver en 3D (Pepe 360º)';
  String get viewer3dTitle =>
      isEnglish ? '3D Form Viewer' : 'Visor 3D de técnica';
  String get viewer3dUnavailableTitle =>
      isEnglish ? '3D view coming soon' : 'Vista 3D en preparación';
  String get viewer3dUnavailableBody => isEnglish
      ? 'Interactive 3D form is currently available for Barbell Bench Press, Incline Barbell Bench Press and Barbell Squat.'
      : 'La vista interactiva en 3D está disponible por ahora en Press de banca con barra, Press inclinado con barra y Sentadilla con barra.';
  String get viewer3dHint => isEnglish
      ? 'Drag to rotate 360° · Pinch to zoom'
      : 'Arrastra para rotar 360º · Pellizca para zoom';
  String get play3dAction => isEnglish ? 'Play' : 'Reproducir';
  String get pause3dAction => isEnglish ? 'Pause' : 'Pausar';
  String get presetOverview3d => isEnglish ? 'Overview' : 'Vista general';
  String get presetGripFocus3d => isEnglish ? 'Grip focus' : 'Enfoque agarre';
  String get presetSideProfile3d => isEnglish ? 'Side view' : 'Vista lateral';
  String get resetCamera3dAction => isEnglish ? 'Reset' : 'Centrar';
  String get viewer3dGripCueTitle =>
      isEnglish ? 'Posture & Grip Focus' : 'Postura y agarre';
  String get viewer3dFlatBenchCue => isEnglish
      ? 'Flat bench (0°), retracted scapulae, pronated grip just outside shoulder width (grip markers) and forearms vertical under the bar.'
      : 'Banco plano (0º), escápulas retraídas, agarre prono algo más ancho que los hombros (marcas de agarre) y antebrazos verticales bajo la barra.';
  String get viewer3dInclineCue => isEnglish
      ? 'Bench set to ~36°, pronated grip just outside shoulder width (grip markers), elbows tucked ~45° and bar path to upper chest.'
      : 'Banco a ~36º, agarre prono algo más ancho que los hombros (marcas de agarre), codos recogidos a ~45º y barra hacia la parte alta del pecho.';
  String get viewer3dSquatCue => isEnglish
      ? 'Bar rests across upper traps with firm close grip beside shoulders (grip markers), braced torso and vertical bar path over midfoot.'
      : 'Barra sobre trapecios con agarre firme junto a los hombros (marcas de agarre), torso compacto y trayectoria vertical sobre el mediopié.';
  String get backToExerciseAction =>
      isEnglish ? 'Back to exercise' : 'Volver al ejercicio';

  // --- Workout Set Validation, Counters & PR Labels ---
  String get enterValidRepsError => isEnglish
      ? 'Enter valid reps (> 0) before completing the set.'
      : 'Introduce repeticiones válidas (> 0) antes de completar la serie.';
  String enterValidRepsWithTargetError(String targetLabel) => isEnglish
      ? 'Enter reps (> 0) before completing. Target: $targetLabel'
      : 'Introduce repeticiones (> 0) antes de completar. Objetivo: $targetLabel';
  String get enterValidWeightError => isEnglish
      ? 'Enter a valid weight (> 0 kg) before completing the set.'
      : 'Introduce un peso válido (> 0 kg) antes de completar la serie.';
  String get completeSetFailedError => isEnglish
      ? 'Could not complete the set. Check the values and try again.'
      : 'No se pudo completar la serie. Revisa los datos e inténtalo de nuevo.';
  String useTargetRepsAction(int reps) =>
      isEnglish ? 'Use $reps reps' : 'Usar $reps reps';
  String get effectiveSetsHeroLabel => isEnglish ? 'Effective' : 'Efectivas';
  String get warmupShortHeroLabel => isEnglish ? 'Warmup' : 'Calentam.';
  String get doneSetsHeroLabel => isEnglish ? 'Done' : 'Completadas';
  String get setVolumeShortLabel =>
      isEnglish ? 'Set volume' : 'Volumen de serie';

  String foodScoringModeName(FoodScoringMode mode) => switch (mode) {
    FoodScoringMode.normal => foodQualityModeNormal,
    FoodScoringMode.fitness => foodQualityModeFitness,
  };

  // --- Units & Measurements ---
  String get unitsSectionTitle => isEnglish ? 'Units' : 'Unidades';
  String get unitsSectionSubtitle => isEnglish
      ? 'Choose your preferred weight and distance units. You can change them anytime.'
      : 'Elige tus unidades de peso y distancia. Puedes cambiarlas cuando quieras.';
  String get weightUnitLabel => isEnglish ? 'Weight' : 'Peso';
  String get distanceUnitLabel => isEnglish ? 'Distance' : 'Distancia';
  String get weightUnitKgOption => 'kg';
  String get weightUnitLbsOption => 'lbs';
  String get distanceUnitKmOption => 'km';
  String get distanceUnitMiOption => 'mi';
  String get preferredUnitsTitle => isEnglish
      ? 'Preferred units (optional)'
      : 'Unidades preferidas (opcional)';
  String weightFieldLabel(WeightUnit unit) =>
      isEnglish ? 'Weight (${unit.symbol})' : 'Peso (${unit.symbol})';
  String currentWeightFieldLabel(WeightUnit unit) => isEnglish
      ? 'Current weight (${unit.symbol})'
      : 'Peso actual (${unit.symbol})';

  // --- Custom Food Product (Camera / Gallery & OCR) ---
  String get newProductTitle => isEnglish ? 'New product' : 'Nuevo producto';
  String get myProductsHeader => isEnglish ? 'My products' : 'Mis productos';
  String get newProductSubtitle => isEnglish
      ? 'Capture or choose two photos (front & nutrition table), check the data and save it to reuse.'
      : 'Haz o elige dos fotos (frontal y tabla nutricional), revisa los datos y guárdalo para reutilizarlo.';
  String get frontLabelTitle => isEnglish ? 'Front' : 'Frontal';
  String get frontLabelSubtitle => isEnglish
      ? 'Name & brand · Camera or gallery'
      : 'Nombre y marca · Cámara o galería';
  String get nutritionLabelTitle => isEnglish ? 'Nutrition' : 'Nutrición';
  String get nutritionLabelSubtitle => isEnglish
      ? 'Values table · Camera or gallery'
      : 'Tabla de valores · Cámara o galería';
  String get chooseImageSourceTitle =>
      isEnglish ? 'Choose image source' : 'Elegir origen de la imagen';
  String get changePhotoBadge => isEnglish ? 'Change' : 'Cambiar';
  String get readingLabelBtn =>
      isEnglish ? 'Reading label...' : 'Leyendo etiqueta...';
  String get extractDataBtn =>
      isEnglish ? 'Extract data' : 'Extraer datos';
  String get productNameFieldLabel =>
      isEnglish ? 'Product name' : 'Nombre del producto';
  String get brandFieldLabel => isEnglish ? 'Brand' : 'Marca';
  String get servingGramsFieldLabel =>
      isEnglish ? 'Serving size in grams' : 'Porción en gramos';
  String get valuesPer100gTitle =>
      isEnglish ? 'Values per 100 g' : 'Valores por 100 g';
  String get sugarsLabel => isEnglish ? 'Sugars' : 'Azúcares';
  String get fiberLabel => isEnglish ? 'Fibre' : 'Fibra';
  String get saltLabel => isEnglish ? 'Salt' : 'Sal';
  String get sodiumLabel => isEnglish ? 'Sodium' : 'Sodio';
  String get saveAndLogBtn =>
      isEnglish ? 'Save & log' : 'Guardar y registrar';
  String get ocrReadFailedSnack => isEnglish
      ? 'Could not read the label. You can fill in the fields manually.'
      : 'No se pudo leer la etiqueta. Puedes rellenarlo manualmente.';
  String get ocrNoDataReadableSnack => isEnglish
      ? 'No readable label data detected. You can enter or edit the values manually.'
      : 'No se detectaron datos legibles en la imagen. Puedes introducir o editar los valores manualmente.';
  String get invalidProductNameSnack => isEnglish
      ? 'Add a valid product name.'
      : 'Añade un nombre de producto válido.';
  String get imagePickFailedSnack => isEnglish
      ? 'Could not load the selected image.'
      : 'No se pudo cargar la imagen seleccionada.';

  // --- Saved Meals & Portions ---
  String get addToMealLabel => isEnglish ? 'Add to:' : 'Añadir a:';
  String get portionLabel => isEnglish ? 'Portion:' : 'Porción:';
  String get quickAddPortionLabel =>
      isEnglish ? 'Quick add:' : 'Añadir rápido:';
  String get noSavedMealsTitle =>
      isEnglish ? 'No saved meals yet' : 'No tienes comidas guardadas';
  String get noSavedMealsSubtitle => isEnglish
      ? 'Create templates for your daily dishes and log them in one tap.'
      : 'Crea plantillas para tus platos diarios y añádelos con un solo toque.';
  String get noSavedMealsLongSubtitle => isEnglish
      ? 'Create templates for your usual meals (shakes, bowls, fixed dinners) to log them in one tap.'
      : 'Crea plantillas de tus comidas habituales (batidos, boles, cenas fijas) para añadirlas en 1 toque.';
  String get createSavedMealAction =>
      isEnglish ? 'Create saved meal' : 'Crear comida guardada';
  String get createMealAction =>
      isEnglish ? 'Create meal' : 'Crear comida';
  String get createFirstMealAction =>
      isEnglish ? 'Create my first meal' : 'Crear mi primera comida';
  String get newMealAction => isEnglish ? 'New meal' : 'Nueva comida';
  String get searchMyMealsHint =>
      isEnglish ? 'Search my meals...' : 'Buscar en mis comidas...';
  String get noSearchResultsTitle =>
      isEnglish ? 'No results found' : 'No se encontraron resultados';
  String get noSearchResultsSubtitle => isEnglish
      ? 'Try a different search term.'
      : 'Intenta con otro término de búsqueda.';
  String get manualTag => isEnglish ? 'Manual' : 'Manual';
  String ingredientsShortCount(int count) =>
      isEnglish ? '$count ingr.' : '$count ingr.';
  String get proteinShortPill => isEnglish ? 'Prot' : 'Prot';
  String get carbsShortPill => isEnglish ? 'Carb' : 'Carb';
  String get fatShortPill => isEnglish ? 'Fat' : 'Grasa';
  String addedPortionToMealSnack(
    String mealName,
    String portionStr,
    MealType mealType,
  ) => isEnglish
      ? '$mealName ($portionStr×) added to ${mealTypeName(mealType)}'
      : '$mealName ($portionStr×) añadido a ${mealTypeName(mealType)}';

  // --- Routines List Quick Actions ---
  String get routineActionsTooltip =>
      isEnglish ? 'Routine actions' : 'Acciones de rutina';
  String myRoutinesCountLabel(int count) =>
      isEnglish ? 'My routines ($count)' : 'Mis rutinas ($count)';
  String get duplicateRoutineAction =>
      isEnglish ? 'Duplicate routine' : 'Duplicar rutina';
  String get deleteRoutineAction =>
      isEnglish ? 'Delete routine' : 'Eliminar rutina';
  String get deleteRoutineConfirmTitle =>
      isEnglish ? 'Delete routine?' : '¿Eliminar rutina?';
  String deleteRoutineConfirmBody(String name) => isEnglish
      ? '"$name" will be removed from your routines. Completed workouts in your history will remain intact.'
      : 'Se eliminará "$name" de tus rutinas. Los entrenamientos ya completados en tu historial no se borrarán.';
  String routineDeletedSuccess(String name) =>
      isEnglish ? 'Routine "$name" deleted.' : 'Rutina "$name" eliminada.';

  // --- Onboarding Personalization & Macro Plan ---
  String get personalizeTitle =>
      isEnglish ? 'Personalize TrazoFit' : 'Personaliza TrazoFit';
  String onboardingStepCounter(int current, int total) =>
      isEnglish ? 'Step $current of $total' : 'Paso $current de $total';
  String get onboardingBasicTitle =>
      isEnglish ? 'Your baseline' : 'Tus datos base';
  String get onboardingBasicSubtitle => isEnglish
      ? 'Only what we need to calculate realistic daily targets for you.'
      : 'Solo lo necesario para calcular objetivos reales para ti.';
  String get visibleNameLabel => isEnglish ? 'Display name' : 'Nombre visible';
  String get visibleNameMinError => isEnglish
      ? 'Name needs at least 2 characters.'
      : 'El nombre necesita al menos 2 caracteres.';
  String get genderLabel => isEnglish ? 'Gender' : 'Género';
  String get ageLabel => isEnglish ? 'Age' : 'Edad';
  String get heightCmLabel => isEnglish ? 'Height (cm)' : 'Altura (cm)';
  String get invalidOnboardingMetricsError => isEnglish
      ? 'Enter valid age (13–100), height (100–250 cm), and weight (25–350 kg).'
      : 'Introduce valores válidos de edad (13–100), altura (100–250 cm) y peso (25–350 kg).';
  String get onboardingGoalTitle =>
      isEnglish ? 'Goal & training' : 'Objetivo y frecuencia';
  String get onboardingGoalSubtitle => isEnglish
      ? 'Pick your fitness goal and weekly workout frequency.'
      : 'Elige tu objetivo físico y cuántos días entrenarás a la semana.';
  String get goalPaceLabel => isEnglish ? 'Goal pace' : 'Ritmo deseado';
  String get dailyActivityOutOfGymLabel => isEnglish
      ? 'Daily activity (outside the gym)'
      : 'Actividad diaria (fuera del gimnasio)';
  String trainingDaysPerWeekValue(int days) => isEnglish
      ? 'Weekly frequency: $days ${days == 1 ? 'day' : 'days'}'
      : 'Frecuencia semanal: $days ${days == 1 ? 'día' : 'días'}';
  String get usualTrainingTimeLabel =>
      isEnglish ? 'Typical training time' : 'Hora habitual de entreno';
  String get onboardingMacrosTitle =>
      isEnglish ? 'Your daily macro plan' : 'Tu plan diario calculado';
  String get onboardingMacrosSubtitle => isEnglish
      ? 'Calculated from your details and goal. You can fine-tune each target before continuing.'
      : 'Calculado según tus datos y objetivo. Puedes ajustar cada valor antes de seguir.';
  String onboardingFormulaSummary(
    String bmr,
    String tdee,
    String adjustmentLabel,
    String proteinPerKg,
  ) => isEnglish
      ? 'BMR $bmr kcal · TDEE $tdee kcal · Adj. $adjustmentLabel · Protein $proteinPerKg g/kg'
      : 'TMB $bmr kcal · Gasto $tdee kcal · Ajuste $adjustmentLabel · Proteína $proteinPerKg g/kg';
  String get onboardingCaloriesFieldLabel =>
      isEnglish ? 'Calories (kcal)' : 'Calorías (kcal)';
  String get onboardingProteinFieldLabel =>
      isEnglish ? 'Protein (g)' : 'Proteína (g)';
  String get onboardingCarbsFieldLabel =>
      isEnglish ? 'Carbs (g)' : 'Carbohidratos (g)';
  String get onboardingFatsFieldLabel => isEnglish ? 'Fats (g)' : 'Grasas (g)';
  String get recalculateFromDataAction =>
      isEnglish ? 'Recalculate from my details' : 'Recalcular según mis datos';
  String get waterLitersFieldLabel => isEnglish ? 'Water (L)' : 'Agua (L)';
  String get dailyMacrosMetTitle => isEnglish
      ? 'Daily macro targets completed'
      : 'Objetivos de macros del día cumplidos';
  String get dailyMacrosMetSubtitle => isEnglish
      ? 'You reached your protein, carbs and fat goals for today.'
      : 'Has alcanzado tus metas de proteína, carbohidratos y grasas de hoy.';
  String get confirmPlanAction =>
      isEnglish ? 'Confirm plan' : 'Confirmar plan';
  String get onboardingFinishBadge => isEnglish ? 'PLAN READY' : 'PLAN LISTO';
  String onboardingFinishTitle(String name) =>
      isEnglish ? 'All set, $name!' : '¡Todo listo, $name!';
  String get onboardingFinishSubtitle => isEnglish
      ? 'Your TrazoFit profile and daily nutrition targets are ready. Time to train and track your progress.'
      : 'Hemos guardado tu perfil y tus objetivos diarios en TrazoFit. Ya puedes empezar a entrenar y registrar tu progreso.';
  String get continueToAppAction =>
      isEnglish ? 'Continue to app' : 'Continuar a la app';
  String get importFromHevyOptionalAction => isEnglish
      ? 'Coming from Hevy? Import workouts'
      : '¿Vienes de Hevy? Importar datos';
  String get backAction => isEnglish ? 'Back' : 'Atrás';
  String get nextAction => isEnglish ? 'Next' : 'Siguiente';

  // --- Adapted Routine Generator ---
  String get generateAdaptedRoutineAction =>
      isEnglish ? 'Generate tailored routine' : 'Generar rutina adaptada';
  String get generatorTitle =>
      isEnglish ? 'Tailored routine generator' : 'Generador de rutinas';
  String get generatorSubtitle => isEnglish
      ? 'Build editable routines matched to your schedule, level, and equipment.'
      : 'Crea rutinas editables adaptadas a tus días, tiempo y material disponible.';
  String get generatorDaysLabel =>
      isEnglish ? 'Days per week' : 'Días a la semana';
  String get generatorSessionTimeLabel =>
      isEnglish ? 'Time per session' : 'Tiempo por sesión';
  String generatorMinutesOption(int minutes) => '$minutes min';
  String get generatorExperienceLabel =>
      isEnglish ? 'Training experience' : 'Experiencia';
  String get generatorExpLt6m => isEnglish ? '< 6 months' : '< 6 meses';
  String get generatorExp6to24m =>
      isEnglish ? '6–24 months' : '6–24 meses';
  String get generatorExpGt2y => isEnglish ? '> 2 years' : '> 2 años';
  String get generatorEquipmentLabel =>
      isEnglish ? 'Available equipment' : 'Equipamiento disponible';
  String get generatorEquipBodyweight =>
      isEnglish ? 'Bodyweight' : 'Peso corporal';
  String get generatorEquipDumbbells => isEnglish ? 'Dumbbells' : 'Mancuernas';
  String get generatorEquipBarbell => isEnglish ? 'Barbell' : 'Barra';
  String get generatorEquipMachines =>
      isEnglish ? 'Machines & cables' : 'Máquinas y poleas';
  String get generatorEquipBandsKb =>
      isEnglish ? 'Bands / Kettlebell' : 'Bandas / Kettlebell';
  String get generatorPresetFullGym =>
      isEnglish ? 'Full gym' : 'Gimnasio completo';
  String get generatorPresetHome => isEnglish ? 'Home basic' : 'Casa básico';
  String get generatorPreviewHeader =>
      isEnglish ? 'Generated plan preview' : 'Vista previa del plan';
  String generatorRoutineSummary(int exercises, int sets, int minutes) =>
      isEnglish
      ? '$exercises exercises · $sets sets · ~$minutes min'
      : '$exercises ejercicios · $sets series · ~$minutes min';
  String get generatorSaveRoutinesAction =>
      isEnglish ? 'Save to My Routines' : 'Guardar en mis rutinas';
  String generatorSavedBanner(int count) => isEnglish
      ? '$count editable ${count == 1 ? 'routine' : 'routines'} added to your list.'
      : '${count == 1 ? '1 rutina editable añadida' : '$count rutinas editables añadidas'} a tu lista.';
}
