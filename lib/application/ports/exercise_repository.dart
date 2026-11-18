import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';

/// Puerto de la biblioteca de ejercicios. Las lecturas son `Stream` para
/// que la UI se actualice sola al cambiar la BD (Drift `watch()`).
abstract interface class ExerciseRepository {
  /// Todos los ejercicios, incluidos los ocultos/archivados.
  Stream<List<Exercise>> watchExercises();

  /// Grupos musculares en orden anatómico.
  Stream<List<MuscleGroup>> watchMuscles();

  Future<Exercise?> findById(String id);

  /// Aplica el seed por id: inserta lo que falta y actualiza los
  /// ejercicios del seed cuyos datos cambiaron (nombre, equipo, músculos…).
  /// Es idempotente, no toca los ejercicios propios y respeta lo que el
  /// usuario haya ocultado.
  Future<SeedResult> applySeed(ExerciseSeed seed);

  /// Crea un ejercicio propio y devuelve su id.
  Future<String> create(ExerciseDraft draft);

  /// Reemplaza los datos de un ejercicio propio.
  Future<void> update(String id, ExerciseDraft draft);

  /// Oculta/archiva (o restaura) un ejercicio.
  Future<void> setArchived(String id, {required bool archived});
}

/// Fuente del seed (asset JSON en la app; datos fijos en pruebas).
abstract interface class ExerciseSeedSource {
  Future<ExerciseSeed> load();
}

/// Resultado de aplicar el seed.
final class SeedResult {
  const new({required this.added, required this.updated});

  final int added;
  final int updated;

  bool get changed => added > 0 || updated > 0;
}

/// Fuente de las guías de técnica (asset JSON empaquetado).
abstract interface class ExerciseGuideSource {
  Future<ExerciseGuideCatalog> load();
}
