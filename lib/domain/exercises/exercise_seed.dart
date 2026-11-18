import 'package:ascend/domain/exercises/exercise.dart';

/// Contenido de `assets/seeds/exercises.json`, ya validado.
final class ExerciseSeed {
  const new({
    required this.version,
    required this.muscles,
    required this.exercises,
  });

  /// Lee el JSON decodificado. Lanza [FormatException] si es incoherente:
  /// un seed defectuoso nunca debe llegar a la BD a medias.
  factory fromJson(Map<String, Object?> json) {
    final version = json['version'];
    final rawMuscles = json['muscles'];
    final rawExercises = json['exercises'];
    if (version is! int || rawMuscles is! List || rawExercises is! List) {
      throw const FormatException('Seed sin version/muscles/exercises');
    }

    final idByCode = <String, String>{};
    final muscles = <MuscleGroup>[];
    for (final (i, raw) in rawMuscles.indexed) {
      final m = _map(raw, 'muscles[$i]');
      final code = _string(m, 'code');
      final muscle = MuscleGroup(
        id: _string(m, 'id'),
        name: _string(m, 'name'),
        region: MuscleRegion.fromCode(m['region'] as String?),
        sortOrder: i,
      );
      if (idByCode.containsKey(code)) {
        throw FormatException('Músculo repetido', code);
      }
      idByCode[code] = muscle.id;
      muscles.add(muscle);
    }

    Set<String> musclesFor(Map<String, Object?> e, String key) {
      final list = (e[key] as List?) ?? const [];
      return {
        for (final code in list)
          idByCode[code] ??
              (throw FormatException('Músculo desconocido en $key', code)),
      };
    }

    final exercises = <Exercise>[];
    for (final (i, raw) in rawExercises.indexed) {
      final e = _map(raw, 'exercises[$i]');
      final name = _string(e, 'name');
      final equipment = Equipment.fromCode(e['equipment'] as String?);
      final mechanics = Mechanics.fromCode(e['mechanics'] as String?);
      if (equipment == null || mechanics == null) {
        throw FormatException('Equipo o mecánica no válidos', name);
      }
      final primary = musclesFor(e, 'primary');
      final secondary = musclesFor(e, 'secondary');
      if (primary.isEmpty || primary.intersection(secondary).isNotEmpty) {
        throw FormatException('Músculos incoherentes', name);
      }
      exercises.add(
        Exercise(
          id: _string(e, 'id'),
          name: name,
          equipment: equipment,
          mechanics: mechanics,
          isUnilateral: e['unilateral'] == true,
          primaryMuscleIds: primary,
          secondaryMuscleIds: secondary,
        ),
      );
    }
    final ids = {...muscles.map((m) => m.id), ...exercises.map((e) => e.id)};
    if (ids.length != muscles.length + exercises.length) {
      throw const FormatException('Hay id repetidos en el seed');
    }
    return ExerciseSeed(
      version: version,
      muscles: muscles,
      exercises: exercises,
    );
  }

  final int version;
  final List<MuscleGroup> muscles;
  final List<Exercise> exercises;

  static Map<String, Object?> _map(Object? raw, String where) {
    if (raw is Map<String, Object?>) return raw;
    throw FormatException('Se esperaba un objeto', where);
  }

  static String _string(Map<String, Object?> m, String key) {
    final v = m[key];
    if (v is String && v.trim().isNotEmpty) return v;
    throw FormatException('Falta «$key»', m.toString());
  }
}
