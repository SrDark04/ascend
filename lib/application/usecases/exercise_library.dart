import 'package:ascend/application/ports/app_log.dart';
import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/exercises/exercise.dart';

/// Resultado de guardar un ejercicio propio.
sealed class SaveExerciseResult {
  const new();
}

final class ExerciseSaved extends SaveExerciseResult {
  const new(this.id);
  final String id;
}

final class ExerciseInvalid extends SaveExerciseResult {
  const new(this.errors);
  final Set<ExerciseDraftError> errors;
}

/// El ejercicio pertenece al seed: no se edita, solo se oculta.
final class ExerciseNotEditable extends SaveExerciseResult {
  const new();
}

/// Casos de uso de la biblioteca (RF-01, RF-02).
class ExerciseLibrary {
  const new({required ExerciseRepository repository, required this._log})
    : _repo = repository;

  final ExerciseRepository _repo;
  final AppLog _log;

  /// Carga el seed una vez; es idempotente, así que se puede llamar en
  /// cada arranque sin duplicar nada.
  Future<void> seed(ExerciseSeedSource source) async {
    try {
      final seed = await source.load();
      final result = await _repo.applySeed(seed);
      if (result.changed) {
        _log.info(
          'Seed v${seed.version}: ${result.added} nuevos, '
          '${result.updated} actualizados',
        );
      }
    } on Object catch (e, s) {
      _log.error('No se pudo cargar el seed de ejercicios', e, s);
      rethrow;
    }
  }

  Future<SaveExerciseResult> create(ExerciseDraft draft) async {
    final existing = await _repo.watchExercises().first;
    final errors = validateExerciseDraft(draft, existing: existing);
    if (errors.isNotEmpty) return ExerciseInvalid(errors);
    return ExerciseSaved(await _repo.create(draft));
  }

  Future<SaveExerciseResult> update(String id, ExerciseDraft draft) async {
    final current = await _repo.findById(id);
    if (current == null || !current.isCustom) {
      return const ExerciseNotEditable();
    }
    final existing = await _repo.watchExercises().first;
    final errors = validateExerciseDraft(
      draft,
      existing: existing,
      editingId: id,
    );
    if (errors.isNotEmpty) return ExerciseInvalid(errors);
    await _repo.update(id, draft);
    return ExerciseSaved(id);
  }

  /// Oculta (seed) o archiva (propio). Sus series históricas se conservan.
  Future<void> archive(String id) => _repo.setArchived(id, archived: true);

  Future<void> restore(String id) => _repo.setArchived(id, archived: false);
}
