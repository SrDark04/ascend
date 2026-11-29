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
  pallofPress,
  invertedRow,
  facePull,
  wristCurl,
  wristRoller,
  pinchHold,
  kickbackStanding,
  kickbackQuadruped,
  deadBug,
  superman,
  turkishGetUp,
  lyingLegRaise,
  hollowHold,
  birdDog,
  lSit;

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
    this.approximate = const {},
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
    final rawApprox = json['approximate'] ?? const <Object?>[];
    if (rawApprox is! List || rawApprox.any((e) => e is! String)) {
      throw const FormatException('«approximate» debe ser una lista de ids');
    }
    return ExerciseGuideCatalog(
      version: version,
      patterns: Map.unmodifiable(patterns),
      guides: Map.unmodifiable(guides),
      approximate: Set.unmodifiable(rawApprox.cast<String>()),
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

  /// Ejercicios cuya ilustración es solo una aproximación (el patrón se
  /// parece, pero no es exactamente ese movimiento).
  final Set<String> approximate;

  bool isApproximate(String exerciseId) => approximate.contains(exerciseId);

  MovementPattern? patternFor(String exerciseId) => patterns[exerciseId];
  ExerciseGuide? guideFor(String exerciseId) => guides[exerciseId];
}
