import 'package:clock/clock.dart';

import '../formatting/app_number_format.dart';
import '../nutrition/nutrition_recommendations.dart';

extension IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) {
      return iterator.current;
    }
    return null;
  }
}

enum AuthMode { signedOut, pendingVerification, signedIn }

enum Sex { male, female, other }

enum FitnessGoal { bulk, fatLoss, maintenance, recomposition, bikini }

enum GoalPace { gentle, moderate, aggressive }

enum TrainingLevel { beginner, intermediate, advanced }

enum ActivityLevel { sedentary, light, moderate, high, athlete }

enum MuscleGroup {
  chest,
  back,
  shoulders,
  legs,
  biceps,
  triceps,
  core,
  calves,
  arms,
  fullBody,
}

enum ExerciseType { strength, machine, bodyweight, cardio, mobility }

enum ExerciseCatalogLanguage { spanish, english }

enum HabitKind {
  creatine,
  water,
  sleep,
  meals,
  steps,
  training,
  protein,
  weightCheck,
}

enum MealType { breakfast, lunch, dinner, snacks, extra }

enum WorkoutPrivacy { privateOnly, friends, public }

enum FoodScoringMode { normal, fitness }

enum WeightUnit { kg, lbs }

enum DistanceUnit { km, mi }

extension WeightUnitX on WeightUnit {
  static const double _lbsPerKg = 2.2046226218;

  String get symbol => this == WeightUnit.lbs ? 'lbs' : 'kg';

  double fromKg(double kg) =>
      this == WeightUnit.lbs ? kg * _lbsPerKg : kg;

  double toKg(double value) =>
      this == WeightUnit.lbs ? value / _lbsPerKg : value;
}

extension DistanceUnitX on DistanceUnit {
  static const double _milesPerKm = 0.6213711922;

  String get symbol => this == DistanceUnit.mi ? 'mi' : 'km';

  String get heightSymbol => this == DistanceUnit.mi ? 'in' : 'cm';

  double fromKm(double km) =>
      this == DistanceUnit.mi ? km * _milesPerKm : km;

  double toKm(double value) =>
      this == DistanceUnit.mi ? value / _milesPerKm : value;
}

extension SexLabel on Sex {
  String get label {
    return switch (this) {
      Sex.male => 'Hombre',
      Sex.female => 'Mujer',
      Sex.other => 'Otro',
    };
  }
}

extension FitnessGoalLabel on FitnessGoal {
  String get label {
    return switch (this) {
      FitnessGoal.bulk => 'Volumen',
      FitnessGoal.fatLoss => 'Pérdida de grasa',
      FitnessGoal.maintenance => 'Mantenimiento',
      FitnessGoal.recomposition => 'Recomposición',
      FitnessGoal.bikini => 'Operación bikini',
    };
  }

  String get guidance {
    return switch (this) {
      FitnessGoal.bulk => 'Sube cargas con calma y prioriza comer suficiente.',
      FitnessGoal.fatLoss => 'Mantén el déficit y protege tu fuerza.',
      FitnessGoal.maintenance => 'Consistencia, técnica y energía estable.',
      FitnessGoal.recomposition => 'Proteína alta, progresión y paciencia.',
      FitnessGoal.bikini => 'Déficit moderado, pasos y adherencia diaria.',
    };
  }
}

extension GoalPaceLabel on GoalPace {
  String get label {
    return switch (this) {
      GoalPace.gentle => 'Suave',
      GoalPace.moderate => 'Moderado',
      GoalPace.aggressive => 'Exigente',
    };
  }
}

extension TrainingLevelLabel on TrainingLevel {
  String get label {
    return switch (this) {
      TrainingLevel.beginner => 'Principiante',
      TrainingLevel.intermediate => 'Intermedio',
      TrainingLevel.advanced => 'Avanzado',
    };
  }
}

extension ActivityLevelLabel on ActivityLevel {
  String get label {
    return switch (this) {
      ActivityLevel.sedentary => 'Sedentario',
      ActivityLevel.light => 'Actividad ligera',
      ActivityLevel.moderate => 'Actividad moderada',
      ActivityLevel.high => 'Actividad alta',
      ActivityLevel.athlete => 'Muy activo',
    };
  }

  double get factor {
    return switch (this) {
      ActivityLevel.sedentary => 1.2,
      ActivityLevel.light => 1.375,
      ActivityLevel.moderate => 1.55,
      ActivityLevel.high => 1.725,
      ActivityLevel.athlete => 1.9,
    };
  }
}

extension MuscleGroupLabel on MuscleGroup {
  String get label {
    return switch (this) {
      MuscleGroup.chest => 'Pectorales',
      MuscleGroup.back => 'Espalda',
      MuscleGroup.shoulders => 'Hombros',
      MuscleGroup.legs => 'Piernas',
      MuscleGroup.biceps => 'Bíceps',
      MuscleGroup.triceps => 'Tríceps',
      MuscleGroup.core => 'Abdomen',
      MuscleGroup.calves => 'Gemelos',
      MuscleGroup.arms => 'Brazos',
      MuscleGroup.fullBody => 'Full body',
    };
  }
}

extension ExerciseTypeLabel on ExerciseType {
  String get label {
    return switch (this) {
      ExerciseType.strength => 'Fuerza',
      ExerciseType.machine => 'Máquina',
      ExerciseType.bodyweight => 'Peso corporal',
      ExerciseType.cardio => 'Cardio',
      ExerciseType.mobility => 'Movilidad',
    };
  }
}

extension ExerciseCatalogLanguageLabel on ExerciseCatalogLanguage {
  String get code {
    return switch (this) {
      ExerciseCatalogLanguage.spanish => 'es',
      ExerciseCatalogLanguage.english => 'en',
    };
  }

  String get label {
    return switch (this) {
      ExerciseCatalogLanguage.spanish => 'Español',
      ExerciseCatalogLanguage.english => 'English',
    };
  }
}

extension HabitKindLabel on HabitKind {
  String get label {
    return switch (this) {
      HabitKind.creatine => 'Creatina',
      HabitKind.water => 'Agua',
      HabitKind.sleep => 'Dormir',
      HabitKind.meals => 'Comidas',
      HabitKind.steps => 'Pasos',
      HabitKind.training => 'Entrenar',
      HabitKind.protein => 'Proteína',
      HabitKind.weightCheck => 'Registrar peso',
    };
  }
}

extension MealTypeLabel on MealType {
  String get label {
    return switch (this) {
      MealType.breakfast => 'Desayuno',
      MealType.lunch => 'Comida',
      MealType.dinner => 'Cena',
      MealType.snacks => 'Merienda',
      MealType.extra => 'Extras / Picoteo',
    };
  }

  String get shortLabel {
    return switch (this) {
      MealType.breakfast => 'Desayuno',
      MealType.lunch => 'Comida',
      MealType.dinner => 'Cena',
      MealType.snacks => 'Merienda',
      MealType.extra => 'Extras',
    };
  }

  static const inDayOrder = [
    MealType.breakfast,
    MealType.lunch,
    MealType.snacks,
    MealType.dinner,
    MealType.extra,
  ];
}

extension WorkoutPrivacyLabel on WorkoutPrivacy {
  String get label {
    return switch (this) {
      WorkoutPrivacy.privateOnly => 'Privado',
      WorkoutPrivacy.friends => 'Amigos',
      WorkoutPrivacy.public => 'Público',
    };
  }
}

String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

T enumFromName<T extends Enum>(List<T> values, Object? name, T fallback) {
  if (name == null) {
    return fallback;
  }
  return values.firstWhere(
    (value) => value.name == name.toString(),
    orElse: () => fallback,
  );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.username,
    required this.bio,
    required this.photoUrl,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    this.goalPace = GoalPace.moderate,
    required this.level,
    required this.activityLevel,
    required this.trainingDaysPerWeek,
    required this.trainingTime,
    required this.isPrivate,
    required this.onboardingCompleted,
    this.exerciseLanguage = ExerciseCatalogLanguage.spanish,
    this.weightUnit = WeightUnit.kg,
    this.distanceUnit = DistanceUnit.km,
    this.updatedAt,
  });

  final String id;
  final String email;
  final String displayName;
  final String username;
  final String bio;
  final String photoUrl;
  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final GoalPace goalPace;
  final TrainingLevel level;
  final ActivityLevel activityLevel;
  final int trainingDaysPerWeek;
  final String trainingTime;
  final bool isPrivate;
  final bool onboardingCompleted;
  final ExerciseCatalogLanguage exerciseLanguage;
  final WeightUnit weightUnit;
  final DistanceUnit distanceUnit;
  final DateTime? updatedAt;

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
    String? username,
    String? bio,
    String? photoUrl,
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    FitnessGoal? goal,
    GoalPace? goalPace,
    TrainingLevel? level,
    ActivityLevel? activityLevel,
    int? trainingDaysPerWeek,
    String? trainingTime,
    bool? isPrivate,
    bool? onboardingCompleted,
    ExerciseCatalogLanguage? exerciseLanguage,
    WeightUnit? weightUnit,
    DistanceUnit? distanceUnit,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goal: goal ?? this.goal,
      goalPace: goalPace ?? this.goalPace,
      level: level ?? this.level,
      activityLevel: activityLevel ?? this.activityLevel,
      trainingDaysPerWeek: trainingDaysPerWeek ?? this.trainingDaysPerWeek,
      trainingTime: trainingTime ?? this.trainingTime,
      isPrivate: isPrivate ?? this.isPrivate,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      exerciseLanguage: exerciseLanguage ?? this.exerciseLanguage,
      weightUnit: weightUnit ?? this.weightUnit,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'username': username,
      'bio': bio,
      'photoUrl': photoUrl,
      'sex': sex.name,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'goal': goal.name,
      'goalPace': goalPace.name,
      'level': level.name,
      'activityLevel': activityLevel.name,
      'trainingDaysPerWeek': trainingDaysPerWeek,
      'trainingTime': trainingTime,
      'isPrivate': isPrivate,
      'onboardingCompleted': onboardingCompleted,
      'exerciseLanguage': exerciseLanguage.name,
      'weightUnit': weightUnit.name,
      'distanceUnit': distanceUnit.name,
      if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? 'local-user',
      email: json['email']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? 'Atleta',
      username: json['username']?.toString() ?? 'atleta',
      bio: json['bio']?.toString() ?? '',
      photoUrl: json['photoUrl']?.toString() ?? '',
      sex: enumFromName(Sex.values, json['sex'], Sex.other),
      age: (json['age'] as num?)?.toInt() ?? 28,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 175,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 75,
      goal: enumFromName(
        FitnessGoal.values,
        json['goal'],
        FitnessGoal.recomposition,
      ),
      goalPace: enumFromName(
        GoalPace.values,
        json['goalPace'],
        GoalPace.moderate,
      ),
      level: enumFromName(
        TrainingLevel.values,
        json['level'],
        TrainingLevel.intermediate,
      ),
      activityLevel: enumFromName(
        ActivityLevel.values,
        json['activityLevel'],
        ActivityLevel.moderate,
      ),
      trainingDaysPerWeek: (json['trainingDaysPerWeek'] as num?)?.toInt() ?? 4,
      trainingTime: json['trainingTime']?.toString() ?? '18:30',
      isPrivate: json['isPrivate'] as bool? ?? true,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      exerciseLanguage: enumFromName(
        ExerciseCatalogLanguage.values,
        json['exerciseLanguage'],
        ExerciseCatalogLanguage.spanish,
      ),
      weightUnit: enumFromName(
        WeightUnit.values,
        json['weightUnit'],
        WeightUnit.kg,
      ),
      distanceUnit: enumFromName(
        DistanceUnit.values,
        json['distanceUnit'],
        DistanceUnit.km,
      ),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    this.nameTranslations = const {},
    this.searchAliases = const [],
    required this.muscleGroup,
    required this.type,
    required this.description,
    this.equipment = '',
    this.difficulty = 'Intermedio',
    this.bodyPart = '',
    this.target = '',
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    required this.instructions,
    this.instructionStepsByLanguage = const {},
    required this.commonMistakes,
    required this.mediaLabel,
    this.imageAsset = 'assets/images/Pepe_flex.png',
    this.imageUrl = '',
    this.animationUrl = '',
    this.attribution = '',
    this.animationFrames = const [],
  });

  final String id;
  final String name;
  final Map<String, String> nameTranslations;
  final List<String> searchAliases;
  final MuscleGroup muscleGroup;
  final ExerciseType type;
  final String description;
  final String equipment;
  final String difficulty;
  final String bodyPart;
  final String target;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final Map<String, List<String>> instructionStepsByLanguage;
  final List<String> commonMistakes;
  final String mediaLabel;
  final String imageAsset;
  final String imageUrl;
  final String animationUrl;
  final String attribution;
  final List<String> animationFrames;

  List<String> instructionsForLanguage(String? languageCode) {
    final normalized = _normalizeLanguageCode(languageCode);
    final direct = instructionStepsByLanguage[normalized];
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }

    for (final fallback in _instructionLanguageFallbacks(normalized)) {
      final candidate = instructionStepsByLanguage[fallback];
      if (candidate != null && candidate.isNotEmpty) {
        return candidate;
      }
    }

    return instructions;
  }

  List<String> get availableInstructionLanguages {
    final languages = instructionStepsByLanguage.entries
        .where((entry) => entry.value.isNotEmpty)
        .map((entry) => entry.key)
        .toList()
      ..sort();
    return languages;
  }

  String nameForLanguage(String? languageCode) {
    final normalized = _normalizeLanguageCode(languageCode);
    return nameTranslations[normalized] ?? nameTranslations['en'] ?? name;
  }

  String descriptionForLanguage(String? languageCode) {
    final normalized = _normalizeLanguageCode(languageCode);
    final steps = instructionsForLanguage(normalized);
    final isGeneric = description.trim().isEmpty ||
        description.startsWith('Ejercicio de ');
    if ((normalized == 'en' || isGeneric) && steps.isNotEmpty) {
      return steps.take(2).join(' ');
    }
    return description;
  }

  List<String> searchTermsForLanguage(String? languageCode) {
    return {
      name,
      nameForLanguage(languageCode),
      ...nameTranslations.values,
      ...searchAliases,
    }.where((term) => term.trim().isNotEmpty).toList();
  }

  bool get hasRemoteImage => imageUrl.trim().isNotEmpty;

  bool get hasRemoteAnimation => animationUrl.trim().isNotEmpty;

  /// True for bodyweight exercises where external load (`kg`) is hidden by
  /// default unless optional ballast is enabled during the workout.
  bool get isBodyweight {
    if (type == ExerciseType.bodyweight) return true;
    final eq = equipment.trim().toLowerCase();
    return eq.contains('peso corporal') ||
        eq.contains('bodyweight') ||
        eq.contains('body weight') ||
        eq.contains('sin equipo') ||
        eq == 'none' ||
        eq == 'ninguno';
  }

  static const String mediaBaseUrl =
      'https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/';

  static String resolveMediaUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('assets/')) {
      return trimmed;
    }
    return '$mediaBaseUrl$trimmed';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nameTranslations': nameTranslations,
      'searchAliases': searchAliases,
      'muscleGroup': muscleGroup.name,
      'type': type.name,
      'description': description,
      'equipment': equipment,
      'difficulty': difficulty,
      'bodyPart': bodyPart,
      'target': target,
      'primaryMuscles': primaryMuscles,
      'secondaryMuscles': secondaryMuscles,
      'instructions': instructions,
      'instructionStepsByLanguage': instructionStepsByLanguage,
      'commonMistakes': commonMistakes,
      'mediaLabel': mediaLabel,
      'imageAsset': imageAsset,
      'imageUrl': imageUrl,
      'animationUrl': animationUrl,
      'attribution': attribution,
      'animationFrames': animationFrames,
    };
  }

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final legacyInstructions = _stringListFromDynamic(json['instructions']);
    final instructionStepsByLanguage = _parseInstructionStepsByLanguage(
      json['instructionStepsByLanguage'] ?? json['instruction_steps'],
    );
    final defaultInstructions = legacyInstructions.isNotEmpty
        ? legacyInstructions
        : _pickBestInstructionSet(
            instructionStepsByLanguage,
            preferredLanguage: 'es',
          );

    return Exercise(
      id: json['id'].toString(),
      name: json['name'].toString(),
      nameTranslations: _parseStringMap(json['nameTranslations']),
      searchAliases: _stringListFromDynamic(json['searchAliases']),
      muscleGroup: enumFromName(
        MuscleGroup.values,
        json['muscleGroup'],
        MuscleGroup.fullBody,
      ),
      type: enumFromName(
        ExerciseType.values,
        json['type'],
        ExerciseType.strength,
      ),
      description: json['description']?.toString() ?? '',
      equipment: json['equipment']?.toString() ?? '',
      difficulty: json['difficulty']?.toString() ?? 'Intermedio',
      bodyPart: json['bodyPart']?.toString() ?? json['body_part']?.toString() ?? '',
      target: json['target']?.toString() ?? '',
      primaryMuscles: _stringListFromDynamic(
        json['primaryMuscles'] ?? json['primary_muscles'],
      ),
      secondaryMuscles: _stringListFromDynamic(
        json['secondaryMuscles'] ?? json['secondary_muscles'],
      ),
      instructions: defaultInstructions,
      instructionStepsByLanguage: instructionStepsByLanguage,
      commonMistakes: _stringListFromDynamic(json['commonMistakes']),
      mediaLabel: json['mediaLabel']?.toString() ?? 'Pepe técnica',
      imageAsset:
          json['imageAsset']?.toString() ?? 'assets/images/Pepe_flex.png',
      imageUrl: resolveMediaUrl(
        json['imageUrl']?.toString() ?? json['image']?.toString() ?? '',
      ),
      animationUrl: resolveMediaUrl(
        json['animationUrl']?.toString() ?? json['gif_url']?.toString() ?? '',
      ),
      attribution: json['attribution']?.toString() ?? '',
      animationFrames: (json['animationFrames'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class RoutineExercise {
  const RoutineExercise({
    required this.id,
    required this.exerciseId,
    required this.order,
    required this.warmupSets,
    required this.workingSets,
    required this.targetReps,
    int? targetRepsMin,
    int? targetRepsMax,
    required this.restSeconds,
    required this.notes,
  })  : targetRepsMin = targetRepsMin ?? targetReps,
        targetRepsMax = targetRepsMax ?? targetReps;

  final String id;
  final String exerciseId;
  final int order;
  final int warmupSets;
  final int workingSets;
  final int targetReps;
  final int targetRepsMin;
  final int targetRepsMax;
  final int restSeconds;
  final String notes;

  bool get hasRepRange => targetRepsMin != targetRepsMax;

  String get targetRepsLabel {
    if (hasRepRange) {
      return '$targetRepsMin-$targetRepsMax';
    }
    return '$targetRepsMax';
  }

  RoutineExercise copyWith({
    String? id,
    String? exerciseId,
    int? order,
    int? warmupSets,
    int? workingSets,
    int? targetReps,
    int? targetRepsMin,
    int? targetRepsMax,
    int? restSeconds,
    String? notes,
  }) {
    final nextTarget = targetReps ?? this.targetReps;
    return RoutineExercise(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      order: order ?? this.order,
      warmupSets: warmupSets ?? this.warmupSets,
      workingSets: workingSets ?? this.workingSets,
      targetReps: nextTarget,
      targetRepsMin:
          targetRepsMin ?? (targetReps != null ? nextTarget : this.targetRepsMin),
      targetRepsMax:
          targetRepsMax ?? (targetReps != null ? nextTarget : this.targetRepsMax),
      restSeconds: restSeconds ?? this.restSeconds,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exerciseId': exerciseId,
      'order': order,
      'warmupSets': warmupSets,
      'workingSets': workingSets,
      'targetReps': targetReps,
      'targetRepsMin': targetRepsMin,
      'targetRepsMax': targetRepsMax,
      'restSeconds': restSeconds,
      'notes': notes,
    };
  }

  factory RoutineExercise.fromJson(Map<String, dynamic> json) {
    return RoutineExercise(
      id: json['id']?.toString() ?? '',
      exerciseId: json['exerciseId']?.toString() ?? '',
      order: (json['order'] as num?)?.toInt() ?? 0,
      warmupSets: (json['warmupSets'] as num?)?.toInt() ?? 0,
      workingSets: (json['workingSets'] as num?)?.toInt() ?? 3,
      targetReps: (json['targetReps'] as num?)?.toInt() ?? 10,
      targetRepsMin: (json['targetRepsMin'] as num?)?.toInt() ??
          (json['targetReps'] as num?)?.toInt() ??
          10,
      targetRepsMax: (json['targetRepsMax'] as num?)?.toInt() ??
          (json['targetReps'] as num?)?.toInt() ??
          10,
      restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 90,
      notes: json['notes']?.toString() ?? '',
    );
  }
}

class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.notes,
    required this.isTemplate,
    required this.exercises,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String notes;
  final bool isTemplate;
  final List<RoutineExercise> exercises;
  final DateTime updatedAt;

  int get totalSets {
    return exercises.fold<int>(
      0,
      (sum, item) => sum + item.warmupSets + item.workingSets,
    );
  }

  Routine copyWith({
    String? id,
    String? name,
    String? notes,
    bool? isTemplate,
    List<RoutineExercise>? exercises,
    DateTime? updatedAt,
  }) {
    return Routine(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      isTemplate: isTemplate ?? this.isTemplate,
      exercises: exercises ?? this.exercises,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'notes': notes,
      'isTemplate': isTemplate,
      'exercises': exercises.map((item) => item.toJson()).toList(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Routine.fromJson(Map<String, dynamic> json) {
    return Routine(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Rutina',
      notes: json['notes']?.toString() ?? '',
      isTemplate: json['isTemplate'] as bool? ?? false,
      exercises: (json['exercises'] as List? ?? const [])
          .map((item) => RoutineExercise.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class WorkoutSetEntry {
  const WorkoutSetEntry({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.isWarmup,
    required this.weightKg,
    required this.reps,
    required this.restSeconds,
    required this.completed,
    required this.completedAt,
    this.durationSeconds = 0,
    this.distanceKm = 0.0,
  });

  final String id;
  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final bool isWarmup;
  final double weightKg;
  final int reps;
  final int restSeconds;
  final bool completed;
  final DateTime? completedAt;
  final int durationSeconds;
  final double distanceKm;

  /// Completed-set volume is the recorded external load multiplied by reps.
  ///
  /// Warmups count toward total volume, but body mass is never inferred for
  /// bodyweight movements and unilateral reps are used as entered.
  double get volume => calculateSetVolumeKg(
        weightKg: weightKg,
        reps: reps,
        completed: completed,
      );

  WorkoutSetEntry copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    int? setNumber,
    bool? isWarmup,
    double? weightKg,
    int? reps,
    int? restSeconds,
    bool? completed,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    int? durationSeconds,
    double? distanceKm,
  }) {
    return WorkoutSetEntry(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      setNumber: setNumber ?? this.setNumber,
      isWarmup: isWarmup ?? this.isWarmup,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      restSeconds: restSeconds ?? this.restSeconds,
      completed: completed ?? this.completed,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'setNumber': setNumber,
      'isWarmup': isWarmup,
      'weightKg': weightKg,
      'reps': reps,
      'restSeconds': restSeconds,
      'completed': completed,
      'completedAt': completedAt?.toIso8601String(),
      if (durationSeconds > 0) 'durationSeconds': durationSeconds,
      if (distanceKm > 0) 'distanceKm': distanceKm,
    };
  }

  factory WorkoutSetEntry.fromJson(Map<String, dynamic> json) {
    return WorkoutSetEntry(
      id: json['id']?.toString() ?? '',
      exerciseId: json['exerciseId']?.toString() ?? '',
      exerciseName: json['exerciseName']?.toString() ?? '',
      setNumber: (json['setNumber'] as num?)?.toInt() ?? 1,
      isWarmup: json['isWarmup'] as bool? ?? false,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
      reps: (json['reps'] as num?)?.toInt() ?? 0,
      restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 90,
      completed: json['completed'] as bool? ?? false,
      completedAt:
          DateTime.tryParse(json['completedAt']?.toString() ?? '')?.toLocal(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

double calculateSetVolumeKg({
  required double weightKg,
  required int reps,
  required bool completed,
}) {
  if (!completed || reps <= 0 || !weightKg.isFinite || weightKg <= 0) {
    return 0;
  }
  return weightKg * reps;
}

/// Target repetition range for an exercise inside an active or completed
/// [WorkoutSession].
class WorkoutRepRange {
  const WorkoutRepRange({
    required this.min,
    required this.max,
  });

  final int min;
  final int max;

  bool get isRange => min != max;

  String get label => isRange ? '$min–$max' : '$max';

  Map<String, dynamic> toJson() => {
        'min': min,
        'max': max,
      };

  factory WorkoutRepRange.fromJson(Map<String, dynamic> json) {
    final minVal = ((json['min'] as num?)?.toInt() ?? 8).clamp(1, 100);
    final maxVal =
        ((json['max'] as num?)?.toInt() ?? minVal).clamp(minVal, 100);
    return WorkoutRepRange(min: minVal, max: maxVal);
  }
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.routineId,
    required this.routineName,
    required this.startedAt,
    required this.completedAt,
    required this.sets,
    required this.notes,
    this.photoPath = '',
    this.comment = '',
    this.privacy = WorkoutPrivacy.privateOnly,
    this.personalRecords = const [],
    this.exerciseRepRanges = const {},
    this.weightedExerciseIds = const [],
  });

  final String id;
  final String routineId;
  final String routineName;
  final DateTime startedAt;
  final DateTime? completedAt;
  final List<WorkoutSetEntry> sets;
  final String notes;
  final String photoPath;
  final String comment;
  final WorkoutPrivacy privacy;
  final List<PersonalRecord> personalRecords;
  final Map<String, WorkoutRepRange> exerciseRepRanges;
  final List<String> weightedExerciseIds;

  bool get isCompleted => completedAt != null;

  int get completedSets => sets.where((set) => set.completed).length;

  int get totalSets => sets.length;

  int get completedWorkingSets =>
      sets.where((set) => !set.isWarmup && set.completed).length;

  int get totalWorkingSets => sets.where((set) => !set.isWarmup).length;

  int get completedWarmupSets =>
      sets.where((set) => set.isWarmup && set.completed).length;

  int get totalWarmupSets => sets.where((set) => set.isWarmup).length;

  double get progress => totalSets == 0 ? 0 : completedSets / totalSets;

  double get effectiveProgress =>
      totalWorkingSets == 0 ? progress : completedWorkingSets / totalWorkingSets;

  double get totalVolume {
    return sets.fold<double>(0, (sum, set) => sum + set.volume);
  }

  Duration get elapsed {
    return (completedAt ?? DateTime.now()).difference(startedAt);
  }

  WorkoutSession copyWith({
    String? id,
    String? routineId,
    String? routineName,
    DateTime? startedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<WorkoutSetEntry>? sets,
    String? notes,
    String? photoPath,
    String? comment,
    WorkoutPrivacy? privacy,
    List<PersonalRecord>? personalRecords,
    Map<String, WorkoutRepRange>? exerciseRepRanges,
    List<String>? weightedExerciseIds,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      routineId: routineId ?? this.routineId,
      routineName: routineName ?? this.routineName,
      startedAt: startedAt ?? this.startedAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      sets: sets ?? this.sets,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      comment: comment ?? this.comment,
      privacy: privacy ?? this.privacy,
      personalRecords: personalRecords ?? this.personalRecords,
      exerciseRepRanges: exerciseRepRanges ?? this.exerciseRepRanges,
      weightedExerciseIds: weightedExerciseIds ?? this.weightedExerciseIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'routineId': routineId,
      'routineName': routineName,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'sets': sets.map((set) => set.toJson()).toList(),
      'notes': notes,
      'photoPath': photoPath,
      'comment': comment,
      'privacy': privacy.name,
      'personalRecords': personalRecords.map((item) => item.toJson()).toList(),
      'exerciseRepRanges': exerciseRepRanges.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'weightedExerciseIds': weightedExerciseIds,
    };
  }

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final rawRanges = json['exerciseRepRanges'];
    final parsedRanges = <String, WorkoutRepRange>{};
    if (rawRanges is Map) {
      rawRanges.forEach((key, value) {
        if (value is Map) {
          parsedRanges[key.toString()] =
              WorkoutRepRange.fromJson(Map<String, dynamic>.from(value));
        }
      });
    }
    return WorkoutSession(
      id: json['id']?.toString() ?? '',
      routineId: json['routineId']?.toString() ?? '',
      routineName: json['routineName']?.toString() ?? 'Entrenamiento',
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
      completedAt:
          DateTime.tryParse(json['completedAt']?.toString() ?? '')?.toLocal(),
      sets: (json['sets'] as List? ?? const [])
          .map((item) => WorkoutSetEntry.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      notes: json['notes']?.toString() ?? '',
      photoPath: json['photoPath']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
      privacy: enumFromName(
        WorkoutPrivacy.values,
        json['privacy'],
        WorkoutPrivacy.privateOnly,
      ),
      personalRecords: (json['personalRecords'] as List? ?? const [])
          .map((item) => PersonalRecord.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      exerciseRepRanges: parsedRanges,
      weightedExerciseIds: (json['weightedExerciseIds'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class PersonalRecord {
  const PersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.type,
    required this.value,
    required this.highlight,
  });

  final String exerciseId;
  final String exerciseName;
  final String type;
  final String value;
  final String highlight;

  Map<String, dynamic> toJson() {
    return {
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'type': type,
      'value': value,
      'highlight': highlight,
    };
  }

  factory PersonalRecord.fromJson(Map<String, dynamic> json) {
    return PersonalRecord(
      exerciseId: json['exerciseId']?.toString() ?? '',
      exerciseName: json['exerciseName']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      highlight: json['highlight']?.toString() ?? '',
    );
  }
}

class FriendProfile {
  const FriendProfile({
    required this.id,
    required this.displayName,
    required this.username,
    required this.bio,
    required this.photoUrl,
    required this.following,
    required this.followsYou,
  });

  final String id;
  final String displayName;
  final String username;
  final String bio;
  final String photoUrl;
  final bool following;
  final bool followsYou;

  FriendProfile copyWith({
    String? id,
    String? displayName,
    String? username,
    String? bio,
    String? photoUrl,
    bool? following,
    bool? followsYou,
  }) {
    return FriendProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      following: following ?? this.following,
      followsYou: followsYou ?? this.followsYou,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'username': username,
      'bio': bio,
      'photoUrl': photoUrl,
      'following': following,
      'followsYou': followsYou,
    };
  }

  factory FriendProfile.fromJson(Map<String, dynamic> json) {
    return FriendProfile(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      bio: json['bio']?.toString() ?? '',
      photoUrl: json['photoUrl']?.toString() ?? '',
      following: json['following'] as bool? ?? false,
      followsYou: json['followsYou'] as bool? ?? false,
    );
  }
}

class WorkoutSharePost {
  const WorkoutSharePost({
    required this.id,
    required this.workoutSessionId,
    required this.authorId,
    required this.authorName,
    required this.authorUsername,
    required this.authorPhotoUrl,
    required this.routineName,
    required this.createdAt,
    required this.durationSeconds,
    required this.volumeKg,
    required this.personalRecordCount,
    required this.comment,
    required this.photoPath,
    required this.privacy,
  });

  final String id;
  final String workoutSessionId;
  final String authorId;
  final String authorName;
  final String authorUsername;
  final String authorPhotoUrl;
  final String routineName;
  final DateTime createdAt;
  final int durationSeconds;
  final double volumeKg;
  final int personalRecordCount;
  final String comment;
  final String photoPath;
  final WorkoutPrivacy privacy;

  WorkoutSharePost copyWith({
    String? id,
    String? workoutSessionId,
    String? authorId,
    String? authorName,
    String? authorUsername,
    String? authorPhotoUrl,
    String? routineName,
    DateTime? createdAt,
    int? durationSeconds,
    double? volumeKg,
    int? personalRecordCount,
    String? comment,
    String? photoPath,
    WorkoutPrivacy? privacy,
  }) {
    return WorkoutSharePost(
      id: id ?? this.id,
      workoutSessionId: workoutSessionId ?? this.workoutSessionId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorUsername: authorUsername ?? this.authorUsername,
      authorPhotoUrl: authorPhotoUrl ?? this.authorPhotoUrl,
      routineName: routineName ?? this.routineName,
      createdAt: createdAt ?? this.createdAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      volumeKg: volumeKg ?? this.volumeKg,
      personalRecordCount: personalRecordCount ?? this.personalRecordCount,
      comment: comment ?? this.comment,
      photoPath: photoPath ?? this.photoPath,
      privacy: privacy ?? this.privacy,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'workoutSessionId': workoutSessionId,
      'authorId': authorId,
      'authorName': authorName,
      'authorUsername': authorUsername,
      'authorPhotoUrl': authorPhotoUrl,
      'routineName': routineName,
      'createdAt': createdAt.toIso8601String(),
      'durationSeconds': durationSeconds,
      'volumeKg': volumeKg,
      'personalRecordCount': personalRecordCount,
      'comment': comment,
      'photoPath': photoPath,
      'privacy': privacy.name,
    };
  }

  factory WorkoutSharePost.fromJson(Map<String, dynamic> json) {
    return WorkoutSharePost(
      id: json['id']?.toString() ?? '',
      workoutSessionId: json['workoutSessionId']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? '',
      authorUsername: json['authorUsername']?.toString() ?? '',
      authorPhotoUrl: json['authorPhotoUrl']?.toString() ?? '',
      routineName: json['routineName']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      volumeKg: (json['volumeKg'] as num?)?.toDouble() ?? 0,
      personalRecordCount: (json['personalRecordCount'] as num?)?.toInt() ?? 0,
      comment: json['comment']?.toString() ?? '',
      photoPath: json['photoPath']?.toString() ?? '',
      privacy: enumFromName(
        WorkoutPrivacy.values,
        json['privacy'],
        WorkoutPrivacy.privateOnly,
      ),
    );
  }
}

class FitnessHabit {
  const FitnessHabit({
    required this.kind,
    required this.title,
    required this.target,
    required this.unit,
    required this.weekly,
    required this.enabled,
    required this.remindersEnabled,
    required this.reminderTime,
    this.reminderDays = const [1, 2, 3, 4, 5, 6, 7],
    this.reminderMessage = '',
  });

  final HabitKind kind;
  final String title;
  final int target;
  final String unit;
  final bool weekly;
  final bool enabled;
  final bool remindersEnabled;
  final String reminderTime;
  final List<int> reminderDays;
  final String reminderMessage;

  FitnessHabit copyWith({
    HabitKind? kind,
    String? title,
    int? target,
    String? unit,
    bool? weekly,
    bool? enabled,
    bool? remindersEnabled,
    String? reminderTime,
    List<int>? reminderDays,
    String? reminderMessage,
  }) {
    return FitnessHabit(
      kind: kind ?? this.kind,
      title: title ?? this.title,
      target: target ?? this.target,
      unit: unit ?? this.unit,
      weekly: weekly ?? this.weekly,
      enabled: enabled ?? this.enabled,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderDays: reminderDays ?? this.reminderDays,
      reminderMessage: reminderMessage ?? this.reminderMessage,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kind': kind.name,
      'title': title,
      'target': target,
      'unit': unit,
      'weekly': weekly,
      'enabled': enabled,
      'remindersEnabled': remindersEnabled,
      'reminderTime': reminderTime,
      'reminderDays': reminderDays,
      'reminderMessage': reminderMessage,
    };
  }

  factory FitnessHabit.fromJson(Map<String, dynamic> json) {
    return FitnessHabit(
      kind: enumFromName(HabitKind.values, json['kind'], HabitKind.water),
      title: json['title']?.toString() ?? 'Hábito',
      target: (json['target'] as num?)?.toInt() ?? 1,
      unit: json['unit']?.toString() ?? 'check',
      weekly: json['weekly'] as bool? ?? false,
      enabled: json['enabled'] as bool? ?? true,
      remindersEnabled: json['remindersEnabled'] as bool? ?? false,
      reminderTime: json['reminderTime']?.toString() ?? '09:00',
      reminderDays: (json['reminderDays'] as List? ?? const [1, 2, 3, 4, 5, 6, 7])
          .map((item) => (item as num?)?.toInt() ?? 1)
          .where((day) => day >= 1 && day <= 7)
          .toSet()
          .toList()
        ..sort(),
      reminderMessage: json['reminderMessage']?.toString() ?? '',
    );
  }
}

class HabitLog {
  const HabitLog({
    required this.kind,
    required this.day,
    required this.value,
  });

  final HabitKind kind;
  final String day;
  final int value;

  bool completedFor(FitnessHabit habit) => value >= habit.target;

  HabitLog copyWith({HabitKind? kind, String? day, int? value}) {
    return HabitLog(
      kind: kind ?? this.kind,
      day: day ?? this.day,
      value: value ?? this.value,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kind': kind.name,
      'day': day,
      'value': value,
    };
  }

  factory HabitLog.fromJson(Map<String, dynamic> json) {
    return HabitLog(
      kind: enumFromName(HabitKind.values, json['kind'], HabitKind.water),
      day: json['day']?.toString() ?? dateKey(DateTime.now()),
      value: (json['value'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Snapshot of the user inputs used to compute a nutritional goal.
class NutritionAuditInputs {
  const NutritionAuditInputs({
    required this.weightKg,
    required this.heightCm,
    required this.age,
    required this.sex,
    required this.activityLevel,
    required this.trainingDaysPerWeek,
    required this.goal,
    required this.goalPace,
  });

  final double weightKg;
  final double heightCm;
  final int age;
  final Sex sex;
  final ActivityLevel activityLevel;
  final int trainingDaysPerWeek;
  final FitnessGoal goal;
  final GoalPace goalPace;

  Map<String, dynamic> toJson() {
    return {
      'weightKg': weightKg,
      'heightCm': heightCm,
      'age': age,
      'sex': sex.name,
      'activityLevel': activityLevel.name,
      'trainingDaysPerWeek': trainingDaysPerWeek,
      'goal': goal.name,
      'goalPace': goalPace.name,
    };
  }

  factory NutritionAuditInputs.fromJson(Map<String, dynamic> json) {
    return NutritionAuditInputs(
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 75.0,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 175.0,
      age: (json['age'] as num?)?.toInt() ?? 28,
      sex: enumFromName(Sex.values, json['sex'], Sex.other),
      activityLevel: enumFromName(
        ActivityLevel.values,
        json['activityLevel'],
        ActivityLevel.moderate,
      ),
      trainingDaysPerWeek: (json['trainingDaysPerWeek'] as num?)?.toInt() ?? 4,
      goal: enumFromName(
        FitnessGoal.values,
        json['goal'],
        FitnessGoal.maintenance,
      ),
      goalPace: enumFromName(
        GoalPace.values,
        json['goalPace'],
        GoalPace.moderate,
      ),
    );
  }
}

/// Audit metadata attached to a calculated or adjusted [NutritionGoal].
class NutritionAudit {
  const NutritionAudit({
    required this.formula,
    required this.algorithmVersion,
    required this.calculatedAt,
    required this.bmr,
    required this.tdee,
    required this.activityFactor,
    required this.calorieAdjustmentPct,
    required this.bmi,
    required this.usedAdjustedProteinWeight,
    required this.proteinReferenceWeightKg,
    required this.proteinMultiplierGPerKg,
    required this.inputs,
  });

  final String formula;
  final String algorithmVersion;
  final DateTime calculatedAt;
  final double bmr;
  final double tdee;
  final double activityFactor;
  final double calorieAdjustmentPct;
  final double bmi;
  final bool usedAdjustedProteinWeight;
  final double proteinReferenceWeightKg;
  final double proteinMultiplierGPerKg;
  final NutritionAuditInputs inputs;

  Map<String, dynamic> toJson() {
    return {
      'formula': formula,
      'algorithmVersion': algorithmVersion,
      'calculatedAt': calculatedAt.toUtc().toIso8601String(),
      'bmr': bmr,
      'tdee': tdee,
      'activityFactor': activityFactor,
      'calorieAdjustmentPct': calorieAdjustmentPct,
      'bmi': bmi,
      'usedAdjustedProteinWeight': usedAdjustedProteinWeight,
      'proteinReferenceWeightKg': proteinReferenceWeightKg,
      'proteinMultiplierGPerKg': proteinMultiplierGPerKg,
      'inputs': inputs.toJson(),
    };
  }

  factory NutritionAudit.fromJson(Map<String, dynamic> json) {
    return NutritionAudit(
      formula: json['formula']?.toString() ?? 'mifflin_st_jeor',
      algorithmVersion: json['algorithmVersion']?.toString() ?? '2.0.0',
      calculatedAt:
          DateTime.tryParse(json['calculatedAt']?.toString() ?? '') ??
              DateTime.now().toUtc(),
      bmr: (json['bmr'] as num?)?.toDouble() ?? 0,
      tdee: (json['tdee'] as num?)?.toDouble() ?? 0,
      activityFactor: (json['activityFactor'] as num?)?.toDouble() ?? 1.45,
      calorieAdjustmentPct:
          (json['calorieAdjustmentPct'] as num?)?.toDouble() ?? 0.0,
      bmi: (json['bmi'] as num?)?.toDouble() ?? 0.0,
      usedAdjustedProteinWeight:
          json['usedAdjustedProteinWeight'] as bool? ?? false,
      proteinReferenceWeightKg:
          (json['proteinReferenceWeightKg'] as num?)?.toDouble() ?? 75.0,
      proteinMultiplierGPerKg:
          (json['proteinMultiplierGPerKg'] as num?)?.toDouble() ?? 1.8,
      inputs: json['inputs'] is Map
          ? NutritionAuditInputs.fromJson(
              Map<String, dynamic>.from(json['inputs'] as Map),
            )
          : const NutritionAuditInputs(
              weightKg: 75.0,
              heightCm: 175.0,
              age: 28,
              sex: Sex.other,
              activityLevel: ActivityLevel.moderate,
              trainingDaysPerWeek: 4,
              goal: FitnessGoal.maintenance,
              goalPace: GoalPace.moderate,
            ),
    );
  }
}

class NutritionGoal {
  const NutritionGoal({
    required this.calories,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
    this.isCustom = false,
    this.audit,
  });

  final int calories;
  final int proteinG;
  final int fatG;
  final int carbsG;
  final int waterMl;
  final bool isCustom;
  final NutritionAudit? audit;

  NutritionGoal copyWith({
    int? calories,
    int? proteinG,
    int? fatG,
    int? carbsG,
    int? waterMl,
    bool? isCustom,
    NutritionAudit? audit,
    bool clearAudit = false,
  }) {
    return NutritionGoal(
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      waterMl: waterMl ?? this.waterMl,
      isCustom: isCustom ?? this.isCustom,
      audit: clearAudit ? null : audit ?? this.audit,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'calories': calories,
      'proteinG': proteinG,
      'fatG': fatG,
      'carbsG': carbsG,
      'waterMl': waterMl,
      'isCustom': isCustom,
      if (audit != null) 'audit': audit!.toJson(),
    };
  }

  factory NutritionGoal.fromJson(Map<String, dynamic> json) {
    return NutritionGoal(
      calories: (json['calories'] as num?)?.toInt() ?? 2400,
      proteinG: (json['proteinG'] as num?)?.toInt() ?? 150,
      fatG: (json['fatG'] as num?)?.toInt() ?? 70,
      carbsG: (json['carbsG'] as num?)?.toInt() ?? 290,
      waterMl: (json['waterMl'] as num?)?.toInt() ?? 2600,
      isCustom: json['isCustom'] as bool? ?? false,
      audit: json['audit'] is Map
          ? NutritionAudit.fromJson(
              Map<String, dynamic>.from(json['audit'] as Map),
            )
          : null,
    );
  }
}

class BodyMetric {
  const BodyMetric({
    required this.day,
    required this.weightKg,
    this.notes = '',
  });

  final String day;
  final double weightKg;
  final String notes;

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'weightKg': weightKg,
      'notes': notes,
    };
  }

  factory BodyMetric.fromJson(Map<String, dynamic> json) {
    return BodyMetric(
      day: json['day']?.toString() ?? dateKey(DateTime.now()),
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 75,
      notes: json['notes']?.toString() ?? '',
    );
  }
}

class WaterLogEntry {
  const WaterLogEntry({
    required this.day,
    required this.amountMl,
    this.updatedAt,
  });

  final String day;
  final int amountMl;
  final DateTime? updatedAt;

  WaterLogEntry copyWith({
    String? day,
    int? amountMl,
    DateTime? updatedAt,
  }) {
    return WaterLogEntry(
      day: day ?? this.day,
      amountMl: amountMl ?? this.amountMl,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'amountMl': amountMl,
      'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
    };
  }

  factory WaterLogEntry.fromJson(Map<String, dynamic> json) {
    return WaterLogEntry(
      day: json['day']?.toString() ?? dateKey(DateTime.now()),
      amountMl: (json['amountMl'] as num?)?.toInt() ?? 0,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class AppNotificationSettings {
  const AppNotificationSettings({
    this.restTimerEnabled = true,
    this.dailyTrainingReminderEnabled = false,
    this.weeklyWeightReminderEnabled = false,
  });

  final bool restTimerEnabled;
  final bool dailyTrainingReminderEnabled;
  final bool weeklyWeightReminderEnabled;

  AppNotificationSettings copyWith({
    bool? restTimerEnabled,
    bool? dailyTrainingReminderEnabled,
    bool? weeklyWeightReminderEnabled,
  }) {
    return AppNotificationSettings(
      restTimerEnabled: restTimerEnabled ?? this.restTimerEnabled,
      dailyTrainingReminderEnabled:
          dailyTrainingReminderEnabled ?? this.dailyTrainingReminderEnabled,
      weeklyWeightReminderEnabled:
          weeklyWeightReminderEnabled ?? this.weeklyWeightReminderEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restTimerEnabled': restTimerEnabled,
      'dailyTrainingReminderEnabled': dailyTrainingReminderEnabled,
      'weeklyWeightReminderEnabled': weeklyWeightReminderEnabled,
    };
  }

  factory AppNotificationSettings.fromJson(Map<String, dynamic> json) {
    return AppNotificationSettings(
      restTimerEnabled: json['restTimerEnabled'] as bool? ?? true,
      dailyTrainingReminderEnabled:
          json['dailyTrainingReminderEnabled'] as bool? ?? false,
      weeklyWeightReminderEnabled:
          json['weeklyWeightReminderEnabled'] as bool? ?? false,
    );
  }
}

class FoodProduct {
  const FoodProduct({
    required this.id,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.servingQuantityG,
    required this.servingLabel,
    this.sugarsPer100g,
    this.fiberPer100g = 0,
    this.saltPer100g,
    this.sodiumPer100g = 0,
    this.isUserCreated = false,
    this.localFrontImagePath = '',
    this.localNutritionImagePath = '',
    this.novaGroup,
    this.nutriscoreGrade,
    this.nutriscoreScore,
    this.additivesCount = 0,
    this.additiveTags = const [],
    this.categoryTags = const [],
    this.saturatedFatPer100g,
  });

  final String id;
  final String barcode;
  final String name;
  final String brand;
  final String imageUrl;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final double servingQuantityG;
  final String servingLabel;
  final double? sugarsPer100g;
  final double fiberPer100g;
  final double? saltPer100g;
  final double sodiumPer100g;
  final bool isUserCreated;
  final String localFrontImagePath;
  final String localNutritionImagePath;
  // Food quality scoring fields (from Open Food Facts)
  final int? novaGroup;
  final String? nutriscoreGrade;
  final int? nutriscoreScore;
  final int additivesCount;
  final List<String> additiveTags;
  final List<String> categoryTags;
  final double? saturatedFatPer100g;

  bool get hasBarcode => barcode.trim().isNotEmpty;

  bool get hasImage => imageUrl.trim().isNotEmpty;

  FoodProduct copyWith({
    String? id,
    String? barcode,
    String? name,
    String? brand,
    String? imageUrl,
    double? caloriesPer100g,
    double? proteinPer100g,
    double? carbsPer100g,
    double? fatPer100g,
    double? servingQuantityG,
    String? servingLabel,
    double? sugarsPer100g,
    bool clearSugars = false,
    double? fiberPer100g,
    double? saltPer100g,
    bool clearSalt = false,
    double? sodiumPer100g,
    bool? isUserCreated,
    String? localFrontImagePath,
    String? localNutritionImagePath,
    int? novaGroup,
    String? nutriscoreGrade,
    int? nutriscoreScore,
    int? additivesCount,
    List<String>? additiveTags,
    List<String>? categoryTags,
    double? saturatedFatPer100g,
    bool clearSaturatedFat = false,
  }) {
    return FoodProduct(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      imageUrl: imageUrl ?? this.imageUrl,
      caloriesPer100g: caloriesPer100g ?? this.caloriesPer100g,
      proteinPer100g: proteinPer100g ?? this.proteinPer100g,
      carbsPer100g: carbsPer100g ?? this.carbsPer100g,
      fatPer100g: fatPer100g ?? this.fatPer100g,
      servingQuantityG: servingQuantityG ?? this.servingQuantityG,
      servingLabel: servingLabel ?? this.servingLabel,
      sugarsPer100g:
          clearSugars ? null : (sugarsPer100g ?? this.sugarsPer100g),
      fiberPer100g: fiberPer100g ?? this.fiberPer100g,
      saltPer100g: clearSalt ? null : (saltPer100g ?? this.saltPer100g),
      sodiumPer100g: sodiumPer100g ?? this.sodiumPer100g,
      isUserCreated: isUserCreated ?? this.isUserCreated,
      localFrontImagePath: localFrontImagePath ?? this.localFrontImagePath,
      localNutritionImagePath:
          localNutritionImagePath ?? this.localNutritionImagePath,
      novaGroup: novaGroup ?? this.novaGroup,
      nutriscoreGrade: nutriscoreGrade ?? this.nutriscoreGrade,
      nutriscoreScore: nutriscoreScore ?? this.nutriscoreScore,
      additivesCount: additivesCount ?? this.additivesCount,
      additiveTags: additiveTags ?? this.additiveTags,
      categoryTags: categoryTags ?? this.categoryTags,
      saturatedFatPer100g: clearSaturatedFat
          ? null
          : (saturatedFatPer100g ?? this.saturatedFatPer100g),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'barcode': barcode,
      'name': name,
      'brand': brand,
      'imageUrl': imageUrl,
      'caloriesPer100g': caloriesPer100g,
      'proteinPer100g': proteinPer100g,
      'carbsPer100g': carbsPer100g,
      'fatPer100g': fatPer100g,
      'servingQuantityG': servingQuantityG,
      'servingLabel': servingLabel,
      'sugarsPer100g': sugarsPer100g,
      'fiberPer100g': fiberPer100g,
      'saltPer100g': saltPer100g,
      'sodiumPer100g': sodiumPer100g,
      'isUserCreated': isUserCreated,
      'localFrontImagePath': localFrontImagePath,
      'localNutritionImagePath': localNutritionImagePath,
      'novaGroup': novaGroup,
      'nutriscoreGrade': nutriscoreGrade,
      'nutriscoreScore': nutriscoreScore,
      'additivesCount': additivesCount,
      'additiveTags': additiveTags,
      'categoryTags': categoryTags,
      'saturatedFatPer100g': saturatedFatPer100g,
    };
  }

  factory FoodProduct.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw.map((item) => item.toString()).toList();
      }
      return const [];
    }

    return FoodProduct(
      id: json['id']?.toString() ?? '',
      barcode: json['barcode']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Alimento',
      brand: json['brand']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      caloriesPer100g: (json['caloriesPer100g'] as num?)?.toDouble() ?? 0,
      proteinPer100g: (json['proteinPer100g'] as num?)?.toDouble() ?? 0,
      carbsPer100g: (json['carbsPer100g'] as num?)?.toDouble() ?? 0,
      fatPer100g: (json['fatPer100g'] as num?)?.toDouble() ?? 0,
      servingQuantityG: (json['servingQuantityG'] as num?)?.toDouble() ?? 100,
      servingLabel: json['servingLabel']?.toString() ?? '100 g',
      sugarsPer100g: (json['sugarsPer100g'] as num?)?.toDouble(),
      fiberPer100g: (json['fiberPer100g'] as num?)?.toDouble() ?? 0,
      saltPer100g: (json['saltPer100g'] as num?)?.toDouble(),
      sodiumPer100g: (json['sodiumPer100g'] as num?)?.toDouble() ?? 0,
      isUserCreated: json['isUserCreated'] as bool? ?? false,
      localFrontImagePath: json['localFrontImagePath']?.toString() ?? '',
      localNutritionImagePath:
          json['localNutritionImagePath']?.toString() ?? '',
      novaGroup: (json['novaGroup'] as num?)?.toInt(),
      nutriscoreGrade: json['nutriscoreGrade']?.toString(),
      nutriscoreScore: (json['nutriscoreScore'] as num?)?.toInt(),
      additivesCount: (json['additivesCount'] as num?)?.toInt() ?? 0,
      additiveTags: parseStringList(json['additiveTags']),
      categoryTags: parseStringList(json['categoryTags']),
      saturatedFatPer100g:
          (json['saturatedFatPer100g'] as num?)?.toDouble(),
    );
  }
}

class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.product,
    required this.loggedAt,
    required this.mealType,
    required this.quantityGrams,
    required this.servings,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.customMealId,
  });

  final String id;
  final FoodProduct product;
  final DateTime loggedAt;
  final MealType mealType;
  final double quantityGrams;
  final double servings;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? customMealId;

  String get day => dateKey(loggedAt.toLocal());

  FoodLogEntry copyWith({
    String? id,
    FoodProduct? product,
    DateTime? loggedAt,
    MealType? mealType,
    double? quantityGrams,
    double? servings,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    String? customMealId,
  }) {
    return FoodLogEntry(
      id: id ?? this.id,
      product: product ?? this.product,
      loggedAt: loggedAt ?? this.loggedAt,
      mealType: mealType ?? this.mealType,
      quantityGrams: quantityGrams ?? this.quantityGrams,
      servings: servings ?? this.servings,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      customMealId: customMealId ?? this.customMealId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product': product.toJson(),
      'loggedAt': loggedAt.toIso8601String(),
      'mealType': mealType.name,
      'quantityGrams': quantityGrams,
      'servings': servings,
      'calories': calories,
      'proteinG': proteinG,
      'carbsG': carbsG,
      'fatG': fatG,
      'customMealId': customMealId,
    };
  }

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) {
    return FoodLogEntry(
      id: json['id']?.toString() ?? '',
      product: FoodProduct.fromJson(
        Map<String, dynamic>.from(json['product'] as Map? ?? const {}),
      ),
      loggedAt: DateTime.tryParse(json['loggedAt']?.toString() ?? '') ??
          DateTime.now(),
      mealType: json['mealType'] == 'snack'
          ? MealType.snacks
          : enumFromName(
              MealType.values,
              json['mealType'],
              MealType.snacks,
            ),
      quantityGrams: (json['quantityGrams'] as num?)?.toDouble() ?? 0,
      servings: (json['servings'] as num?)?.toDouble() ?? 0,
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
      fatG: (json['fatG'] as num?)?.toDouble() ?? 0,
      customMealId: json['customMealId']?.toString(),
    );
  }
}

class FoodMacroTotals {
  const FoodMacroTotals({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  static const zero = FoodMacroTotals(
    calories: 0,
    proteinG: 0,
    carbsG: 0,
    fatG: 0,
  );
}

/// Returns `true` when logged daily totals satisfy all positive macro goals
/// (`proteinG`, `carbsG`, `fatG`) with at least one logged entry for the day.
bool areDailyMacroTargetsMet({
  required FoodMacroTotals totals,
  required NutritionGoal goal,
  int loggedEntriesCount = 1,
}) {
  if (loggedEntriesCount <= 0) return false;
  final hasMacroTarget =
      goal.proteinG > 0 || goal.carbsG > 0 || goal.fatG > 0;
  if (!hasMacroTarget) return false;
  final proteinMet =
      goal.proteinG <= 0 || totals.proteinG.round() >= goal.proteinG;
  final carbsMet = goal.carbsG <= 0 || totals.carbsG.round() >= goal.carbsG;
  final fatMet = goal.fatG <= 0 || totals.fatG.round() >= goal.fatG;
  return proteinMet && carbsMet && fatMet;
}

class CustomMealIngredient {
  const CustomMealIngredient({
    required this.id,
    required this.name,
    required this.quantityGrams,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String id;
  final String name;
  final double quantityGrams;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantityGrams': quantityGrams,
      'calories': calories,
      'proteinG': proteinG,
      'carbsG': carbsG,
      'fatG': fatG,
    };
  }

  factory CustomMealIngredient.fromJson(Map<String, dynamic> json) {
    return CustomMealIngredient(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Ingrediente',
      quantityGrams: (json['quantityGrams'] as num?)?.toDouble() ?? 0,
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
      fatG: (json['fatG'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CustomMeal {
  const CustomMeal({
    required this.id,
    required this.name,
    this.photoUrl = '',
    this.localPhotoPath = '',
    this.notes = '',
    this.ingredients = const [],
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.createdAt,
    this.isManual = false,
  });

  final String id;
  final String name;
  final String photoUrl;
  final String localPhotoPath;
  final String notes;
  final List<CustomMealIngredient> ingredients;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final DateTime createdAt;
  final bool isManual;

  bool get hasPhoto => localPhotoPath.trim().isNotEmpty || photoUrl.trim().isNotEmpty;

  CustomMeal copyWith({
    String? id,
    String? name,
    String? photoUrl,
    String? localPhotoPath,
    String? notes,
    List<CustomMealIngredient>? ingredients,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    DateTime? createdAt,
    bool? isManual,
  }) {
    return CustomMeal(
      id: id ?? this.id,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      localPhotoPath: localPhotoPath ?? this.localPhotoPath,
      notes: notes ?? this.notes,
      ingredients: ingredients ?? this.ingredients,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      createdAt: createdAt ?? this.createdAt,
      isManual: isManual ?? this.isManual,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'photoUrl': photoUrl,
      'localPhotoPath': localPhotoPath,
      'notes': notes,
      'ingredients': ingredients.map((item) => item.toJson()).toList(),
      'calories': calories,
      'proteinG': proteinG,
      'carbsG': carbsG,
      'fatG': fatG,
      'createdAt': createdAt.toIso8601String(),
      'isManual': isManual,
    };
  }

  factory CustomMeal.fromJson(Map<String, dynamic> json) {
    return CustomMeal(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Comida',
      photoUrl: json['photoUrl']?.toString() ?? '',
      localPhotoPath: json['localPhotoPath']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      ingredients: (json['ingredients'] as List? ?? const [])
          .map((item) => CustomMealIngredient.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
      fatG: (json['fatG'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isManual: json['isManual'] as bool? ?? false,
    );
  }
}

class AppState {
  const AppState({
    required this.bootstrapped,
    required this.authMode,
    required this.profile,
    required this.exercises,
    required this.routines,
    required this.activeSession,
    required this.completedSessions,
    required this.habits,
    required this.habitLogs,
    required this.nutritionGoal,
    required this.bodyMetrics,
    this.waterLogs = const [],
    this.notificationSettings = const AppNotificationSettings(),
    this.foodScoringMode = FoodScoringMode.normal,
    this.deviceLanguage = ExerciseCatalogLanguage.spanish,
    this.weightUnit = WeightUnit.kg,
    this.distanceUnit = DistanceUnit.km,
    required this.foodLogs,
    required this.recentFoods,
    required this.favoriteFoods,
    required this.customFoods,
    required this.customMeals,
    required this.favoriteRecipeIds,
    required this.friends,
    required this.workoutPosts,
    required this.pendingVerificationEmail,
    required this.noticeMessage,
    required this.errorMessage,
    this.isSyncing = false,
    this.lastSyncedAt,
    this.syncError,
    this.dismissedNutritionSuggestionKey,
    this.notificationPermissionPromptCount = 0,
  });

  final bool bootstrapped;
  final AuthMode authMode;
  final UserProfile? profile;
  final List<Exercise> exercises;
  final List<Routine> routines;
  final WorkoutSession? activeSession;
  final List<WorkoutSession> completedSessions;
  final List<FitnessHabit> habits;
  final List<HabitLog> habitLogs;
  final NutritionGoal nutritionGoal;
  final List<BodyMetric> bodyMetrics;
  final List<WaterLogEntry> waterLogs;
  final AppNotificationSettings notificationSettings;
  final FoodScoringMode foodScoringMode;
  final ExerciseCatalogLanguage deviceLanguage;
  final WeightUnit weightUnit;
  final DistanceUnit distanceUnit;
  final List<FoodLogEntry> foodLogs;
  final List<FoodProduct> recentFoods;
  final List<FoodProduct> favoriteFoods;
  final List<FoodProduct> customFoods;
  final List<CustomMeal> customMeals;
  final List<String> favoriteRecipeIds;
  final List<FriendProfile> friends;
  final List<WorkoutSharePost> workoutPosts;
  final String? pendingVerificationEmail;
  final String? noticeMessage;
  final String? errorMessage;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? syncError;
  final String? dismissedNutritionSuggestionKey;
  final int notificationPermissionPromptCount;

  bool get isAuthenticated => authMode == AuthMode.signedIn;

  bool get onboardingCompleted => profile?.onboardingCompleted ?? false;

  /// Sessions completed within the current Monday–Sunday calendar week
  /// (`[Monday 00:00, Sunday 23:59:59.999]`), aligned with [calculateWeeklyMuscleHeatmap].
  List<WorkoutSession> weeklySessionsInWindow({DateTime? referenceDate}) {
    final bounds = calendarWeekBounds(referenceDate);
    return completedSessions.where((session) {
      if (!session.isCompleted) return false;
      final dt = (session.completedAt ?? session.startedAt).toLocal();
      return !dt.isBefore(bounds.start) && !dt.isAfter(bounds.end);
    }).toList();
  }

  double weeklyVolumeAt({DateTime? referenceDate}) {
    return weeklySessionsInWindow(referenceDate: referenceDate)
        .fold<double>(0, (sum, session) => sum + session.totalVolume);
  }

  int weeklyWorkoutsAt({DateTime? referenceDate}) {
    return weeklySessionsInWindow(referenceDate: referenceDate).length;
  }

  double get weeklyVolume => weeklyVolumeAt();

  int get weeklyWorkouts => weeklyWorkoutsAt();

  AppState copyWith({
    bool? bootstrapped,
    AuthMode? authMode,
    UserProfile? profile,
    bool clearProfile = false,
    List<Exercise>? exercises,
    List<Routine>? routines,
    WorkoutSession? activeSession,
    bool clearActiveSession = false,
    List<WorkoutSession>? completedSessions,
    List<FitnessHabit>? habits,
    List<HabitLog>? habitLogs,
    NutritionGoal? nutritionGoal,
    List<BodyMetric>? bodyMetrics,
    List<WaterLogEntry>? waterLogs,
    AppNotificationSettings? notificationSettings,
    FoodScoringMode? foodScoringMode,
    ExerciseCatalogLanguage? deviceLanguage,
    WeightUnit? weightUnit,
    DistanceUnit? distanceUnit,
    List<FoodLogEntry>? foodLogs,
    List<FoodProduct>? recentFoods,
    List<FoodProduct>? favoriteFoods,
    List<FoodProduct>? customFoods,
    List<CustomMeal>? customMeals,
    List<String>? favoriteRecipeIds,
    List<FriendProfile>? friends,
    List<WorkoutSharePost>? workoutPosts,
    String? pendingVerificationEmail,
    bool clearPendingVerificationEmail = false,
    String? noticeMessage,
    bool clearNotice = false,
    String? errorMessage,
    bool clearError = false,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? syncError,
    bool clearSyncError = false,
    String? dismissedNutritionSuggestionKey,
    bool clearDismissedNutritionSuggestionKey = false,
    int? notificationPermissionPromptCount,
  }) {
    return AppState(
      bootstrapped: bootstrapped ?? this.bootstrapped,
      authMode: authMode ?? this.authMode,
      profile: clearProfile ? null : profile ?? this.profile,
      exercises: exercises ?? this.exercises,
      routines: routines ?? this.routines,
      activeSession:
          clearActiveSession ? null : activeSession ?? this.activeSession,
      completedSessions: completedSessions ?? this.completedSessions,
      habits: habits ?? this.habits,
      habitLogs: habitLogs ?? this.habitLogs,
      nutritionGoal: nutritionGoal ?? this.nutritionGoal,
      bodyMetrics: bodyMetrics ?? this.bodyMetrics,
      waterLogs: waterLogs ?? this.waterLogs,
      notificationSettings: notificationSettings ?? this.notificationSettings,
      foodScoringMode: foodScoringMode ?? this.foodScoringMode,
      deviceLanguage: deviceLanguage ?? this.deviceLanguage,
      weightUnit: weightUnit ?? this.weightUnit,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      foodLogs: foodLogs ?? this.foodLogs,
      recentFoods: recentFoods ?? this.recentFoods,
      favoriteFoods: favoriteFoods ?? this.favoriteFoods,
      customFoods: customFoods ?? this.customFoods,
      customMeals: customMeals ?? this.customMeals,
      favoriteRecipeIds: favoriteRecipeIds ?? this.favoriteRecipeIds,
      friends: friends ?? this.friends,
      workoutPosts: workoutPosts ?? this.workoutPosts,
      pendingVerificationEmail: clearPendingVerificationEmail
          ? null
          : pendingVerificationEmail ?? this.pendingVerificationEmail,
      noticeMessage: clearNotice ? null : noticeMessage ?? this.noticeMessage,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt:
          clearLastSyncedAt ? null : lastSyncedAt ?? this.lastSyncedAt,
      syncError: clearSyncError ? null : syncError ?? this.syncError,
      dismissedNutritionSuggestionKey: clearDismissedNutritionSuggestionKey
          ? null
          : dismissedNutritionSuggestionKey ??
              this.dismissedNutritionSuggestionKey,
      notificationPermissionPromptCount:
          notificationPermissionPromptCount ??
          this.notificationPermissionPromptCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bootstrapped': bootstrapped,
      'authMode': authMode.name,
      'profile': profile?.toJson(),
      'exercises': exercises.map((item) => item.toJson()).toList(),
      'routines': routines.map((item) => item.toJson()).toList(),
      'activeSession': activeSession?.toJson(),
      'completedSessions':
          completedSessions.map((item) => item.toJson()).toList(),
      'habits': habits.map((item) => item.toJson()).toList(),
      'habitLogs': habitLogs.map((item) => item.toJson()).toList(),
      'nutritionGoal': nutritionGoal.toJson(),
      'bodyMetrics': bodyMetrics.map((item) => item.toJson()).toList(),
      'waterLogs': waterLogs.map((item) => item.toJson()).toList(),
      'notificationSettings': notificationSettings.toJson(),
      'foodScoringMode': foodScoringMode.name,
      'deviceLanguage': deviceLanguage.name,
      'weightUnit': weightUnit.name,
      'distanceUnit': distanceUnit.name,
      'foodLogs': foodLogs.map((item) => item.toJson()).toList(),
      'recentFoods': recentFoods.map((item) => item.toJson()).toList(),
      'favoriteFoods': favoriteFoods.map((item) => item.toJson()).toList(),
      'customFoods': customFoods.map((item) => item.toJson()).toList(),
      'customMeals': customMeals.map((item) => item.toJson()).toList(),
      'favoriteRecipeIds': favoriteRecipeIds,
      'friends': friends.map((item) => item.toJson()).toList(),
      'workoutPosts': workoutPosts.map((item) => item.toJson()).toList(),
      'pendingVerificationEmail': pendingVerificationEmail,
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      if (dismissedNutritionSuggestionKey != null)
        'dismissedNutritionSuggestionKey': dismissedNutritionSuggestionKey,
    };
  }

  factory AppState.fromJson(Map<String, dynamic> json) {
    final seeded = AppState.seeded();
    final savedHabits = (json['habits'] as List? ?? const [])
        .map((item) => FitnessHabit.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    final habits = [
      for (final seed in seeded.habits)
        _mergeSeedHabit(
          seed,
          savedHabits.where((habit) => habit.kind == seed.kind).firstOrNull,
        ),
    ];
    final savedFriends = (json['friends'] as List? ?? const [])
        .map((item) => FriendProfile.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    return AppState(
      bootstrapped: json['bootstrapped'] as bool? ?? true,
      authMode: enumFromName(AuthMode.values, json['authMode'], AuthMode.signedOut),
      profile: json['profile'] == null
          ? null
          : UserProfile.fromJson(Map<String, dynamic>.from(json['profile'])),
      exercises: seeded.exercises,
      routines: (json['routines'] as List? ?? const [])
          .map((item) => Routine.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      activeSession: json['activeSession'] == null
          ? null
          : WorkoutSession.fromJson(
              Map<String, dynamic>.from(json['activeSession']),
            ),
      completedSessions: (json['completedSessions'] as List? ?? const [])
          .map((item) => WorkoutSession.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      habits: habits,
      habitLogs: (json['habitLogs'] as List? ?? const [])
          .map((item) => HabitLog.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      nutritionGoal: json['nutritionGoal'] == null
          ? seeded.nutritionGoal
          : NutritionGoal.fromJson(
              Map<String, dynamic>.from(json['nutritionGoal']),
            ),
      bodyMetrics: (json['bodyMetrics'] as List? ?? const [])
          .map((item) => BodyMetric.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      waterLogs: (json['waterLogs'] as List? ?? const [])
          .map((item) => WaterLogEntry.fromJson(
              Map<String, dynamic>.from(item as Map)))
          .toList(),
      notificationSettings: json['notificationSettings'] == null
          ? const AppNotificationSettings()
          : AppNotificationSettings.fromJson(
              Map<String, dynamic>.from(json['notificationSettings'] as Map)),
      foodScoringMode: enumFromName(
          FoodScoringMode.values,
          json['foodScoringMode'],
          FoodScoringMode.normal),
      deviceLanguage: enumFromName(
          ExerciseCatalogLanguage.values,
          json['deviceLanguage'],
          ExerciseCatalogLanguage.spanish),
      weightUnit: enumFromName(
          WeightUnit.values, json['weightUnit'], WeightUnit.kg),
      distanceUnit: enumFromName(
          DistanceUnit.values, json['distanceUnit'], DistanceUnit.km),
      foodLogs: (json['foodLogs'] as List? ?? const [])
          .map((item) => FoodLogEntry.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      recentFoods: (json['recentFoods'] as List? ?? const [])
          .map((item) => FoodProduct.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      favoriteFoods: (json['favoriteFoods'] as List? ?? const [])
          .map((item) => FoodProduct.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      customFoods: (json['customFoods'] as List? ?? const [])
          .map((item) => FoodProduct.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      customMeals: (json['customMeals'] as List? ?? const [])
          .map((item) => CustomMeal.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      favoriteRecipeIds: (json['favoriteRecipeIds'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(),
      friends: savedFriends.isEmpty ? seeded.friends : savedFriends,
      workoutPosts: (json['workoutPosts'] as List? ?? const [])
          .map((item) => WorkoutSharePost.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      pendingVerificationEmail: json['pendingVerificationEmail']?.toString(),
      noticeMessage: null,
      errorMessage: null,
      isSyncing: false,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'].toString())
          : null,
      syncError: null,
      dismissedNutritionSuggestionKey:
          json['dismissedNutritionSuggestionKey']?.toString(),
    );
  }

  factory AppState.loading() {
    final seeded = AppState.seeded();
    return seeded.copyWith(bootstrapped: false);
  }

  /// Clean signed-out state with all user-owned collections emptied while
  /// optionally keeping device-level preferences and static exercise catalog.
  factory AppState.cleanSignedOut({
    List<Exercise>? exercises,
    AppNotificationSettings? notificationSettings,
    FoodScoringMode? foodScoringMode,
    ExerciseCatalogLanguage? deviceLanguage,
    WeightUnit? weightUnit,
    DistanceUnit? distanceUnit,
  }) {
    return AppState(
      bootstrapped: true,
      authMode: AuthMode.signedOut,
      profile: null,
      exercises: exercises ?? const [],
      routines: const [],
      activeSession: null,
      completedSessions: const [],
      habits: seedHabits(),
      habitLogs: const [],
      nutritionGoal: const NutritionGoal(
        calories: 2400,
        proteinG: 150,
        fatG: 70,
        carbsG: 290,
        waterMl: 2600,
      ),
      bodyMetrics: const [],
      waterLogs: const [],
      notificationSettings:
          notificationSettings ?? const AppNotificationSettings(),
      foodScoringMode: foodScoringMode ?? FoodScoringMode.normal,
      deviceLanguage: deviceLanguage ?? ExerciseCatalogLanguage.spanish,
      weightUnit: weightUnit ?? WeightUnit.kg,
      distanceUnit: distanceUnit ?? DistanceUnit.km,
      foodLogs: const [],
      recentFoods: const [],
      favoriteFoods: const [],
      customFoods: const [],
      customMeals: const [],
      favoriteRecipeIds: const [],
      friends: const [],
      workoutPosts: const [],
      pendingVerificationEmail: null,
      noticeMessage: null,
      errorMessage: null,
      isSyncing: false,
      lastSyncedAt: null,
      syncError: null,
    );
  }

  factory AppState.seeded({List<Exercise>? exercises}) {
    final seededExercises = exercises ?? seedExercises();
    return AppState(
      bootstrapped: true,
      authMode: AuthMode.signedIn,
      profile: const UserProfile(
        id: 'local-user',
        email: 'user@trazofit.local',
        displayName: 'Atleta',
        username: 'atleta',
        bio: '',
        photoUrl: '',
        sex: Sex.other,
        age: 28,
        heightCm: 175,
        weightKg: 75,
        goal: FitnessGoal.recomposition,
        level: TrainingLevel.intermediate,
        activityLevel: ActivityLevel.moderate,
        trainingDaysPerWeek: 4,
        trainingTime: '18:30',
        isPrivate: true,
        onboardingCompleted: true,
        exerciseLanguage: ExerciseCatalogLanguage.spanish,
      ),
      exercises: seededExercises,
      routines: seedRoutines(seededExercises),
      activeSession: null,
      completedSessions: const [],
      habits: seedHabits(),
      habitLogs: const [],
      nutritionGoal: const NutritionGoal(
        calories: 2400,
        proteinG: 150,
        fatG: 70,
        carbsG: 290,
        waterMl: 2600,
      ),
      bodyMetrics: const [],
      waterLogs: const [],
      notificationSettings: const AppNotificationSettings(),
      foodLogs: const [],
      recentFoods: const [],
      favoriteFoods: const [],
      customFoods: const [],
      customMeals: const [],
      favoriteRecipeIds: const [],
      friends: const [],
      workoutPosts: const [],
      pendingVerificationEmail: null,
      noticeMessage: null,
      errorMessage: null,
    );
  }
}

/// Optional starter meal ideas that users can explicitly adopt, never
/// pre-populated inside `state.customMeals`.
List<CustomMeal> suggestedCustomMealTemplates() {
  return [
    CustomMeal(
      id: 'seed-meal-1',
      name: 'Batido de proteínas con avena',
      notes: 'Proteína whey, copos de avena y leche desnatada',
      calories: 380,
      proteinG: 42,
      carbsG: 40,
      fatG: 5,
      createdAt: DateTime.now(),
      isManual: false,
      ingredients: const [
        CustomMealIngredient(
          id: 'ing-1',
          name: 'Proteína Whey',
          quantityGrams: 30,
          calories: 120,
          proteinG: 24,
          carbsG: 2,
          fatG: 1.5,
        ),
        CustomMealIngredient(
          id: 'ing-2',
          name: 'Copos de avena',
          quantityGrams: 50,
          calories: 185,
          proteinG: 6.5,
          carbsG: 30,
          fatG: 3.5,
        ),
        CustomMealIngredient(
          id: 'ing-3',
          name: 'Leche desnatada',
          quantityGrams: 200,
          calories: 75,
          proteinG: 7,
          carbsG: 10,
          fatG: 0.5,
        ),
      ],
    ),
    CustomMeal(
      id: 'seed-meal-2',
      name: 'Bol de yogur griego con arándanos',
      notes: 'Yogur griego natural con arándanos frescos',
      calories: 220,
      proteinG: 18,
      carbsG: 15,
      fatG: 8,
      createdAt: DateTime.now(),
      isManual: true,
      ingredients: const [],
    ),
  ];
}

FitnessHabit _mergeSeedHabit(FitnessHabit seed, FitnessHabit? saved) {
  if (saved == null) {
    return seed;
  }
  return seed.copyWith(
    enabled: saved.enabled,
    remindersEnabled: saved.remindersEnabled,
    reminderTime: saved.reminderTime,
    reminderDays: saved.reminderDays,
    reminderMessage: saved.reminderMessage,
  );
}

const _pepeAsset = 'assets/images/pepe.png';
const _pepeFlexAsset = 'assets/images/Pepe_flex.png';
const _pepePesaAsset = 'assets/images/Pepe_pesa.png';
const _pepeBenchAsset = 'assets/images/pepe_press_banca.png';

/// Picks an accurate local Pepe illustration when remote media is absent or fails.
String defaultExerciseAsset({
  required String id,
  required String name,
  required MuscleGroup muscleGroup,
  required ExerciseType type,
  required String equipment,
}) {
  final haystack =
      '${id.toLowerCase()} ${name.toLowerCase()} ${equipment.toLowerCase()}';
  if (haystack.contains('bench press') ||
      haystack.contains('press de banca') ||
      haystack.contains('press inclinado') ||
      haystack.contains('press declinado') ||
      haystack.contains('chest press') ||
      haystack.contains('press de pecho')) {
    return _pepeBenchAsset;
  }
  if (type == ExerciseType.bodyweight ||
      type == ExerciseType.mobility ||
      haystack.contains('push-up') ||
      haystack.contains('push up') ||
      haystack.contains('flexión') ||
      haystack.contains('flexion') ||
      haystack.contains('peso corporal') ||
      haystack.contains('bodyweight') ||
      haystack.contains('body weight')) {
    return _pepeFlexAsset;
  }
  if (type == ExerciseType.strength &&
      (haystack.contains('barra') ||
          haystack.contains('barbell') ||
          haystack.contains('mancuerna') ||
          haystack.contains('dumbbell') ||
          haystack.contains('kettlebell') ||
          haystack.contains('sentadilla') ||
          haystack.contains('squat') ||
          haystack.contains('peso muerto') ||
          haystack.contains('deadlift'))) {
    return _pepePesaAsset;
  }
  if (type == ExerciseType.cardio || muscleGroup == MuscleGroup.fullBody) {
    return _pepeAsset;
  }
  return _pepePesaAsset;
}

List<FriendProfile> seedFriends() {
  return const [
    FriendProfile(
      id: 'friend_lucia',
      displayName: 'Lucía Serrano',
      username: 'lucia_lifts',
      bio: 'Pierna fuerte y constancia.',
      photoUrl: '',
      following: true,
      followsYou: true,
    ),
    FriendProfile(
      id: 'friend_mario',
      displayName: 'Mario Vega',
      username: 'mariovg',
      bio: 'Push day, café y disciplina.',
      photoUrl: '',
      following: true,
      followsYou: false,
    ),
    FriendProfile(
      id: 'friend_nerea',
      displayName: 'Nerea Costa',
      username: 'nereafit',
      bio: 'Objetivo recomposición.',
      photoUrl: '',
      following: false,
      followsYou: true,
    ),
    FriendProfile(
      id: 'friend_alvaro',
      displayName: 'Álvaro Mora',
      username: 'alvaro_mora',
      bio: 'Entreno antes de currar.',
      photoUrl: '',
      following: false,
      followsYou: false,
    ),
    FriendProfile(
      id: 'friend_paula',
      displayName: 'Paula León',
      username: 'paula_train',
      bio: 'Pasos, agua y hombro fino.',
      photoUrl: '',
      following: true,
      followsYou: true,
    ),
  ];
}

List<String> _benchPressFrames() {
  return [
    for (var i = 0; i < 25; i++)
      'assets/images/pepe_press_banca_mov/frame_${i.toString().padLeft(3, '0')}.png',
  ];
}

List<Exercise> seedExercises() {
  return [
    _exercise(
      id: 'bench_press',
      name: 'Press de banca con barra',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Barra y banco plano',
      primary: const ['Pectoral mayor'],
      secondary: const ['Tríceps', 'Deltoide anterior'],
      description:
          'Ejercicio básico de pecho en banco plano con barra. Permite mover bastante peso y trabajar sobre todo la zona media del pectoral, además de implicar tríceps y hombros.',
      mediaLabel: 'Pepe: barra estable, pecho arriba y pies firmes',
      imageAsset: _pepeBenchAsset,
      animationFrames: _benchPressFrames(),
      instructions: const [
        'Junta las escápulas, apoya bien los pies y coloca los ojos bajo la barra.',
        'Baja la barra de forma controlada hasta el pecho sin perder tensión.',
        'Empuja fuerte hacia arriba manteniendo la cadera pegada al banco.',
      ],
      commonMistakes: const [
        'Rebotar la barra contra el pecho.',
        'Abrir demasiado los codos.',
        'Levantar la cadera para terminar la repetición.',
      ],
    ),
    _exercise(
      id: 'dumbbell_bench_press',
      name: 'Press de banca con mancuernas',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco plano',
      primary: const ['Pectoral mayor'],
      secondary: const ['Tríceps', 'Deltoide anterior'],
      description:
          'Versión del press plano con mancuernas. Da más libertad de movimiento que la barra y ayuda a trabajar cada lado por separado.',
    ),
    _exercise(
      id: 'incline_barbell_press',
      name: 'Press inclinado con barra',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Barra y banco inclinado',
      primary: const ['Pectoral superior'],
      secondary: const ['Deltoide anterior', 'Tríceps'],
      description:
          'Se realiza en banco inclinado. Enfatiza la parte superior del pecho y también involucra bastante el deltoide anterior.',
    ),
    _exercise(
      id: 'incline_dumbbell_press',
      name: 'Press inclinado con mancuernas',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco inclinado',
      primary: const ['Pectoral superior'],
      secondary: const ['Deltoide anterior', 'Tríceps'],
      description:
          'Similar al anterior, pero con más recorrido y libertad articular. Muy útil para desarrollar la parte alta del pectoral.',
    ),
    _exercise(
      id: 'decline_barbell_press',
      name: 'Press declinado con barra',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Barra y banco declinado',
      primary: const ['Pectoral inferior'],
      secondary: const ['Tríceps', 'Deltoide anterior'],
      description:
          'Trabaja sobre todo la parte inferior del pecho. Suele permitir mover cargas altas con buena estabilidad.',
    ),
    _exercise(
      id: 'decline_dumbbell_press',
      name: 'Press declinado con mancuernas',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco declinado',
      primary: const ['Pectoral inferior'],
      secondary: const ['Tríceps', 'Deltoide anterior'],
      description:
          'Variante con mancuernas del press declinado. Añade más recorrido y mejor trabajo unilateral.',
    ),
    _exercise(
      id: 'dumbbell_fly',
      name: 'Aperturas con mancuernas',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco',
      primary: const ['Pectoral mayor'],
      secondary: const ['Deltoide anterior'],
      description:
          'Movimiento de aislamiento en banco, ideal para estirar y contraer el pecho. No busca tanto fuerza como sensación muscular y control.',
    ),
    _exercise(
      id: 'incline_dumbbell_fly',
      name: 'Aperturas inclinadas con mancuernas',
      group: MuscleGroup.chest,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco inclinado',
      primary: const ['Pectoral superior'],
      secondary: const ['Deltoide anterior'],
      description:
          'Aislamiento enfocado en la parte superior del pecho. Muy útil como complemento a presses inclinados.',
    ),
    _exercise(
      id: 'peck_deck',
      name: 'Peck Deck / contractor',
      group: MuscleGroup.chest,
      type: ExerciseType.machine,
      equipment: 'Máquina Peck Deck',
      primary: const ['Pectoral mayor'],
      secondary: const ['Deltoide anterior'],
      description:
          'Ejercicio en máquina para aislar pectoral. Es estable, fácil de controlar y muy bueno para buscar congestión.',
    ),
    _exercise(
      id: 'cable_crossover',
      name: 'Cruce de poleas',
      group: MuscleGroup.chest,
      type: ExerciseType.machine,
      equipment: 'Poleas',
      primary: const ['Pectoral mayor'],
      secondary: const ['Deltoide anterior'],
      description:
          'Movimiento de aislamiento en poleas que mantiene tensión continua durante todo el recorrido. Muy útil para definir el gesto de cierre del pecho.',
    ),
    _exercise(
      id: 'chest_dips',
      name: 'Fondos enfocados al pecho',
      group: MuscleGroup.chest,
      type: ExerciseType.bodyweight,
      equipment: 'Paralelas',
      primary: const ['Pectoral inferior'],
      secondary: const ['Tríceps', 'Deltoide anterior'],
      description:
          'Ejercicio en paralelas inclinando el torso hacia delante. Trabaja principalmente pecho inferior y tríceps.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'push_ups',
      name: 'Flexiones',
      group: MuscleGroup.chest,
      type: ExerciseType.bodyweight,
      equipment: 'Peso corporal',
      difficulty: 'Principiante',
      primary: const ['Pectoral mayor'],
      secondary: const ['Tríceps', 'Deltoide anterior', 'Core'],
      description:
          'Ejercicio clásico con peso corporal. Muy útil para principiantes, calentamiento o trabajo accesorio de pecho y tríceps.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'wide_lat_pulldown',
      name: 'Jalón al pecho con agarre ancho',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea alta',
      primary: const ['Dorsal ancho'],
      secondary: const ['Bíceps', 'Redondo mayor'],
      description:
          'Ejercicio en polea enfocado en dorsales. Muy bueno para ganar amplitud en la espalda.',
    ),
    _exercise(
      id: 'close_grip_pulldown',
      name: 'Jalón al pecho con agarre cerrado',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea alta',
      primary: const ['Dorsal ancho'],
      secondary: const ['Bíceps', 'Espalda media'],
      description:
          'Variante que cambia el énfasis y suele permitir más recorrido. Muy útil para trabajar dorsales y parte media de la espalda.',
    ),
    _exercise(
      id: 'supinated_pulldown',
      name: 'Jalón supino',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea alta',
      primary: const ['Dorsal ancho'],
      secondary: const ['Bíceps'],
      description:
          'Se realiza con agarre invertido. Involucra dorsales y también bastante el bíceps.',
    ),
    _exercise(
      id: 'pull_up',
      name: 'Dominadas',
      group: MuscleGroup.back,
      type: ExerciseType.bodyweight,
      equipment: 'Barra de dominadas',
      difficulty: 'Avanzado',
      primary: const ['Dorsal ancho'],
      secondary: const ['Bíceps', 'Trapecio', 'Romboides'],
      description:
          'Ejercicio de peso corporal para espalda alta y dorsales. Uno de los movimientos más completos para ganar fuerza y amplitud.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'barbell_row',
      name: 'Remo con barra',
      group: MuscleGroup.back,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Dorsal ancho', 'Romboides'],
      secondary: const ['Trapecio', 'Bíceps', 'Erectores espinales'],
      description:
          'Movimiento básico para ganar grosor en la espalda. Trabaja dorsales, romboides, trapecio y zona media.',
    ),
    _exercise(
      id: 'one_arm_dumbbell_row',
      name: 'Remo con mancuerna a una mano',
      group: MuscleGroup.back,
      type: ExerciseType.strength,
      equipment: 'Mancuerna y banco',
      primary: const ['Dorsal ancho'],
      secondary: const ['Romboides', 'Bíceps'],
      description:
          'Permite trabajar cada lado por separado con buen rango de movimiento. Muy útil para corregir desequilibrios.',
    ),
    _exercise(
      id: 'row_machine',
      name: 'Remo en máquina',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Máquina de remo',
      primary: const ['Dorsal ancho', 'Espalda media'],
      secondary: const ['Bíceps', 'Trapecio'],
      description:
          'Variante guiada que facilita estabilidad y control. Buena opción para centrarse en la contracción de la espalda.',
    ),
    _exercise(
      id: 'seated_cable_row',
      name: 'Remo en polea baja',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea baja',
      primary: const ['Espalda media', 'Dorsal ancho'],
      secondary: const ['Bíceps', 'Romboides'],
      description:
          'Ejercicio muy útil para la zona media de la espalda. Mantiene tensión constante y permite una ejecución bastante limpia.',
    ),
    _exercise(
      id: 't_bar_row',
      name: 'Remo T-Bar',
      group: MuscleGroup.back,
      type: ExerciseType.strength,
      equipment: 'Barra T o landmine',
      primary: const ['Espalda media', 'Dorsal ancho'],
      secondary: const ['Trapecio', 'Bíceps'],
      description:
          'Ejercicio muy eficaz para ganar grosor. Suele cargar con fuerza la zona media y alta de la espalda.',
    ),
    _exercise(
      id: 'deadlift',
      name: 'Peso muerto',
      group: MuscleGroup.back,
      type: ExerciseType.strength,
      equipment: 'Barra',
      difficulty: 'Avanzado',
      primary: const ['Cadena posterior', 'Erectores espinales'],
      secondary: const ['Trapecio', 'Glúteos', 'Isquiotibiales'],
      description:
          'Movimiento global que trabaja sobre todo la cadena posterior. Muy útil para fuerza general, erectores espinales, trapecio y espalda completa.',
    ),
    _exercise(
      id: 'straight_arm_pulldown',
      name: 'Pullover en polea alta',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea alta',
      primary: const ['Dorsal ancho'],
      secondary: const ['Redondo mayor', 'Core'],
      description:
          'Movimiento de aislamiento para dorsales. Ayuda a aprender a mover el hombro con protagonismo de la espalda.',
    ),
    _exercise(
      id: 'face_pull',
      name: 'Face pull',
      group: MuscleGroup.back,
      type: ExerciseType.machine,
      equipment: 'Polea y cuerda',
      primary: const ['Deltoide posterior', 'Trapecio medio'],
      secondary: const ['Romboides', 'Rotadores externos'],
      description:
          'Ejercicio muy bueno para deltoide posterior, trapecio medio y salud del hombro. Ideal como complemento para una espalda equilibrada.',
    ),
    _exercise(
      id: 'overhead_press',
      name: 'Press militar con barra',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Deltoide anterior', 'Deltoide lateral'],
      secondary: const ['Tríceps', 'Core'],
      description:
          'Ejercicio básico de hombro para fuerza y masa. Trabaja sobre todo deltoide anterior y lateral.',
    ),
    _exercise(
      id: 'dumbbell_shoulder_press',
      name: 'Press militar con mancuernas',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Deltoide anterior', 'Deltoide lateral'],
      secondary: const ['Tríceps'],
      description:
          'Variante con más libertad de movimiento y mejor trabajo independiente de cada lado.',
    ),
    _exercise(
      id: 'arnold_press',
      name: 'Press Arnold',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Deltoide anterior'],
      secondary: const ['Deltoide lateral', 'Tríceps'],
      description:
          'Movimiento de press con rotación. Involucra mucho la parte frontal del hombro y añade recorrido.',
    ),
    _exercise(
      id: 'machine_shoulder_press',
      name: 'Press en máquina de hombros',
      group: MuscleGroup.shoulders,
      type: ExerciseType.machine,
      equipment: 'Máquina de hombros',
      primary: const ['Deltoide anterior', 'Deltoide lateral'],
      secondary: const ['Tríceps'],
      description:
          'Variante guiada, útil para centrarte en empujar con estabilidad y sin preocuparte tanto del equilibrio.',
    ),
    _exercise(
      id: 'dumbbell_lateral_raise',
      name: 'Elevaciones laterales con mancuernas',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Deltoide lateral'],
      secondary: const ['Trapecio superior'],
      description:
          'Ejercicio clave para deltoide lateral. Muy importante para dar anchura visual al hombro.',
    ),
    _exercise(
      id: 'cable_lateral_raise',
      name: 'Elevaciones laterales en polea',
      group: MuscleGroup.shoulders,
      type: ExerciseType.machine,
      equipment: 'Polea baja',
      primary: const ['Deltoide lateral'],
      secondary: const ['Trapecio superior'],
      description:
          'Mantiene tensión más constante que las mancuernas. Muy buena opción para aislamiento.',
    ),
    _exercise(
      id: 'dumbbell_front_raise',
      name: 'Elevaciones frontales con mancuernas',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Deltoide anterior'],
      secondary: const ['Pectoral superior'],
      description:
          'Enfocadas en la parte frontal del hombro. Útiles como accesorio, aunque ya se trabaja bastante en presses.',
    ),
    _exercise(
      id: 'barbell_front_raise',
      name: 'Elevaciones frontales con barra',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Deltoide anterior'],
      secondary: const ['Pectoral superior'],
      description:
          'Variante bilateral del movimiento frontal. Permite trabajar con algo más de carga.',
    ),
    _exercise(
      id: 'rear_delt_fly',
      name: 'Pájaros con mancuernas',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Deltoide posterior'],
      secondary: const ['Trapecio medio', 'Romboides'],
      description:
          'Ejercicio para deltoide posterior. Muy importante para equilibrar el trabajo del hombro.',
    ),
    _exercise(
      id: 'reverse_peck_deck',
      name: 'Reverse Peck Deck',
      group: MuscleGroup.shoulders,
      type: ExerciseType.machine,
      equipment: 'Máquina Peck Deck inversa',
      primary: const ['Deltoide posterior'],
      secondary: const ['Trapecio medio', 'Romboides'],
      description:
          'Máquina enfocada al deltoide posterior. Muy buena para aislar la parte trasera del hombro.',
    ),
    _exercise(
      id: 'face_pull_shoulders',
      name: 'Face pull',
      group: MuscleGroup.shoulders,
      type: ExerciseType.machine,
      equipment: 'Polea y cuerda',
      primary: const ['Deltoide posterior'],
      secondary: const ['Trapecio medio', 'Rotadores externos'],
      description:
          'Además de espalda alta, trabaja muy bien hombro posterior y estabilidad escapular.',
    ),
    _exercise(
      id: 'upright_row',
      name: 'Remo al cuello',
      group: MuscleGroup.shoulders,
      type: ExerciseType.strength,
      equipment: 'Barra o mancuernas',
      primary: const ['Deltoide lateral'],
      secondary: const ['Trapecio'],
      description:
          'Movimiento que implica deltoide lateral y trapecio. Debe hacerse con buena técnica y sin forzar el hombro.',
    ),
    _exercise(
      id: 'squat',
      name: 'Sentadilla con barra',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Cuádriceps', 'Glúteos'],
      secondary: const ['Core', 'Aductores'],
      description:
          'Ejercicio básico de pierna. Trabaja sobre todo cuádriceps y glúteos, además del core.',
    ),
    _exercise(
      id: 'front_squat',
      name: 'Sentadilla frontal',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Cuádriceps'],
      secondary: const ['Glúteos', 'Core'],
      description:
          'Variante que enfatiza más el cuádriceps y exige más postura erguida.',
    ),
    _exercise(
      id: 'leg_press',
      name: 'Prensa de piernas',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Prensa',
      primary: const ['Cuádriceps', 'Glúteos'],
      secondary: const ['Isquiotibiales'],
      description:
          'Movimiento guiado que permite trabajar piernas con estabilidad. Muy útil para acumular volumen.',
    ),
    _exercise(
      id: 'hack_squat',
      name: 'Sentadilla Hack',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Máquina Hack',
      primary: const ['Cuádriceps'],
      secondary: const ['Glúteos'],
      description:
          'Máquina muy buena para cuádriceps. Facilita profundidad y control del recorrido.',
    ),
    _exercise(
      id: 'lunges',
      name: 'Zancadas',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Mancuernas o barra',
      primary: const ['Cuádriceps', 'Glúteos'],
      secondary: const ['Isquiotibiales', 'Core'],
      description:
          'Ejercicio unilateral excelente para piernas y glúteos. Mejora estabilidad y coordinación.',
    ),
    _exercise(
      id: 'bulgarian_split_squat',
      name: 'Bulgarian split squat',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Banco y mancuernas',
      primary: const ['Cuádriceps', 'Glúteos'],
      secondary: const ['Aductores', 'Core'],
      description:
          'Variante unilateral intensa con mucho trabajo de cuádriceps y glúteo.',
    ),
    _exercise(
      id: 'leg_extension',
      name: 'Extensión de piernas',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Máquina de extensión',
      primary: const ['Cuádriceps'],
      description:
          'Aislamiento de cuádriceps en máquina. Muy útil para rematar el trabajo del muslo anterior.',
    ),
    _exercise(
      id: 'lying_leg_curl',
      name: 'Curl femoral tumbado',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Máquina de curl femoral',
      primary: const ['Isquiotibiales'],
      secondary: const ['Gemelos'],
      description:
          'Ejercicio de aislamiento para isquiotibiales. Muy común en rutinas de pierna.',
    ),
    _exercise(
      id: 'seated_leg_curl',
      name: 'Curl femoral sentado',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Máquina de curl femoral sentado',
      primary: const ['Isquiotibiales'],
      secondary: const ['Gemelos'],
      description:
          'Otra variante para femoral, con un estímulo algo distinto al tumbado.',
    ),
    _exercise(
      id: 'romanian_deadlift',
      name: 'Peso muerto rumano',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Barra o mancuernas',
      primary: const ['Isquiotibiales', 'Glúteos'],
      secondary: const ['Erectores espinales'],
      description:
          'Muy bueno para isquiotibiales y glúteos. Se centra en la bisagra de cadera.',
    ),
    _exercise(
      id: 'hip_thrust',
      name: 'Hip thrust',
      group: MuscleGroup.legs,
      type: ExerciseType.strength,
      equipment: 'Barra y banco',
      primary: const ['Glúteos'],
      secondary: const ['Isquiotibiales', 'Core'],
      description:
          'Ejercicio clave para glúteos. Muy eficaz para fuerza y desarrollo de la cadera.',
    ),
    _exercise(
      id: 'standing_calf_raise_legacy',
      name: 'Gemelos de pie',
      group: MuscleGroup.legs,
      type: ExerciseType.machine,
      equipment: 'Máquina de gemelos',
      primary: const ['Gastrocnemio'],
      secondary: const ['Sóleo'],
      description:
          'Movimiento clásico para pantorrilla. Enfocado en gastrocnemio, ideal como básico de gemelos.',
    ),
    _exercise(
      id: 'barbell_curl',
      name: 'Curl con barra',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Barra',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial', 'Antebrazo'],
      description:
          'Ejercicio clásico para ganar masa en bíceps. Permite trabajar con carga relativamente alta.',
    ),
    _exercise(
      id: 'ez_bar_curl',
      name: 'Curl con barra EZ',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Barra EZ',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial', 'Antebrazo'],
      description:
          'Variante más cómoda para muñecas y codos. Muy usada en gimnasio.',
    ),
    _exercise(
      id: 'alternating_dumbbell_curl',
      name: 'Curl alterno con mancuernas',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial'],
      description:
          'Trabaja cada brazo por separado. Muy útil para controlar técnica y equilibrio entre lados.',
    ),
    _exercise(
      id: 'hammer_curl',
      name: 'Curl martillo',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Mancuernas',
      primary: const ['Braquial', 'Bíceps'],
      secondary: const ['Braquiorradial'],
      description:
          'Enfoca bíceps y braquial. Muy bueno para dar más grosor al brazo.',
    ),
    _exercise(
      id: 'incline_dumbbell_curl',
      name: 'Curl inclinado con mancuernas',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Mancuernas y banco inclinado',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial'],
      description:
          'Se realiza en banco inclinado. Produce gran estiramiento del bíceps en la parte baja.',
    ),
    _exercise(
      id: 'concentration_curl',
      name: 'Curl concentrado',
      group: MuscleGroup.biceps,
      type: ExerciseType.strength,
      equipment: 'Mancuerna',
      primary: const ['Bíceps braquial'],
      description:
          'Movimiento unilateral muy enfocado en aislar el bíceps y controlar la contracción.',
    ),
    _exercise(
      id: 'preacher_curl',
      name: 'Curl predicador',
      group: MuscleGroup.biceps,
      type: ExerciseType.machine,
      equipment: 'Banco predicador o máquina',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial'],
      description:
          'Ejercicio muy estable que reduce ayudas del cuerpo. Muy útil para aislar el bíceps.',
    ),
    _exercise(
      id: 'low_cable_curl',
      name: 'Curl en polea baja',
      group: MuscleGroup.biceps,
      type: ExerciseType.machine,
      equipment: 'Polea baja',
      primary: const ['Bíceps braquial'],
      secondary: const ['Braquial'],
      description:
          'Mantiene tensión continua durante todo el recorrido. Muy bueno para trabajo controlado.',
    ),
    _exercise(
      id: 'triceps_pushdown_bar',
      name: 'Jalón en polea con barra',
      group: MuscleGroup.triceps,
      type: ExerciseType.machine,
      equipment: 'Polea y barra',
      primary: const ['Tríceps'],
      description:
          'Ejercicio básico y muy usado para tríceps. Fácil de ejecutar y muy útil para volumen.',
    ),
    _exercise(
      id: 'triceps_pushdown_rope',
      name: 'Jalón en polea con cuerda',
      group: MuscleGroup.triceps,
      type: ExerciseType.machine,
      equipment: 'Polea y cuerda',
      primary: const ['Tríceps'],
      description:
          'Variante que permite separar las manos al final y buscar más contracción.',
    ),
    _exercise(
      id: 'ez_skull_crusher',
      name: 'Press francés con barra EZ',
      group: MuscleGroup.triceps,
      type: ExerciseType.strength,
      equipment: 'Barra EZ y banco',
      primary: const ['Tríceps, porción larga'],
      secondary: const ['Tríceps lateral y medial'],
      description:
          'Ejercicio clásico para tríceps, especialmente la porción larga. Requiere buena técnica.',
    ),
    _exercise(
      id: 'lying_triceps_extension',
      name: 'Extensión tumbado',
      group: MuscleGroup.triceps,
      type: ExerciseType.strength,
      equipment: 'Barra o mancuernas y banco',
      primary: const ['Tríceps'],
      description:
          'Movimiento parecido al press francés, muy útil para desarrollar fuerza y masa en tríceps.',
    ),
    _exercise(
      id: 'overhead_dumbbell_extension',
      name: 'Extensión por encima de la cabeza con mancuerna',
      group: MuscleGroup.triceps,
      type: ExerciseType.strength,
      equipment: 'Mancuerna',
      primary: const ['Tríceps, porción larga'],
      description:
          'Muy buena para trabajar la porción larga del tríceps por la posición del brazo.',
    ),
    _exercise(
      id: 'overhead_cable_extension',
      name: 'Extensión en polea por encima de la cabeza',
      group: MuscleGroup.triceps,
      type: ExerciseType.machine,
      equipment: 'Polea y cuerda',
      primary: const ['Tríceps, porción larga'],
      description:
          'Variante en polea que mantiene tensión más constante y suele ser cómoda para las articulaciones.',
    ),
    _exercise(
      id: 'triceps_dips',
      name: 'Fondos en paralelas',
      group: MuscleGroup.triceps,
      type: ExerciseType.bodyweight,
      equipment: 'Paralelas',
      difficulty: 'Avanzado',
      primary: const ['Tríceps'],
      secondary: const ['Pectoral', 'Deltoide anterior'],
      description:
          'Ejercicio compuesto muy potente para tríceps y pecho. Si mantienes el torso más vertical, carga más el tríceps.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'close_grip_bench_press',
      name: 'Press banca con agarre cerrado',
      group: MuscleGroup.triceps,
      type: ExerciseType.strength,
      equipment: 'Barra y banco',
      primary: const ['Tríceps'],
      secondary: const ['Pectoral', 'Deltoide anterior'],
      description:
          'Movimiento multiarticular que combina pecho y tríceps, con bastante protagonismo del tríceps.',
    ),
    _exercise(
      id: 'crunch',
      name: 'Crunch',
      group: MuscleGroup.core,
      type: ExerciseType.bodyweight,
      equipment: 'Peso corporal',
      difficulty: 'Principiante',
      primary: const ['Recto abdominal'],
      description:
          'Ejercicio básico para recto abdominal. Ideal para principiantes y control de la flexión del tronco.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'machine_crunch',
      name: 'Crunch en máquina',
      group: MuscleGroup.core,
      type: ExerciseType.machine,
      equipment: 'Máquina de abdomen',
      primary: const ['Recto abdominal'],
      description:
          'Variante guiada que permite añadir carga y controlar bien el movimiento.',
    ),
    _exercise(
      id: 'cable_crunch',
      name: 'Crunch en polea alta',
      group: MuscleGroup.core,
      type: ExerciseType.machine,
      equipment: 'Polea alta',
      primary: const ['Recto abdominal'],
      description:
          'Muy bueno para trabajar abdomen con resistencia ajustable.',
    ),
    _exercise(
      id: 'leg_raises',
      name: 'Elevaciones de piernas',
      group: MuscleGroup.core,
      type: ExerciseType.bodyweight,
      equipment: 'Banco o suelo',
      primary: const ['Recto abdominal'],
      secondary: const ['Flexores de cadera'],
      description:
          'Ejercicio centrado en abdomen inferior y control del core. Puede hacerse en banco o suelo.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'hanging_knee_raises',
      name: 'Elevaciones de rodillas colgado',
      group: MuscleGroup.core,
      type: ExerciseType.bodyweight,
      equipment: 'Barra o silla romana',
      primary: const ['Recto abdominal'],
      secondary: const ['Flexores de cadera', 'Agarre'],
      description:
          'Variante suspendida que exige más estabilidad y control corporal.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'plank',
      name: 'Plancha',
      group: MuscleGroup.core,
      type: ExerciseType.bodyweight,
      equipment: 'Peso corporal',
      difficulty: 'Principiante',
      primary: const ['Core completo'],
      secondary: const ['Glúteos', 'Hombros'],
      description:
          'Ejercicio isométrico para core completo. Muy útil para estabilidad abdominal.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'side_plank',
      name: 'Plancha lateral',
      group: MuscleGroup.core,
      type: ExerciseType.bodyweight,
      equipment: 'Peso corporal',
      primary: const ['Oblicuos'],
      secondary: const ['Glúteo medio', 'Hombro'],
      description: 'Trabaja oblicuos y estabilidad lateral del tronco.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'cable_woodchopper',
      name: 'Woodchopper en polea',
      group: MuscleGroup.core,
      type: ExerciseType.machine,
      equipment: 'Polea',
      primary: const ['Oblicuos'],
      secondary: const ['Core completo'],
      description:
          'Movimiento rotacional muy bueno para oblicuos y control del core.',
    ),
    _exercise(
      id: 'standing_calf_raise',
      name: 'Elevación de gemelos de pie',
      group: MuscleGroup.calves,
      type: ExerciseType.machine,
      equipment: 'Máquina de gemelos',
      primary: const ['Gastrocnemio'],
      secondary: const ['Sóleo'],
      description:
          'Ejercicio básico para pantorrilla. Enfatiza sobre todo el gastrocnemio.',
    ),
    _exercise(
      id: 'seated_calf_raise',
      name: 'Elevación de gemelos sentado',
      group: MuscleGroup.calves,
      type: ExerciseType.machine,
      equipment: 'Máquina de gemelos sentado',
      primary: const ['Sóleo'],
      secondary: const ['Gastrocnemio'],
      description: 'Variante que pone más énfasis en el sóleo.',
    ),
    _exercise(
      id: 'leg_press_calf_raise',
      name: 'Elevación de gemelos en prensa',
      group: MuscleGroup.calves,
      type: ExerciseType.machine,
      equipment: 'Prensa',
      primary: const ['Gastrocnemio', 'Sóleo'],
      description: 'Permite trabajar con estabilidad y bastante carga.',
    ),
    _exercise(
      id: 'single_leg_calf_raise',
      name: 'Elevación unilateral de gemelo',
      group: MuscleGroup.calves,
      type: ExerciseType.bodyweight,
      equipment: 'Peso corporal o mancuerna',
      primary: const ['Gastrocnemio', 'Sóleo'],
      description:
          'Muy útil para corregir desequilibrios entre piernas.',
      imageAsset: _pepeAsset,
    ),
    _exercise(
      id: 'donkey_calf_raise',
      name: 'Donkey calf raise',
      group: MuscleGroup.calves,
      type: ExerciseType.machine,
      equipment: 'Máquina o multipower',
      primary: const ['Gastrocnemio'],
      secondary: const ['Sóleo'],
      description:
          'Variante clásica para gemelos con gran estiramiento en la parte baja.',
    ),
    _exercise(
      id: 'smith_machine_calf_raise',
      name: 'Gemelos en multipower',
      group: MuscleGroup.calves,
      type: ExerciseType.machine,
      equipment: 'Multipower',
      primary: const ['Gastrocnemio'],
      secondary: const ['Sóleo'],
      description:
          'Opción cómoda para trabajar de pie con carga controlada.',
    ),
    _exercise(
      id: 'dumbbell_step_calf_raise',
      name: 'Gemelos en escalón con mancuerna',
      group: MuscleGroup.calves,
      type: ExerciseType.strength,
      equipment: 'Mancuerna y escalón',
      primary: const ['Gastrocnemio', 'Sóleo'],
      description:
          'Ejercicio simple pero muy útil para recorrer bien el rango de movimiento.',
    ),
    _exercise(
      id: 'jump_rope',
      name: 'Saltos a la comba',
      group: MuscleGroup.calves,
      type: ExerciseType.cardio,
      equipment: 'Comba',
      difficulty: 'Principiante',
      primary: const ['Gemelos'],
      secondary: const ['Core', 'Hombros'],
      description:
          'No es aislamiento puro, pero ayuda a trabajar resistencia y reactividad de gemelos.',
      imageAsset: _pepeAsset,
    ),
  ];
}

Exercise _exercise({
  required String id,
  required String name,
  required MuscleGroup group,
  required ExerciseType type,
  required String equipment,
  required List<String> primary,
  required String description,
  List<String> secondary = const [],
  String difficulty = 'Intermedio',
  String? mediaLabel,
  String? imageAsset,
  List<String> animationFrames = const [],
  List<String>? instructions,
  List<String>? commonMistakes,
}) {
  return Exercise(
    id: id,
    name: name,
    muscleGroup: group,
    type: type,
    description: description,
    equipment: equipment,
    difficulty: difficulty,
    primaryMuscles: primary,
    secondaryMuscles: secondary,
    instructions: instructions ?? _defaultExerciseInstructions(type),
    commonMistakes: commonMistakes ?? _defaultExerciseMistakes(group),
    mediaLabel: mediaLabel ?? 'Pepe: técnica limpia y recorrido controlado',
    imageAsset: imageAsset ??
        defaultExerciseAsset(
          id: id,
          name: name,
          muscleGroup: group,
          type: type,
          equipment: equipment,
        ),
    animationFrames: animationFrames,
  );
}

List<String> _defaultExerciseInstructions(ExerciseType type) {
  return switch (type) {
    ExerciseType.machine => const [
        'Ajusta la máquina para que el recorrido te resulte natural.',
        'Mueve la carga con control y sin golpes.',
        'Pausa un instante en la zona de máxima contracción.',
      ],
    ExerciseType.bodyweight => const [
        'Colócate estable antes de empezar.',
        'Controla el recorrido completo sin rebotes.',
        'Mantén el abdomen activo hasta terminar la serie.',
      ],
    ExerciseType.cardio => const [
        'Empieza con un ritmo que puedas mantener.',
        'Mantén una postura relajada y respiración constante.',
        'Sube la intensidad solo si la técnica sigue limpia.',
      ],
    ExerciseType.mobility => const [
        'Muévete sin dolor y con control.',
        'Respira durante todo el recorrido.',
        'No fuerces rangos que todavía no tienes.',
      ],
    ExerciseType.strength => const [
        'Prepara una posición estable antes de cargar.',
        'Controla la fase de bajada y evita los rebotes.',
        'Empuja o tira manteniendo tensión en todo el cuerpo.',
      ],
  };
}

List<String> _defaultExerciseMistakes(MuscleGroup group) {
  return switch (group) {
    MuscleGroup.shoulders => const [
        'Subir los hombros hacia las orejas.',
        'Usar impulso en vez de control.',
        'Forzar el rango si molesta la articulación.',
      ],
    MuscleGroup.core => const [
        'Tirar del cuello o perder la respiración.',
        'Compensar con la lumbar.',
        'Buscar velocidad en vez de tensión abdominal.',
      ],
    MuscleGroup.calves => const [
        'Hacer rebotes rápidos sin control.',
        'Recortar el estiramiento de abajo.',
        'No pausar arriba la contracción.',
      ],
    _ => const [
        'Usar más peso del que puedes controlar.',
        'Recortar el recorrido sin motivo.',
        'Perder tensión o postura a mitad de la serie.',
      ],
  };
}

List<Routine> seedRoutines(List<Exercise> exercises) {
  final now = DateTime.now();
  final benchPressId = _findExerciseIdByNames(
    exercises,
    const ['barbell bench press', 'press de banca con barra'],
    fallbackGroup: MuscleGroup.chest,
  );
  final overheadPressId = _findExerciseIdByNames(
    exercises,
    const [
      'barbell seated overhead press',
      'dumbbell seated shoulder press',
      'barbell standing wide military press',
      'press militar',
    ],
    fallbackGroup: MuscleGroup.shoulders,
  );
  final squatId = _findExerciseIdByNames(
    exercises,
    const ['barbell full squat', 'sentadilla'],
    fallbackGroup: MuscleGroup.legs,
  );
  final legPressId = _findExerciseIdByNames(
    exercises,
    const ['sled 45° leg press', 'leg press', 'prensa'],
    fallbackGroup: MuscleGroup.legs,
  );

  return [
    Routine(
      id: 'push_strength',
      name: 'Empuje serio',
      notes: 'Pecho, hombro y tríceps con descansos generosos.',
      isTemplate: true,
      updatedAt: now,
      exercises: [
        RoutineExercise(
          id: 'push_1',
          exerciseId: benchPressId,
          order: 0,
          warmupSets: 2,
          workingSets: 4,
          targetReps: 6,
          restSeconds: 150,
          notes: 'Prioriza técnica antes de cargar.',
        ),
        RoutineExercise(
          id: 'push_2',
          exerciseId: overheadPressId,
          order: 1,
          warmupSets: 1,
          workingSets: 3,
          targetReps: 8,
          restSeconds: 120,
          notes: 'Core firme.',
        ),
      ],
    ),
    Routine(
      id: 'legs_base',
      name: 'Pierna base',
      notes: 'Trabajo pesado y volumen controlado.',
      isTemplate: true,
      updatedAt: now,
      exercises: [
        RoutineExercise(
          id: 'legs_1',
          exerciseId: squatId,
          order: 0,
          warmupSets: 2,
          workingSets: 4,
          targetReps: 5,
          restSeconds: 180,
          notes: 'Subidas potentes.',
        ),
        RoutineExercise(
          id: 'legs_2',
          exerciseId: legPressId,
          order: 1,
          warmupSets: 1,
          workingSets: 3,
          targetReps: 12,
          restSeconds: 120,
          notes: 'Rango estable.',
        ),
      ],
    ),
  ];
}

String _normalizeLanguageCode(String? languageCode) {
  if (languageCode == null || languageCode.trim().isEmpty) {
    return 'es';
  }
  final normalized = languageCode.toLowerCase().replaceAll('_', '-');
  return normalized.split('-').first;
}

List<String> _instructionLanguageFallbacks(String preferredLanguage) {
  final ordered = <String>[
    preferredLanguage,
    if (preferredLanguage != 'es') 'es',
    if (preferredLanguage != 'en') 'en',
    'tr',
    'fr',
    'it',
    'pt',
    'ru',
    'de',
    'zh',
    'hi',
    'pl',
    'ko',
  ];
  final seen = <String>{};
  return [
    for (final language in ordered)
      if (seen.add(language)) language,
  ];
}

Map<String, List<String>> _parseInstructionStepsByLanguage(dynamic raw) {
  if (raw is! Map) {
    return const {};
  }

  final parsed = <String, List<String>>{};
  raw.forEach((key, value) {
    final normalizedKey = _normalizeLanguageCode(key?.toString());
    if (value is List) {
      parsed[normalizedKey] = value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
      return;
    }
    if (value is String && value.trim().isNotEmpty) {
      parsed[normalizedKey] = [value.trim()];
    }
  });
  return parsed;
}

List<String> _stringListFromDynamic(dynamic raw) {
  if (raw is! List) {
    return const [];
  }
  return raw.map((item) => item.toString()).toList();
}

Map<String, String> _parseStringMap(dynamic raw) {
  if (raw is! Map) {
    return const {};
  }
  return {
    for (final entry in raw.entries)
      if (entry.value?.toString().trim().isNotEmpty ?? false)
        _normalizeLanguageCode(entry.key.toString()): entry.value.toString(),
  };
}

List<String> _pickBestInstructionSet(
  Map<String, List<String>> instructionsByLanguage, {
  required String preferredLanguage,
}) {
  for (final language in _instructionLanguageFallbacks(preferredLanguage)) {
    final candidate = instructionsByLanguage[language];
    if (candidate != null && candidate.isNotEmpty) {
      return candidate;
    }
  }
  return const [];
}

String _findExerciseIdByNames(
  List<Exercise> exercises,
  List<String> names, {
  required MuscleGroup fallbackGroup,
}) {
  final normalizedNames = names.map(_normalizeSearchText).toList();

  for (final normalizedName in normalizedNames) {
    final exact = exercises.where((exercise) {
      return _normalizeSearchText(exercise.name) == normalizedName;
    }).firstOrNull;
    if (exact != null) {
      return exact.id;
    }
  }

  for (final normalizedName in normalizedNames) {
    final contains = exercises.where((exercise) {
      return _normalizeSearchText(exercise.name).contains(normalizedName);
    }).firstOrNull;
    if (contains != null) {
      return contains.id;
    }
  }

  return exercises
          .where((exercise) => exercise.muscleGroup == fallbackGroup)
          .firstOrNull
          ?.id ??
      exercises.first.id;
}

String _normalizeSearchText(String value) {
  const replacements = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
    '°': '',
    'º': '',
  };

  var normalized = value.toLowerCase().trim();
  replacements.forEach((source, target) {
    normalized = normalized.replaceAll(source, target);
  });
  return normalized.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

List<FitnessHabit> seedHabits() {
  return const [
    FitnessHabit(
      kind: HabitKind.creatine,
      title: 'Creatina diaria',
      target: 1,
      unit: 'check',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '09:00',
    ),
    FitnessHabit(
      kind: HabitKind.water,
      title: 'Agua',
      target: 3000,
      unit: 'ml',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '12:00',
    ),
    FitnessHabit(
      kind: HabitKind.sleep,
      title: 'Dormir',
      target: 7,
      unit: 'h',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '22:30',
    ),
    FitnessHabit(
      kind: HabitKind.meals,
      title: 'Comidas completas',
      target: 3,
      unit: 'comidas',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '14:00',
    ),
    FitnessHabit(
      kind: HabitKind.steps,
      title: 'Pasos',
      target: 8000,
      unit: 'pasos',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '19:30',
    ),
    FitnessHabit(
      kind: HabitKind.training,
      title: 'Entrenar',
      target: 4,
      unit: 'días',
      weekly: true,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '18:30',
    ),
    FitnessHabit(
      kind: HabitKind.protein,
      title: 'Proteína',
      target: 150,
      unit: 'g',
      weekly: false,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '21:00',
    ),
    FitnessHabit(
      kind: HabitKind.weightCheck,
      title: 'Registrar peso',
      target: 1,
      unit: 'check',
      weekly: true,
      enabled: true,
      remindersEnabled: false,
      reminderTime: '08:30',
      reminderDays: [2],
      reminderMessage: '',
    ),
  ];
}

NutritionGoal calculateNutritionGoal(UserProfile profile) {
  return NutritionRecommendations.calculate(profile);
}

/// Formats a hydration volume stored in milliliters cleanly in liters (`0,0 L`, `1,25 L`, `3,6 L` in ES).
String formatWaterLiters(int ml, {bool isEnglish = false}) {
  return formatWaterLitersNumber(ml, isEnglish: isEnglish);
}

/// Returns the local Monday 00:00:00.000 through Sunday 23:59:59.999
/// calendar week bounds containing [referenceDate] (default: now).
/// Resets cleanly every Monday at 00:00 local time.
({DateTime start, DateTime end}) calendarWeekBounds([DateTime? referenceDate]) {
  final ref = (referenceDate ?? clock.now()).toLocal();
  final weekStart = DateTime(
    ref.year,
    ref.month,
    ref.day - (ref.weekday - DateTime.monday),
  );
  final weekEnd = DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + 6,
    23,
    59,
    59,
    999,
  );
  return (start: weekStart, end: weekEnd);
}
