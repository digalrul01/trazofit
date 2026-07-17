import 'dart:convert';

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
  static const _assetPath = 'assets/exercises/exercises_dataset.json';
  static const _mediaBaseUrl =
      'https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/main/';

  Future<ExerciseDatasetBundle> load() async {
    final raw = await rootBundle.loadString(_assetPath);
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
    final bodyPart = json['body_part']?.toString() ?? json['category']?.toString() ?? '';
    final equipmentRaw = json['equipment']?.toString() ?? '';
    final targetRaw = json['target']?.toString() ?? '';
    final muscleGroupRaw = json['muscle_group']?.toString() ?? '';
    final secondaryRaw = (json['secondary_muscles'] as List? ?? const [])
        .map((item) => _formatLabel(item.toString()))
        .where((item) => item.isNotEmpty)
        .toList();
    final type = _mapExerciseType(
      name: name,
      bodyPart: bodyPart,
      equipment: equipmentRaw,
    );
    final target = _formatLabel(targetRaw);
    final muscleGroup = _mapMuscleGroup(
      bodyPart: bodyPart,
      target: targetRaw,
      muscleGroup: muscleGroupRaw,
    );
    final translatedInstructions = _extractInstructionSteps(json);

    final enrichedSecondary = <String>[
      if (muscleGroupRaw.trim().isNotEmpty &&
          _formatLabel(muscleGroupRaw) != target)
        _formatLabel(muscleGroupRaw),
      ...secondaryRaw,
    ].toSet().toList();

    final imagePath = json['image']?.toString() ?? '';
    final gifPath = json['gif_url']?.toString() ?? '';

    return Exercise(
      id: json['id']?.toString() ?? '',
      name: _formatExerciseName(name),
      muscleGroup: muscleGroup,
      type: type,
      description: _buildDescription(
        bodyPart: bodyPart,
        target: target,
        equipment: equipmentRaw,
      ),
      equipment: _formatEquipmentLabel(equipmentRaw),
      difficulty: _estimateDifficulty(name: name, type: type, equipment: equipmentRaw),
      bodyPart: bodyPart,
      target: target,
      primaryMuscles: target.isEmpty ? enrichedSecondary.take(1).toList() : [target],
      secondaryMuscles: enrichedSecondary,
      instructions: _defaultInstructions(translatedInstructions),
      instructionStepsByLanguage: translatedInstructions,
      commonMistakes: _defaultCommonMistakes(type),
      mediaLabel: 'Miniatura y GIF técnico del ejercicio',
      imageUrl: imagePath.isEmpty ? '' : '$_mediaBaseUrl$imagePath',
      animationUrl: gifPath.isEmpty ? '' : '$_mediaBaseUrl$gifPath',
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
  required String bodyPart,
  required String target,
  required String muscleGroup,
}) {
  final normalizedBodyPart = bodyPart.toLowerCase().trim();
  final normalizedTarget = target.toLowerCase().trim();
  final normalizedMuscleGroup = muscleGroup.toLowerCase().trim();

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
      return MuscleGroup.calves;
    case 'waist':
      return MuscleGroup.core;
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
}) {
  final zone = _formatBodyPartLabel(bodyPart);
  final targetLabel = target.isEmpty ? 'varios grupos musculares' : target;
  final equipmentLabel = _formatEquipmentLabel(equipment);
  return 'Ejercicio de $zone centrado en $targetLabel. Se realiza con $equipmentLabel y está listo para ver su técnica paso a paso.';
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
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) {
        if (part.length <= 3 && part != '45°' && part != '3/4') {
          return part;
        }
        return '${part[0].toUpperCase()}${part.substring(1)}';
      })
      .join(' ');
}

String _formatEquipmentLabel(String value) {
  if (value.trim().isEmpty) {
    return 'material no especificado';
  }

  const translations = {
    'body weight': 'peso corporal',
    'smith machine': 'máquina Smith',
    'leverage machine': 'máquina guiada',
    'stability ball': 'fitball',
    'ez barbell': 'barra EZ',
    'medicine ball': 'balón medicinal',
    'assisted': 'asistencia externa',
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
    'back': 'espalda',
    'cardio': 'cardio',
    'chest': 'pecho',
    'lower arms': 'antebrazos',
    'lower legs': 'gemelos',
    'neck': 'cuello',
    'shoulders': 'hombros',
    'upper arms': 'brazos',
    'upper legs': 'piernas',
    'waist': 'core',
  };
  return labels[value.toLowerCase().trim()] ?? _formatLabel(value);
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
