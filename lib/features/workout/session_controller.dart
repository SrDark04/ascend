import 'dart:async';

import 'package:ascend/app/providers.dart';
import 'package:ascend/application/usecases/workout_session.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Borrador de una fila de serie: lo que el usuario está escribiendo.
@immutable
class SetDraft {
  const new({
    required this.key,
    required this.type,
    required this.weightKg,
    required this.reps,
    this.rir,
    this.editingSetId,
    this.savedId,
    this.saving = false,
  });

  /// Identificador local estable de la fila (para claves de widgets).
  final int key;
  final SetType type;
  final double weightKg;
  final int reps;
  final double? rir;

  /// Si corrige una serie ya guardada, su id (la BD no cambia hasta ✓).
  final String? editingSetId;

  /// Serie nueva ya enviada a guardar (UI optimista): se muestra como
  /// completada hasta que la BD la devuelva.
  final String? savedId;

  /// Corrección en vuelo.
  final bool saving;

  bool get isPending => editingSetId == null && savedId == null;

  SetInput get input =>
      SetInput(type: type, weightKg: weightKg, reps: reps, rir: rir);

  SetDraft copyWith({
    SetType? type,
    double? weightKg,
    int? reps,
    double? Function()? rir,
    String? Function()? savedId,
    bool? saving,
  }) => SetDraft(
    key: key,
    type: type ?? this.type,
    weightKg: weightKg ?? this.weightKg,
    reps: reps ?? this.reps,
    rir: rir == null ? this.rir : rir(),
    editingSetId: editingSetId,
    savedId: savedId == null ? this.savedId : savedId(),
    saving: saving ?? this.saving,
  );
}

/// Estado de edición de la sesión activa.
@immutable
class SessionUiState {
  const new({this.sessionId, this.drafts = const {}});

  final String? sessionId;

  /// Borradores por id de ejercicio.
  final Map<String, List<SetDraft>> drafts;

  List<SetDraft> draftsFor(String exerciseId) => drafts[exerciseId] ?? const [];
}

/// Resultado de tocar ✓.
enum SaveOutcome { saved, invalid, sessionClosed, failed }

/// Valores iniciales de la primera serie de un ejercicio.
const defaultWeightKg = 0.0;
const defaultReps = 8;

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionUiState>(SessionController.new);

/// Controla las filas de serie de la sesión en curso.
///
/// Cada ejercicio tiene siempre una fila pendiente al final (copia de la
/// última serie). ✓ guarda la serie en una transacción y, mientras se
/// escribe, la muestra ya como completada (UI optimista).
class SessionController extends Notifier<SessionUiState> {
  int _nextKey = 0;

  /// Cuándo se tocó ✓ en cada serie nueva. Sirve para que el sello se
  /// anime SIEMPRE, aunque la BD responda antes del primer frame y la fila
  /// nazca ya como «de la BD».
  final _loggedAt = <String, DateTime>{};

  /// La serie se acaba de completar (hace menos de un segundo).
  bool isFresh(String setId) {
    final at = _loggedAt[setId];
    if (at == null) return false;
    return ref.read(clockProvider).now().difference(at) <
        const Duration(seconds: 1);
  }

  @override
  SessionUiState build() {
    ref.listen(activeSessionProvider, (_, next) {
      state = _reconcile(state, next.value);
    });
    return _reconcile(
      const SessionUiState(),
      ref.read(activeSessionProvider).value,
    );
  }

  SetDraft _newDraft({SetInput? from}) => SetDraft(
    key: _nextKey++,
    type: from?.type ?? SetType.working,
    weightKg: from?.weightKg ?? defaultWeightKg,
    reps: from?.reps ?? defaultReps,
  );

  /// Pone el estado de edición al día con lo que hay en la BD.
  SessionUiState _reconcile(SessionUiState old, ActiveSession? session) {
    if (session == null) return const SessionUiState();
    final sameSession = old.sessionId == session.id;
    final drafts = <String, List<SetDraft>>{};
    for (final entry in session.entries) {
      final dbIds = {for (final s in entry.sets) s.id};
      var list = [
        for (final d
            in sameSession ? old.draftsFor(entry.exerciseId) : <SetDraft>[])
          // Ya llegó de la BD, o la serie que corregía ya no existe.
          if (!(d.savedId != null && dbIds.contains(d.savedId)) &&
              !(d.editingSetId != null && !dbIds.contains(d.editingSetId)))
            d,
      ];
      if (!list.any((d) => d.isPending)) {
        final last = entry.sets.isEmpty ? null : entry.sets.last.input;
        final lastSaved = list.where((d) => d.savedId != null).lastOrNull;
        list = [...list, _newDraft(from: lastSaved?.input ?? last)];
      }
      drafts[entry.exerciseId] = list;
    }
    return SessionUiState(sessionId: session.id, drafts: drafts);
  }

  void _replace(String exerciseId, int key, SetDraft Function(SetDraft) f) {
    final list = state.draftsFor(exerciseId);
    state = SessionUiState(
      sessionId: state.sessionId,
      drafts: {
        ...state.drafts,
        exerciseId: list.map((d) => d.key == key ? f(d) : d).toList(),
      },
    );
  }

  void _setList(String exerciseId, List<SetDraft> list) {
    state = SessionUiState(
      sessionId: state.sessionId,
      drafts: {...state.drafts, exerciseId: list},
    );
  }

  // --- Cambios de la fila (solo en pantalla; la BD no cambia hasta ✓) ------

  void setType(String exerciseId, int key, SetType type) =>
      _replace(exerciseId, key, (d) => d.copyWith(type: type));

  void setWeight(String exerciseId, int key, double kg) =>
      _replace(exerciseId, key, (d) => d.copyWith(weightKg: kg));

  void setReps(String exerciseId, int key, int reps) =>
      _replace(exerciseId, key, (d) => d.copyWith(reps: reps));

  /// Acepta de un toque los valores de la misma serie de la sesión anterior
  /// (carga, repeticiones y RIR; el tipo de serie no cambia).
  void acceptGhost(String exerciseId, int key, LoggedSet ghost) => _replace(
    exerciseId,
    key,
    (d) => d.copyWith(
      weightKg: ghost.weightKg ?? d.weightKg,
      reps: ghost.reps ?? d.reps,
      rir: () => ghost.rir,
    ),
  );

  /// Elegir el mismo RIR otra vez lo quita.
  void toggleRir(String exerciseId, int key, double rir) => _replace(
    exerciseId,
    key,
    (d) => d.copyWith(rir: () => d.rir == rir ? null : rir),
  );

  /// Abre una serie guardada para corregirla.
  void beginEdit(SessionEntry entry, LoggedSet set) {
    final list = state.draftsFor(entry.exerciseId);
    if (list.any((d) => d.editingSetId == set.id)) return;
    _setList(entry.exerciseId, [
      ...list,
      SetDraft(
        key: _nextKey++,
        type: set.type,
        weightKg: set.weightKg ?? defaultWeightKg,
        reps: set.reps ?? defaultReps,
        rir: set.rir,
        editingSetId: set.id,
      ),
    ]);
  }

  void cancelEdit(String exerciseId, int key) => _setList(exerciseId, [
    for (final d in state.draftsFor(exerciseId))
      if (d.key != key) d,
  ]);

  // --- ✓ -------------------------------------------------------------------

  /// Guarda la fila. La serie nueva aparece al instante como completada y
  /// se añade una fila pendiente nueva; si la escritura falla, vuelve a su
  /// estado anterior.
  Future<SaveOutcome> complete(String exerciseId, int key) async {
    final session = ref.read(activeSessionProvider).value;
    final draft = state
        .draftsFor(exerciseId)
        .where((d) => d.key == key)
        .firstOrNull;
    if (session == null ||
        draft == null ||
        draft.saving ||
        draft.savedId != null) {
      return SaveOutcome.failed;
    }
    final logSet = ref.read(logSetProvider);

    try {
      if (draft.editingSetId != null) {
        _replace(exerciseId, key, (d) => d.copyWith(saving: true));
        final result = await logSet.update(draft.editingSetId!, draft.input);
        if (result is SetSaved) {
          cancelEdit(exerciseId, key);
          return SaveOutcome.saved;
        }
        _replace(exerciseId, key, (d) => d.copyWith(saving: false));
        return _outcome(result);
      }

      final id = ref.read(idGeneratorProvider).next();
      _loggedAt[id] = ref.read(clockProvider).now();
      _setList(exerciseId, [
        ...state
            .draftsFor(exerciseId)
            .map((d) => d.key == key ? d.copyWith(savedId: () => id) : d),
        _newDraft(from: draft.input),
      ]);
      final result = await logSet.execute(
        id: id,
        sessionId: session.id,
        exerciseId: exerciseId,
        input: draft.input,
      );
      if (result is SetSaved) {
        // El descanso arranca solo al completar una serie nueva (RF-04),
        // con el tiempo configurado para el ejercicio (90 s por defecto).
        final entry = session.entries
            .where((e) => e.exerciseId == exerciseId)
            .firstOrNull;
        unawaited(
          ref
              .read(restTimerProvider.notifier)
              .start(
                exerciseId: exerciseId,
                exerciseName: entry?.exerciseName ?? '',
                seconds: entry?.restSeconds,
              ),
        );
        return SaveOutcome.saved;
      }
      _revert(exerciseId, key);
      return _outcome(result);
    } on Object catch (e, s) {
      // Cualquier fallo (no solo Exception) debe deshacer la UI optimista.
      ref.read(appLogProvider).error('No se pudo guardar una serie', e, s);
      if (draft.editingSetId != null) {
        _replace(exerciseId, key, (d) => d.copyWith(saving: false));
      } else {
        _revert(exerciseId, key);
      }
      return SaveOutcome.failed;
    }
  }

  /// Deshace la UI optimista: la fila vuelve a estar pendiente.
  void _revert(String exerciseId, int key) {
    final list = state.draftsFor(exerciseId);
    final reverted = list
        .map((d) => d.key == key ? d.copyWith(savedId: () => null) : d)
        .toList();
    // Se retira la fila pendiente que se había añadido de más.
    final extra = reverted.where((d) => d.isPending && d.key != key).lastOrNull;
    _setList(exerciseId, [
      for (final d in reverted)
        if (d.key != extra?.key) d,
    ]);
  }

  SaveOutcome _outcome(LogSetResult result) => switch (result) {
    SetSaved() => SaveOutcome.saved,
    SetInvalid() => SaveOutcome.invalid,
    SetSessionClosed() => SaveOutcome.sessionClosed,
  };

  /// Elimina una serie guardada (desde su modo de corrección).
  Future<void> deleteSet(String exerciseId, int key, String setId) async {
    cancelEdit(exerciseId, key);
    await ref.read(logSetProvider).delete(setId);
  }
}
