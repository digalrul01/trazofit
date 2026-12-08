import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../../core/models/app_models.dart';

class ExerciseDatasetBundle {
  const ExerciseDatasetBundle({
    required this.exercises,
    required this.legacyAliases,
  });

  final List<Exercise> exercises;
  final Map<String, String> legacyAliases;
}

class AssetExerciseDatasetLoader {
  const AssetExerciseDatasetLoader();

  static const _assetPath = 'assets/exercises/exercises_dataset.json';
  static ExerciseDatasetBundle? _cachedBundle;

  Future<ExerciseDatasetBundle> load() async {
    final cached = _cachedBundle;
    if (cached != null) {
      return cached;
    }
    final raw = await rootBundle.loadString(_assetPath);
    final bundle = raw.length > 16384
        ? await Isolate.run(() => const AssetExerciseDatasetLoader()._parseRaw(raw))
        : _parseRaw(raw);
    if (bundle.exercises.isNotEmpty) {
      _cachedBundle = bundle;
    }
    return bundle;
  }

  ExerciseDatasetBundle _parseRaw(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const ExerciseDatasetBundle(exercises: [], legacyAliases: {});
    }

    final exercises = decoded
        .whereType<Map>()
        .map(
          (item) => _mapExercise(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);

    if (exercises.isEmpty) {
      return const ExerciseDatasetBundle(exercises: [], legacyAliases: {});
    }

    return ExerciseDatasetBundle(
      exercises: exercises,
      legacyAliases: _buildLegacyAliases(exercises),
    );
  }

  Exercise _mapExercise(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? 'Ejercicio';
    final canonicalName = _formatExerciseName(name);
    final nameTranslations = {
      'en': canonicalName,
      'es': _spanishExerciseName(name),
    };
    final bodyPart = json['body_part']?.toString() ?? json['category']?.toString() ?? '';
    final equipmentRaw = json['equipment']?.toString() ?? '';
    final targetRaw = json['target']?.toString() ?? '';
    final muscleGroupRaw = json['muscle_group']?.toString() ?? '';
    final secondaryRaw = (json['secondary_muscles'] as List? ?? const [])
        .map((item) => _formatMuscleLabel(item.toString()))
        .where((item) => item.isNotEmpty)
        .toList();
    final type = _mapExerciseType(
      name: name,
      bodyPart: bodyPart,
      equipment: equipmentRaw,
    );
    final isAnkleExercise = name.toLowerCase().contains('ankle') ||
        muscleGroupRaw.toLowerCase().contains('ankle');
    final target = isAnkleExercise
        ? 'Tobillo y estabilidad'
        : _formatMuscleLabel(targetRaw);
    final muscleGroup = _mapMuscleGroup(
      name: name,
      bodyPart: bodyPart,
      target: targetRaw,
      muscleGroup: muscleGroupRaw,
      type: type,
    );
    final translatedInstructions = _extractInstructionSteps(json);

    final enrichedSecondary = <String>{
      if (muscleGroupRaw.trim().isNotEmpty &&
          _formatMuscleLabel(muscleGroupRaw) != target)
        _formatMuscleLabel(muscleGroupRaw),
      ...secondaryRaw,
    }.toList();

    final imagePath = json['image']?.toString() ?? '';
    final gifPath = json['gif_url']?.toString() ?? '';

    return Exercise(
      id: json['id']?.toString() ?? '',
      name: canonicalName,
      nameTranslations: nameTranslations,
      searchAliases: _buildSearchAliases(name, nameTranslations),
      muscleGroup: muscleGroup,
      type: type,
      description: _buildDescription(
        bodyPart: bodyPart,
        target: isAnkleExercise ? '' : target,
        equipment: equipmentRaw,
        translatedInstructions: translatedInstructions,
      ),
      equipment: _formatEquipmentLabel(equipmentRaw),
      difficulty: _estimateDifficulty(name: name, type: type, equipment: equipmentRaw),
      bodyPart: _formatBodyPartLabel(bodyPart),
      target: target,
      primaryMuscles: target.isEmpty ? enrichedSecondary.take(1).toList() : [target],
      secondaryMuscles: enrichedSecondary,
      instructions: _defaultInstructions(translatedInstructions),
      instructionStepsByLanguage: translatedInstructions,
      commonMistakes: _defaultCommonMistakes(type),
      mediaLabel: '',
      imageAsset: defaultExerciseAsset(
        id: json['id']?.toString() ?? '',
        name: canonicalName,
        muscleGroup: muscleGroup,
        type: type,
        equipment: _formatEquipmentLabel(equipmentRaw),
      ),
      imageUrl: Exercise.resolveMediaUrl(imagePath),
      animationUrl: Exercise.resolveMediaUrl(gifPath),
      attribution: json['attribution']?.toString() ?? '',
    );
  }

  Map<String, String> _buildLegacyAliases(List<Exercise> exercises) {
    String findByName(List<String> names, MuscleGroup fallbackGroup) {
      for (final name in names) {
        final exact = exercises.where((exercise) {
          return _normalize(exercise.name) == _normalize(name);
        }).firstOrNull;
        if (exact != null) {
          return exact.id;
        }
      }

      for (final name in names) {
        final match = exercises.where((exercise) {
          return _normalize(exercise.name).contains(_normalize(name));
        }).firstOrNull;
        if (match != null) {
          return match.id;
        }
      }

      return exercises
              .where((exercise) => exercise.muscleGroup == fallbackGroup)
              .firstOrNull
              ?.id ??
          exercises.first.id;
    }

    return {
      'bench_press': findByName(
        const ['barbell bench press', 'press de banca con barra'],
        MuscleGroup.chest,
      ),
      'overhead_press': findByName(
        const [
          'barbell seated overhead press',
          'dumbbell seated shoulder press',
          'barbell standing wide military press',
        ],
        MuscleGroup.shoulders,
      ),
      'squat': findByName(
        const ['barbell full squat', 'barbell squat'],
        MuscleGroup.legs,
      ),
      'leg_press': findByName(
        const ['sled 45° leg press', 'leg press'],
        MuscleGroup.legs,
      ),
    };
  }
}

Map<String, List<String>> _extractInstructionSteps(Map<String, dynamic> json) {
  final rawSteps = json['instruction_steps'];
  if (rawSteps is! Map) {
    return const {};
  }

  final parsed = <String, List<String>>{};
  rawSteps.forEach((key, value) {
    if (value is! List) {
      return;
    }
    final language = key.toString().toLowerCase().trim();
    final steps = value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (steps.isNotEmpty) {
      parsed[language] = steps;
    }
  });
  return parsed;
}

List<String> _defaultInstructions(Map<String, List<String>> translations) {
  for (final language in const ['es', 'en', 'tr', 'fr', 'it']) {
    final steps = translations[language];
    if (steps != null && steps.isNotEmpty) {
      return steps;
    }
  }
  return translations.values.firstOrNull ?? const [];
}

MuscleGroup _mapMuscleGroup({
  required String name,
  required String bodyPart,
  required String target,
  required String muscleGroup,
  required ExerciseType type,
}) {
  final normalizedName = name.toLowerCase().trim();
  final normalizedBodyPart = bodyPart.toLowerCase().trim();
  final normalizedTarget = target.toLowerCase().trim();
  final normalizedMuscleGroup = muscleGroup.toLowerCase().trim();

  if (normalizedName.contains('ankle') ||
      normalizedMuscleGroup.contains('ankle')) {
    return MuscleGroup.fullBody;
  }

  switch (normalizedBodyPart) {
    case 'chest':
      return MuscleGroup.chest;
    case 'back':
      return MuscleGroup.back;
    case 'shoulders':
      return MuscleGroup.shoulders;
    case 'upper legs':
      return MuscleGroup.legs;
    case 'lower legs':
      if (type == ExerciseType.mobility) {
        return MuscleGroup.fullBody;
      }
      return MuscleGroup.calves;
    case 'waist':
      return MuscleGroup.core;
    case 'lower arms':
      return MuscleGroup.arms;
    case 'cardio':
      return MuscleGroup.fullBody;
  }

  final armSignals = '$normalizedTarget $normalizedMuscleGroup';
  if (armSignals.contains('biceps')) {
    return MuscleGroup.biceps;
  }
  if (armSignals.contains('triceps')) {
    return MuscleGroup.triceps;
  }
  if (normalizedBodyPart.contains('arms')) {
    return MuscleGroup.arms;
  }

  return MuscleGroup.fullBody;
}

ExerciseType _mapExerciseType({
  required String name,
  required String bodyPart,
  required String equipment,
}) {
  final normalized = '${name.toLowerCase()} ${equipment.toLowerCase()}';
  if (bodyPart.toLowerCase() == 'cardio') {
    return ExerciseType.cardio;
  }
  if (normalized.contains('stretch') ||
      normalized.contains('mobility') ||
      normalized.contains('rotation') ||
      normalized.contains('circles')) {
    return ExerciseType.mobility;
  }
  if (equipment.toLowerCase() == 'body weight') {
    return ExerciseType.bodyweight;
  }
  if (normalized.contains('machine') ||
      normalized.contains('lever') ||
      normalized.contains('smith') ||
      normalized.contains('cable')) {
    return ExerciseType.machine;
  }
  return ExerciseType.strength;
}

String _buildDescription({
  required String bodyPart,
  required String target,
  required String equipment,
  required Map<String, List<String>> translatedInstructions,
}) {
  final spanishSteps = translatedInstructions['es'] ?? const [];
  if (spanishSteps.isNotEmpty) {
    return spanishSteps.take(2).join(' ');
  }
  final englishSteps = translatedInstructions['en'] ?? const [];
  if (englishSteps.isNotEmpty) {
    return englishSteps.take(2).join(' ');
  }
  final zone = _formatBodyPartLabel(bodyPart).toLowerCase();
  final targetLabel =
      target.isEmpty ? 'control articular y estabilidad' : target.toLowerCase();
  final equipmentLabel = _formatEquipmentLabel(equipment).toLowerCase();
  return 'Control postural y recorrido guiado en $zone con foco en $targetLabel ($equipmentLabel).';
}

String _estimateDifficulty({
  required String name,
  required ExerciseType type,
  required String equipment,
}) {
  final normalized = '${name.toLowerCase()} ${equipment.toLowerCase()}';
  if (type == ExerciseType.mobility) {
    return 'Principiante';
  }
  if (normalized.contains('archer') ||
      normalized.contains('pistol') ||
      normalized.contains('one arm') ||
      normalized.contains('single leg')) {
    return 'Avanzado';
  }
  return 'Intermedio';
}

List<String> _defaultCommonMistakes(ExerciseType type) {
  return switch (type) {
    ExerciseType.mobility => const [
        'Forzar el rango más allá de un estiramiento controlado.',
        'Moverse demasiado rápido y perder la respiración.',
        'Compensar con otra zona en lugar de aislar el gesto.',
      ],
    ExerciseType.cardio => const [
        'Empezar demasiado fuerte y perder el ritmo al poco tiempo.',
        'Descuidar la postura mientras sube la fatiga.',
        'No controlar la respiración durante el esfuerzo.',
      ],
    _ => const [
        'Recortar el recorrido de la repetición.',
        'Usar impulso en lugar de tensión muscular.',
        'Perder postura o control al final de la serie.',
      ],
  };
}

String _formatExerciseName(String value) {
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) {
        final lower = part.toLowerCase();
        if (lower == '45°' || lower == '3/4') return part;
        if (lower == 'ez') return 'EZ';
        return '${lower[0].toUpperCase()}${lower.substring(1)}';
      })
      .join(' ');
}

List<String> _buildSearchAliases(
  String sourceName,
  Map<String, String> translations,
) {
  final aliases = <String>{sourceName, ...translations.values};
  final spanish = translations['es'] ?? '';

  if (spanish.contains('press de banca')) {
    aliases.addAll(const ['press banca', 'banca', 'bench press']);
  }
  if (spanish.contains('peso muerto')) {
    aliases.addAll(const ['peso muerto', 'deadlift']);
  }
  if (spanish.contains('sentadilla')) {
    aliases.addAll(const ['sentadilla', 'squat']);
  }
  if (spanish.contains('dominada')) {
    aliases.addAll(const ['dominada', 'pull up', 'pull-up']);
  }
  if (spanish.contains('jalón')) {
    aliases.addAll(const ['jalón', 'jalon', 'pulldown']);
  }
  if (spanish.contains('remo')) {
    aliases.addAll(const ['remo', 'row']);
  }

  return aliases.toList();
}

/// Exposed for unit testing Spanish dataset name translations.
String translateExerciseNameToSpanish(String source) =>
    _spanishExerciseName(source);

String _spanishExerciseName(String source) {
  var translated = source
      .toLowerCase()
      .replaceAll('Â°', '°')
      .replaceAll('(male)', '(hombre)')
      .replaceAll('(female)', '(mujer)')
      .replaceAll('v. ', 'variante ');

  for (final entry in _spanishNamePhrases) {
    final pattern = RegExp(
      '(?<![a-z])${RegExp.escape(entry.key)}(?![a-z])',
    );
    translated = translated.replaceAll(pattern, entry.value);
  }
  for (final entry in _spanishNameTokens) {
    final pattern = RegExp(
      '(?<![a-z])${RegExp.escape(entry.key)}(?![a-z])',
    );
    translated = translated.replaceAll(pattern, entry.value);
  }

  translated = _reorderSpanishExerciseName(translated)
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(' - ', ' ')
      .trim();

  if (translated.isEmpty ||
      RegExp(r'\b(touchers|rollerout|squad\s+stretch)\b', caseSensitive: false)
          .hasMatch(translated)) {
    return _formatExerciseName(source);
  }
  return '${translated[0].toUpperCase()}${translated.substring(1)}';
}

String _reorderSpanishExerciseName(String value) {
  var text = _moveLeadingEquipmentToEnd(value);

  const leadingModifiers = [
    'con agarre ancho',
    'con agarre cerrado',
    'agarre ancho',
    'agarre cerrado',
    'con giro',
    'alterno',
    'de pie',
    'sentado',
    'tumbado',
    'asistido',
    'boca abajo',
    'a una mano',
  ];

  for (var pass = 0; pass < 3; pass++) {
    var changed = false;
    for (final mod in leadingModifiers) {
      final prefix = '$mod ';
      if (text.startsWith(prefix)) {
        final rest = text.substring(prefix.length).trim();
        final match =
            RegExp(r'^(.*?)\s+((?:con|en|desde)\s+.*)$').firstMatch(rest);
        if (match != null) {
          final exerciseName = match.group(1)!;
          final equipPart = match.group(2)!;
          text = '$exerciseName $mod $equipPart';
        } else {
          text = '$rest $mod';
        }
        changed = true;
        break;
      }
    }
    if (!changed) break;
  }

  return text;
}

String _moveLeadingEquipmentToEnd(String value) {
  const equipment = {
    'barra': 'con barra',
    'mancuernas': 'con mancuernas',
    'kettlebell': 'con kettlebell',
    'banda elástica': 'con banda elástica',
    'polea': 'en polea',
    'máquina smith': 'en máquina Smith',
    'máquina': 'en máquina',
    'peso corporal': 'con peso corporal',
  };

  for (final entry in equipment.entries) {
    final prefix = '${entry.key} ';
    if (value.startsWith(prefix)) {
      return '${value.substring(prefix.length)} ${entry.value}';
    }
  }
  return value;
}

final _spanishNamePhrases = <MapEntry<String, String>>[
  // Ejemplos corregidos y expresiones compuestas
  const MapEntry('all fours squad stretch', 'estiramiento de cuádriceps en cuadrupedia'),
  const MapEntry('all fours quad stretch', 'estiramiento de cuádriceps en cuadrupedia'),
  const MapEntry('back and forth step', 'paso adelante y atrás'),
  const MapEntry('twisting chest press', 'press de pecho con giro'),
  const MapEntry('calves stretch', 'estiramiento de gemelos'),
  const MapEntry('calf stretch', 'estiramiento de gemelo'),
  const MapEntry('bench squat', 'sentadilla a banco'),
  const MapEntry('alternate heel touchers', 'toques de talón alternos'),
  const MapEntry('alternate lateral pulldown', 'jalón lateral alterno'),
  const MapEntry('alternating lateral pulldown', 'jalón lateral alterno'),
  const MapEntry('archer pull-up', 'dominada arquero'),
  const MapEntry('archer pull up', 'dominada arquero'),
  const MapEntry('archer push-up', 'flexión arquero'),
  const MapEntry('archer push up', 'flexión arquero'),
  const MapEntry('standing archer', 'arquero de pie'),
  const MapEntry('wheel rollerout', 'rueda abdominal'),
  const MapEntry('ab rollerout', 'rueda abdominal'),
  const MapEntry('rollerout', 'rueda abdominal'),
  const MapEntry('wheel run', 'carrera con rueda'),
  const MapEntry('bear crawl', 'paso del oso (bear crawl)'),
  const MapEntry('bird dog', 'Bird Dog'),
  const MapEntry('dead bug', 'Dead Bug'),
  const MapEntry('turkish get up', 'levantamiento turco (Turkish Get-Up)'),
  const MapEntry('jumping jack', 'Jumping Jacks'),
  const MapEntry('burpee', 'Burpee'),
  const MapEntry('mountain climber', 'escalador (mountain climber)'),
  const MapEntry('farmers walk', 'paseo del granjero (farmer walk)'),
  const MapEntry('farmer\'s walk', 'paseo del granjero (farmer walk)'),
  const MapEntry('(with arm blaster)', 'con soporte de brazos'),
  const MapEntry('(with towel)', 'con toalla'),
  const MapEntry('on exercise ball', 'en fitball'),
  const MapEntry('on stability ball', 'en fitball'),
  const MapEntry('on floor', 'en el suelo'),
  const MapEntry('from bench', 'desde banco'),
  const MapEntry('on bench', 'en banco'),
  const MapEntry('over head', 'sobre la cabeza'),
  const MapEntry('overhead', 'sobre la cabeza'),
  const MapEntry('assisted pull-up', 'dominada asistida'),
  const MapEntry('assisted chin-up', 'dominada supina asistida'),
  const MapEntry('assisted chest dip', 'fondo de pecho asistido'),
  const MapEntry('assisted triceps dip', 'fondo de tríceps asistido'),
  const MapEntry('assisted dip', 'fondo asistido'),
  const MapEntry('assisted sit-up', 'abdominales asistidos'),
  const MapEntry('close-grip bench press', 'press de banca con agarre cerrado'),
  const MapEntry('wide-grip bench press', 'press de banca con agarre ancho'),
  const MapEntry('incline bench press', 'press de banca inclinado'),
  const MapEntry('decline bench press', 'press de banca declinado'),
  const MapEntry('bench press', 'press de banca'),
  const MapEntry('chest press', 'press de pecho'),
  const MapEntry('shoulder press', 'press de hombros'),
  const MapEntry('military press', 'press militar'),
  const MapEntry('overhead press', 'press militar'),
  const MapEntry('bradford press', 'press Bradford'),
  const MapEntry('pallof press', 'press Pallof'),
  const MapEntry('arnold press', 'press Arnold'),
  const MapEntry('front squat', 'sentadilla frontal'),
  const MapEntry('back squat', 'sentadilla trasera'),
  const MapEntry('hack squat', 'sentadilla hack'),
  const MapEntry('box squat', 'sentadilla a caja'),
  const MapEntry('jump squat', 'sentadilla con salto'),
  const MapEntry('split squat', 'sentadilla dividida'),
  const MapEntry('overhead squat', 'sentadilla por encima de la cabeza'),
  const MapEntry('leg press', 'prensa de piernas'),
  const MapEntry('leg extension', 'extensión de piernas'),
  const MapEntry('leg curl', 'curl femoral'),
  const MapEntry('leg raise', 'elevación de piernas'),
  const MapEntry('calf raise', 'elevación de gemelos'),
  const MapEntry('hip thrust', 'empuje de cadera'),
  const MapEntry('hip lift', 'elevación de cadera'),
  const MapEntry('glute bridge', 'puente de glúteos'),
  const MapEntry('hip abduction', 'abducción de cadera'),
  const MapEntry('hip adduction', 'aducción de cadera'),
  const MapEntry('hip internal rotation', 'rotación interna de cadera'),
  const MapEntry('hip external rotation', 'rotación externa de cadera'),
  const MapEntry('romanian deadlift', 'peso muerto rumano'),
  const MapEntry('stiff leg deadlift', 'peso muerto con piernas rígidas'),
  const MapEntry('straight leg deadlift', 'peso muerto con piernas rectas'),
  const MapEntry('sumo deadlift', 'peso muerto sumo'),
  const MapEntry('deadlift', 'peso muerto'),
  const MapEntry('good morning', 'buenos días'),
  const MapEntry('back extension', 'hiperextensión lumbar'),
  const MapEntry('reverse hyperextension', 'hiperextensión inversa'),
  const MapEntry('lat pulldown', 'jalón al pecho'),
  const MapEntry('pull down', 'jalón'),
  const MapEntry('pulldown', 'jalón'),
  const MapEntry('pull-up', 'dominada'),
  const MapEntry('pull up', 'dominada'),
  const MapEntry('chin-up', 'dominada supina'),
  const MapEntry('chin up', 'dominada supina'),
  const MapEntry('push-up', 'flexión'),
  const MapEntry('push up', 'flexión'),
  const MapEntry('triceps dip', 'fondo de tríceps'),
  const MapEntry('chest dip', 'fondo de pecho'),
  const MapEntry('russian twist', 'giro ruso'),
  const MapEntry('bicycle crunch', 'crunch bicicleta'),
  const MapEntry('side crunch', 'crunch lateral'),
  const MapEntry('sit-up', 'abdominal'),
  const MapEntry('crunch', 'crunch abdominal'),
  const MapEntry('v-up', 'abdominal en V'),
  const MapEntry('plank', 'plancha'),
  const MapEntry('lateral raise', 'elevación lateral'),
  const MapEntry('front raise', 'elevación frontal'),
  const MapEntry('rear delt raise', 'elevación de deltoide posterior'),
  const MapEntry('rear delt row', 'remo de deltoide posterior'),
  const MapEntry('face pull', 'face pull'),
  const MapEntry('upright row', 'remo al mentón'),
  const MapEntry('bent over row', 'remo inclinado'),
  const MapEntry('seated row', 'remo sentado'),
  const MapEntry('one arm row', 'remo a una mano'),
  const MapEntry('preacher curl', 'curl predicador'),
  const MapEntry('concentration curl', 'curl de concentración'),
  const MapEntry('hammer curl', 'curl martillo'),
  const MapEntry('reverse curl', 'curl inverso'),
  const MapEntry('wrist curl', 'curl de muñeca'),
  const MapEntry('biceps curl', 'curl de bíceps'),
  const MapEntry('triceps extension', 'extensión de tríceps'),
  const MapEntry('skull crusher', 'rompecráneos'),
  const MapEntry('pull through', 'tirón entre piernas'),
  const MapEntry('step-up', 'subida al banco'),
  const MapEntry('side bend', 'flexión lateral'),
  const MapEntry('toe touch', 'toque de puntas'),
  const MapEntry('ankle circles', 'círculos de tobillo'),
  const MapEntry('air bike', 'Air Bike'),
  const MapEntry('back lever', 'palanca dorsal'),
];

final _spanishNameTokens = <MapEntry<String, String>>[
  const MapEntry('barbell', 'barra'),
  const MapEntry('dumbbell', 'mancuernas'),
  const MapEntry('kettlebell', 'kettlebell'),
  const MapEntry('resistance band', 'banda elástica'),
  const MapEntry('band', 'banda elástica'),
  const MapEntry('cable', 'polea'),
  const MapEntry('lever', 'máquina'),
  const MapEntry('smith', 'máquina smith'),
  const MapEntry('body weight', 'peso corporal'),
  const MapEntry('stability ball', 'fitball'),
  const MapEntry('medicine ball', 'balón medicinal'),
  const MapEntry('exercise ball', 'fitball'),
  const MapEntry('assisted', 'asistido'),
  const MapEntry('alternating', 'alterno'),
  const MapEntry('alternate', 'alterno'),
  const MapEntry('single leg', 'a una pierna'),
  const MapEntry('one leg', 'a una pierna'),
  const MapEntry('two legs', 'a dos piernas'),
  const MapEntry('one arm', 'a una mano'),
  const MapEntry('two arm', 'a dos manos'),
  const MapEntry('close-grip', 'con agarre cerrado'),
  const MapEntry('wide-grip', 'con agarre ancho'),
  const MapEntry('close grip', 'con agarre cerrado'),
  const MapEntry('wide grip', 'con agarre ancho'),
  const MapEntry('twisting', 'con giro'),
  const MapEntry('calves', 'gemelos'),
  const MapEntry('calf', 'gemelo'),
  const MapEntry('underhand', 'agarre supino'),
  const MapEntry('overhand', 'agarre prono'),
  const MapEntry('reverse grip', 'agarre inverso'),
  const MapEntry('neutral grip', 'agarre neutro'),
  const MapEntry('incline', 'inclinado'),
  const MapEntry('decline', 'declinado'),
  const MapEntry('standing', 'de pie'),
  const MapEntry('seated', 'sentado'),
  const MapEntry('lying', 'tumbado'),
  const MapEntry('prone', 'boca abajo'),
  const MapEntry('supine', 'boca arriba'),
  const MapEntry('kneeling', 'de rodillas'),
  const MapEntry('hanging', 'colgado'),
  const MapEntry('floor', 'suelo'),
  const MapEntry('bench', 'banco'),
  const MapEntry('back', 'espalda'),
  const MapEntry('front', 'frontal'),
  const MapEntry('rear', 'posterior'),
  const MapEntry('side', 'lateral'),
  const MapEntry('chest', 'pecho'),
  const MapEntry('shoulder', 'hombro'),
  const MapEntry('biceps', 'bíceps'),
  const MapEntry('triceps', 'tríceps'),
  const MapEntry('glutes', 'glúteos'),
  const MapEntry('gluteus', 'glúteo'),
  const MapEntry('hamstring', 'isquiotibiales'),
  const MapEntry('quadriceps', 'cuádriceps'),
  const MapEntry('quads', 'cuádriceps'),
  const MapEntry('adductor', 'aductor'),
  const MapEntry('abductor', 'abductor'),
  const MapEntry('wrist', 'muñeca'),
  const MapEntry('forearm', 'antebrazo'),
  const MapEntry('shrug', 'encogimiento'),
  const MapEntry('fly', 'aperturas'),
  const MapEntry('row', 'remo'),
  const MapEntry('curl', 'curl'),
  const MapEntry('extension', 'extensión'),
  const MapEntry('raise', 'elevación'),
  const MapEntry('squat', 'sentadilla'),
  const MapEntry('lunge', 'zancada'),
  const MapEntry('rotation', 'rotación'),
  const MapEntry('stretch', 'estiramiento'),
  const MapEntry('jump', 'salto'),
  const MapEntry('twist', 'giro'),
  const MapEntry('press', 'press'),
];

String _formatEquipmentLabel(String value) {
  if (value.trim().isEmpty) {
    return 'Material no especificado';
  }

  const translations = {
    'body weight': 'Peso corporal',
    'cable': 'Polea',
    'leverage machine': 'Máquina guiada',
    'assisted': 'Asistencia externa',
    'medicine ball': 'Balón medicinal',
    'stability ball': 'Fitball',
    'band': 'Banda elástica',
    'barbell': 'Barra',
    'rope': 'Cuerda',
    'dumbbell': 'Mancuernas',
    'ez barbell': 'Barra EZ',
    'sled machine': 'Trineo',
    'upper body ergometer': 'Ergómetro de brazos',
    'kettlebell': 'Kettlebell',
    'olympic barbell': 'Barra olímpica',
    'weighted': 'Con lastre',
    'bosu ball': 'Bosu',
    'resistance band': 'Banda de resistencia',
    'roller': 'Rodillo de espuma',
    'skierg machine': 'Máquina SkiErg',
    'hammer': 'Martillo / maza',
    'smith machine': 'Máquina Smith',
    'wheel roller': 'Rueda abdominal',
    'stationary bike': 'Bicicleta estática',
    'tire': 'Neumático',
    'trap bar': 'Barra hexagonal (Trap bar)',
    'elliptical machine': 'Bicicleta elíptica',
    'stepmill machine': 'Escaladora (Stepmill)',
  };

  final normalized = value.toLowerCase().trim();
  final translated = translations[normalized];
  if (translated != null) {
    return translated;
  }
  return _formatLabel(value);
}

String _formatBodyPartLabel(String value) {
  const labels = {
    'back': 'Espalda',
    'cardio': 'Cardio',
    'chest': 'Pecho',
    'lower arms': 'Antebrazos',
    'lower legs': 'Gemelos',
    'neck': 'Cuello',
    'shoulders': 'Hombros',
    'upper arms': 'Brazos',
    'upper legs': 'Piernas',
    'waist': 'Core',
  };
  return labels[value.toLowerCase().trim()] ?? _formatLabel(value);
}

String _formatMuscleLabel(String value) {
  if (value.trim().isEmpty) return '';
  final normalized = value.toLowerCase().replaceAll('_', ' ').trim();
  const muscleTranslations = {
    'abs': 'Abdominales',
    'abdominals': 'Abdominales',
    'lower abs': 'Abdomen inferior',
    'obliques': 'Oblicuos',
    'core': 'Core',
    'quads': 'Cuádriceps',
    'quadriceps': 'Cuádriceps',
    'hamstrings': 'Isquiotibiales',
    'glutes': 'Glúteos',
    'gluteus': 'Glúteos',
    'calves': 'Gemelos',
    'soleus': 'Sóleo',
    'shins': 'Espinillas',
    'lats': 'Dorsales',
    'latissimus dorsi': 'Dorsal ancho',
    'pectorals': 'Pectorales',
    'upper chest': 'Pectoral superior',
    'chest': 'Pecho',
    'adductors': 'Aductores',
    'abductors': 'Abductores',
    'inner thighs': 'Muslos internos',
    'triceps': 'Tríceps',
    'biceps': 'Bíceps',
    'brachialis': 'Braquial',
    'delts': 'Deltoides',
    'deltoids': 'Deltoides',
    'rear deltoids': 'Deltoides posterior',
    'shoulders': 'Hombros',
    'forearms': 'Antebrazos',
    'lower arms': 'Antebrazos',
    'upper arms': 'Brazos',
    'wrists': 'Muñecas',
    'wrist flexors': 'Flexores de muñeca',
    'wrist extensors': 'Extensores de muñeca',
    'grip muscles': 'Músculos de agarre',
    'hands': 'Manos',
    'traps': 'Trapecios',
    'trapezius': 'Trapecio',
    'upper back': 'Espalda superior',
    'lower back': 'Espalda baja (lumbar)',
    'back': 'Espalda',
    'rhomboids': 'Romboides',
    'serratus anterior': 'Serrato anterior',
    'levator scapulae': 'Elevador de la escápula',
    'spine': 'Columna vertebral',
    'hip flexors': 'Flexores de cadera',
    'groin': 'Ingle',
    'rotator cuff': 'Manguito rotador',
    'ankles': 'Tobillos',
    'ankle stabilizers': 'Estabilizadores del tobillo',
    'feet': 'Pies',
    'neck': 'Cuello',
    'sternocleidomastoid': 'Esternocleidomastoideo',
    'cardiovascular system': 'Sistema cardiovascular',
  };
  return muscleTranslations[normalized] ?? _formatLabel(value);
}

String _formatLabel(String value) {
  final cleaned = value
      .replaceAll('в°', '°')
      .replaceAll('_', ' ')
      .trim();
  if (cleaned.isEmpty) {
    return '';
  }
  return cleaned
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) {
        if (part.length <= 2 || RegExp(r'^\d').hasMatch(part)) {
          return part;
        }
        return '${part[0].toUpperCase()}${part.substring(1)}';
      })
      .join(' ');
}

String _normalize(String value) {
  var normalized = value.toLowerCase().replaceAll('°', '');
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
  };
  replacements.forEach((source, target) {
    normalized = normalized.replaceAll(source, target);
  });
  return normalized.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}
