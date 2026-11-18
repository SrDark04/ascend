/// Guías de técnica de los ejercicios (incremento 1.1b). Dart puro.
library;

/// Patrón de movimiento: decide qué ilustración esquemática se muestra.
/// Los nombres coinciden con `tool/illustrations/poses.py`.
enum MovementPattern {
  squat,
  hinge,
  lunge,
  legPress,
  legExtension,
  legCurl,
  hipThrust,
  calfRaise,
  horizontalPush,
  pushUp,
  verticalPush,
  verticalPull,
  verticalPullSeated,
  row,
  rowSeated,
  curl,
  tricepsPushdown,
  tricepsOverhead,
  frontRaise,
  lateralRaise,
  fly,
  shrug,
  hipAbduction,
  hipAdduction,
  pullover,
  dip,
  hangingLegRaise,
  crunch,
  plank,
  hipExtension,
  swing,
  carry,
  pallofPress;

  static MovementPattern? fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// Guía de técnica de un ejercicio. Contenido orientativo.
final class ExerciseGuide {
  const new({
    required this.preparation,
    required this.steps,
    required this.cues,
    required this.commonErrors,
    this.safety,
  });

  final List<String> preparation;
  final List<String> steps;
  final List<String> cues;
  final List<String> commonErrors;
  final String? safety;
}

/// Todas las guías e ilustraciones, por id de ejercicio.
final class ExerciseGuideCatalog {
  const new({
    required this.version,
    required this.patterns,
    required this.guides,
  });

  /// Lee `assets/guides/exercise_guides_es.json`. Lanza [FormatException]
  /// si algo está incompleto.
  factory fromJson(Map<String, Object?> json) {
    final version = json['version'];
    final rawPatterns = json['patterns'];
    final rawGuides = json['guides'];
    if (version is! int || rawPatterns is! Map || rawGuides is! Map) {
      throw const FormatException('Guías sin version/patterns/guides');
    }
    final patterns = <String, MovementPattern>{};
    for (final MapEntry(:key, :value) in rawPatterns.entries) {
      final pattern = MovementPattern.fromName(value as String?);
      if (pattern == null) {
        throw FormatException('Patrón desconocido', '$key: $value');
      }
      patterns[key as String] = pattern;
    }

    List<String> list(Map<Object?, Object?> g, String key, int min) {
      final raw = g[key];
      if (raw is! List || raw.length < min || raw.any((s) => s is! String)) {
        throw FormatException('Guía con «$key» incompleto', g.toString());
      }
      return List.unmodifiable(raw.cast<String>());
    }

    final guides = <String, ExerciseGuide>{};
    for (final MapEntry(:key, :value) in rawGuides.entries) {
      if (value is! Map) throw FormatException('Guía no válida', '$key');
      guides[key as String] = ExerciseGuide(
        preparation: list(value, 'prep', 1),
        steps: list(value, 'steps', 2),
        cues: list(value, 'cues', 1),
        commonErrors: list(value, 'errors', 1),
        safety: value['safety'] as String?,
      );
    }
    return ExerciseGuideCatalog(
      version: version,
      patterns: Map.unmodifiable(patterns),
      guides: Map.unmodifiable(guides),
    );
  }

  static const empty = ExerciseGuideCatalog(
    version: 0,
    patterns: {},
    guides: {},
  );

  final int version;
  final Map<String, MovementPattern> patterns;
  final Map<String, ExerciseGuide> guides;

  MovementPattern? patternFor(String exerciseId) => patterns[exerciseId];
  ExerciseGuide? guideFor(String exerciseId) => guides[exerciseId];
}
