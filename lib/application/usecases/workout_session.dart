import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Empieza una sesión (vacía o con ejercicios). Solo puede haber una en
/// curso: si ya hay una, devuelve su id sin crear otra.
class StartSession {
  const new({required WorkoutRepository repository, required this._clock})
    : _repo = repository;

  final WorkoutRepository _repo;
  final Clock _clock;

  Future<String> execute({List<String> exerciseIds = const []}) async {
    final active = await _repo.watchActiveSession().first;
    if (active != null) return active.id;
    final now = _clock.now();
    return await _repo.startSession(
      startedAt: now,
      localDate: _clock.today(),
      exerciseIds: exerciseIds,
    );
  }
}

/// Crea una sesión nueva con los mismos ejercicios (y orden) de otra.
/// Las series empiezan vacías; los valores «fantasma» llegan en 1.3.
class RepeatSession {
  const new({required WorkoutRepository repository, required this._start})
    : _repo = repository;

  final WorkoutRepository _repo;
  final StartSession _start;

  Future<String> execute(String sourceSessionId) async {
    final ids = await _repo.exerciseIdsOf(sourceSessionId);
    return await _start.execute(exerciseIds: ids);
  }
}

sealed class LogSetResult {
  const new();
}

final class SetSaved extends LogSetResult {
  const new(this.id);
  final String id;
}

final class SetInvalid extends LogSetResult {
  const new(this.errors);
  final Set<SetInputError> errors;
}

/// La sesión ya no está en curso (terminada o descartada).
final class SetSessionClosed extends LogSetResult {
  const new();
}

/// Registrar, corregir y borrar series (RF-03, §5.4).
///
/// Cada ✓ es UNA transacción: o se guarda la serie entera o no se guarda
/// nada, así un cierre forzado nunca deja datos a medias (RNF-05).
class LogSet {
  const new({required WorkoutRepository repository, required this._clock})
    : _repo = repository;

  final WorkoutRepository _repo;
  final Clock _clock;

  /// Valida y guarda. [id] lo genera quien llama (UI optimista).
  Future<LogSetResult> execute({
    required String id,
    required String sessionId,
    required String exerciseId,
    required SetInput input,
  }) async {
    final errors = validateSetInput(input);
    if (errors.isNotEmpty) return SetInvalid(errors);
    final saved = await _repo.logSet(
      LogSetCommand(
        id: id,
        sessionId: sessionId,
        exerciseId: exerciseId,
        input: input,
        completedAt: _clock.now(),
      ),
    );
    return saved ? SetSaved(id) : const SetSessionClosed();
  }

  Future<LogSetResult> update(String setId, SetInput input) async {
    final errors = validateSetInput(input);
    if (errors.isNotEmpty) return SetInvalid(errors);
    final saved = await _repo.updateSet(setId, input);
    return saved ? SetSaved(setId) : const SetSessionClosed();
  }

  Future<void> delete(String setId) => _repo.deleteSet(setId);
}

sealed class FinishResult {
  const new();
}

final class SessionFinished extends FinishResult {
  const new({required this.duration, required this.setCount});
  final Duration duration;
  final int setCount;
}

/// sRPE fuera de 0–10.
final class FinishInvalidRpe extends FinishResult {
  const new();
}

/// No hay ninguna serie: en vez de guardar una sesión vacía se ofrece
/// descartarla.
final class FinishNoSets extends FinishResult {
  const new();
}

final class FinishNotActive extends FinishResult {
  const new();
}

/// Termina la sesión: calcula la duración y guarda el sRPE (0–10, CR-10) y
/// las notas opcionales.
class FinishSession {
  const new({required WorkoutRepository repository, required this._clock})
    : _repo = repository;

  final WorkoutRepository _repo;
  final Clock _clock;

  Future<FinishResult> execute({
    required String sessionId,
    double? sessionRpe,
    String? notes,
  }) async {
    if (!isValidSessionRpe(sessionRpe)) return const FinishInvalidRpe();
    final active = await _repo.watchActiveSession().first;
    if (active == null || active.id != sessionId) {
      return const FinishNotActive();
    }
    if (active.totalSets == 0) return const FinishNoSets();

    final endedAt = _clock.now();
    final trimmed = notes?.trim();
    final ok = await _repo.finishSession(
      sessionId: sessionId,
      endedAt: endedAt,
      sessionRpe: sessionRpe,
      notes: trimmed == null || trimmed.isEmpty ? null : trimmed,
    );
    if (!ok) return const FinishNotActive();
    return SessionFinished(
      duration: sessionDuration(active.startedAt, endedAt),
      setCount: active.totalSets,
    );
  }

  Future<void> discard(String sessionId) => _repo.discardSession(sessionId);
}
