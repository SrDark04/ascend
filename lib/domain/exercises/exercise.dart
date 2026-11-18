/// Biblioteca de ejercicios (RF-01, RF-02). Dart puro.
library;

/// Equipo necesario. El código se guarda en la BD; el texto viene del ARB.
enum Equipment {
  barbell,
  dumbbell,
  machine,
  smithMachine,
  cable,
  pullupBar,
  bodyweight,
  kettlebell,
  ezBar,
  band,
  other;

  String get code => switch (this) {
    Equipment.ezBar => 'ez_bar',
    Equipment.smithMachine => 'smith_machine',
    Equipment.pullupBar => 'pullup_bar',
    _ => name,
  };

  static Equipment? fromCode(String? code) {
    for (final e in values) {
      if (e.code == code) return e;
    }
    return null;
  }
}

/// Compuesto (varias articulaciones) o aislamiento (§2.1, RF-01).
enum Mechanics {
  compound,
  isolation;

  String get code => name;

  static Mechanics? fromCode(String? code) {
    for (final m in values) {
      if (m.code == code) return m;
    }
    return null;
  }
}

/// Zona del cuerpo de un grupo muscular.
enum MuscleRegion {
  upper,
  lower,
  core;

  static MuscleRegion? fromCode(String? code) {
    for (final r in values) {
      if (r.name == code) return r;
    }
    return null;
  }
}

/// Grupo muscular (pecho, espalda dorsal, …).
final class MuscleGroup {
  const new({
    required this.id,
    required this.name,
    required this.sortOrder,
    this.region,
  });

  final String id;
  final String name;
  final int sortOrder;
  final MuscleRegion? region;
}

/// Ejercicio de la biblioteca: del seed o creado por el usuario.
final class Exercise {
  const new({
    required this.id,
    required this.name,
    required this.primaryMuscleIds,
    this.secondaryMuscleIds = const {},
    this.equipment,
    this.mechanics,
    this.isUnilateral = false,
    this.isCustom = false,
    this.isArchived = false,
    this.techniqueNotes,
  });

  final String id;
  final String name;
  final Equipment? equipment;
  final Mechanics? mechanics;
  final bool isUnilateral;

  /// `true` si lo creó el usuario (editable); `false` si viene del seed
  /// (solo se puede ocultar).
  final bool isCustom;

  /// Oculto (seed) o archivado (propio).
  final bool isArchived;
  final Set<String> primaryMuscleIds;
  final Set<String> secondaryMuscleIds;

  /// Notas de técnica del usuario (solo ejercicios propios).
  final String? techniqueNotes;
}

/// Datos que el usuario escribe al crear o editar un ejercicio propio.
final class ExerciseDraft {
  const new({
    required this.name,
    required this.primaryMuscleIds,
    this.secondaryMuscleIds = const {},
    this.equipment,
    this.mechanics,
    this.isUnilateral = false,
    this.techniqueNotes,
  });

  final String name;
  final Equipment? equipment;
  final Mechanics? mechanics;
  final bool isUnilateral;
  final Set<String> primaryMuscleIds;
  final Set<String> secondaryMuscleIds;
  final String? techniqueNotes;

  /// Nombre sin espacios sobrantes.
  String get cleanName => name.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Notas sin espacios sobrantes en los extremos; `null` si están vacías.
  String? get cleanNotes {
    final notes = techniqueNotes?.trim();
    return notes == null || notes.isEmpty ? null : notes;
  }
}

/// Problemas de validación de un [ExerciseDraft].
enum ExerciseDraftError {
  nameTooShort,
  nameTooLong,
  duplicateName,
  missingEquipment,
  missingMechanics,
  missingPrimaryMuscle,
  muscleBothPrimaryAndSecondary,
  notesTooLong,
}

abstract final class ExerciseRules {
  static const minNameLength = 2;
  static const maxNameLength = 60;
  static const maxNotesLength = 1000;
}

/// Valida un ejercicio propio. [existing] sirve para evitar nombres
/// repetidos (sin distinguir mayúsculas ni tildes); [editingId] excluye al
/// propio ejercicio cuando se edita. Los archivados no cuentan.
Set<ExerciseDraftError> validateExerciseDraft(
  ExerciseDraft draft, {
  Iterable<Exercise> existing = const [],
  String? editingId,
}) {
  final errors = <ExerciseDraftError>{};
  final name = draft.cleanName;
  if (name.length < ExerciseRules.minNameLength) {
    errors.add(ExerciseDraftError.nameTooShort);
  } else if (name.length > ExerciseRules.maxNameLength) {
    errors.add(ExerciseDraftError.nameTooLong);
  } else {
    final key = normalizeForSearch(name);
    final clash = existing.any(
      (e) =>
          e.id != editingId &&
          !e.isArchived &&
          normalizeForSearch(e.name) == key,
    );
    if (clash) errors.add(ExerciseDraftError.duplicateName);
  }
  if (draft.equipment == null) errors.add(ExerciseDraftError.missingEquipment);
  if (draft.mechanics == null) errors.add(ExerciseDraftError.missingMechanics);
  if (draft.primaryMuscleIds.isEmpty) {
    errors.add(ExerciseDraftError.missingPrimaryMuscle);
  }
  if (draft.primaryMuscleIds
      .intersection(draft.secondaryMuscleIds)
      .isNotEmpty) {
    errors.add(ExerciseDraftError.muscleBothPrimaryAndSecondary);
  }
  if ((draft.cleanNotes?.length ?? 0) > ExerciseRules.maxNotesLength) {
    errors.add(ExerciseDraftError.notesTooLong);
  }
  return errors;
}

const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', //
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n', 'ç': 'c',
};

/// Minúsculas, sin tildes y con espacios simples: «Press Francés» y
/// «press frances» se encuentran igual.
String normalizeForSearch(String text) {
  final lower = text.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_accents[ch] ?? ch);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

/// Criterios de la lista de ejercicios.
final class ExerciseFilter {
  const new({
    this.query = '',
    this.muscleIds = const {},
    this.equipment = const {},
    this.includeArchived = false,
  });

  final String query;

  /// Músculos PRIMARIOS buscados (cualquiera de ellos).
  final Set<String> muscleIds;
  final Set<Equipment> equipment;
  final bool includeArchived;

  bool get isEmpty =>
      query.trim().isEmpty &&
      muscleIds.isEmpty &&
      equipment.isEmpty &&
      !includeArchived;

  ExerciseFilter copyWith({
    String? query,
    Set<String>? muscleIds,
    Set<Equipment>? equipment,
    bool? includeArchived,
  }) => ExerciseFilter(
    query: query ?? this.query,
    muscleIds: muscleIds ?? this.muscleIds,
    equipment: equipment ?? this.equipment,
    includeArchived: includeArchived ?? this.includeArchived,
  );
}

/// Aplica [filter] y ordena alfabéticamente (sin tildes). Cada palabra de
/// la búsqueda debe aparecer en el nombre: «banca incl» encuentra
/// «Press de banca inclinado con barra».
List<Exercise> filterExercises(
  Iterable<Exercise> exercises,
  ExerciseFilter filter,
) {
  final words = normalizeForSearch(filter.query)
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();
  return [
    for (final e in exercises)
      if ((filter.includeArchived || !e.isArchived) &&
          (filter.equipment.isEmpty ||
              (e.equipment != null &&
                  filter.equipment.contains(e.equipment))) &&
          (filter.muscleIds.isEmpty ||
              e.primaryMuscleIds.any(filter.muscleIds.contains)) &&
          words.every(normalizeForSearch(e.name).contains))
        e,
  ]..sort(
    (a, b) => normalizeForSearch(a.name).compareTo(normalizeForSearch(b.name)),
  );
}
