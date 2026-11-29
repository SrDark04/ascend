import 'dart:async';

import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Repositorio de sesiones en memoria para pruebas de UI (Drift real no
/// funciona dentro del reloj simulado de testWidgets; se prueba aparte).
/// Imita las reglas del repositorio real.
class FakeWorkoutRepository implements WorkoutRepository {
  new(this._names);

  final Map<String, String> _names;
  final _changes = StreamController<void>.broadcast(sync: true);
  int _next = 1;

  final _sessions = <_Session>[];
  final _rest = <String, int?>{};

  /// Si es `true`, el próximo `logSet` lanza (para probar el revertido).
  bool failNextLogSet = false;

  /// Cuántas series se han intentado guardar (aunque fallen).
  int logSetCalls = 0;

  /// Si se asigna, `logSet` espera a que se complete (escritura «lenta»).
  Completer<void>? logGate;

  _Session? get _active =>
      _sessions.where((s) => s.endedAt == null && !s.deleted).lastOrNull;

  /// Sesión terminada ya guardada (para «repetir» y para el historial).
  String seedFinished({
    required DateTime startedAt,
    required Duration duration,
    required Map<String, int> setsPerExercise,
    Map<String, List<SetInput>> customSets = const {},
    double? sessionRpe,
    String? notes,
  }) {
    final s =
        _Session(
            id: 'seed-${_next++}',
            startedAt: startedAt,
            localDate: LocalDate.fromDateTime(startedAt),
          )
          ..endedAt = startedAt.add(duration)
          ..rpe = sessionRpe
          ..notes = notes;
    var pos = 0;
    for (final MapEntry(key: exerciseId, value: sets)
        in setsPerExercise.entries) {
      s.entries.add(_Entry('e-${_next++}', exerciseId, pos++));
      final custom = customSets[exerciseId];
      for (var i = 0; i < (custom?.length ?? sets); i++) {
        s.sets.add(
          _Set(
            id: 's-${_next++}',
            exerciseId: exerciseId,
            index: i,
            input:
                custom?[i] ??
                const SetInput(
                  type: SetType.working,
                  weightKg: 50,
                  reps: 8,
                  rir: 2,
                ),
          ),
        );
      }
    }
    _sessions.add(s);
    _notify();
    return s.id;
  }

  void _notify() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  ActiveSession? _snapshot() {
    final s = _active;
    if (s == null) return null;
    final entries = s.entries.where((e) => !e.deleted).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return ActiveSession(
      id: s.id,
      startedAt: s.startedAt,
      localDate: s.localDate,
      entries: [
        for (final e in entries)
          SessionEntry(
            id: e.id,
            exerciseId: e.exerciseId,
            exerciseName: _names[e.exerciseId] ?? e.exerciseId,
            position: e.position,
            restSeconds: _rest[e.exerciseId],
            sets: [
              for (final set
                  in (s.sets
                      .where((x) => x.exerciseId == e.exerciseId && !x.deleted)
                      .toList()
                    ..sort((a, b) => a.index.compareTo(b.index))))
                LoggedSet(
                  id: set.id,
                  setIndex: set.index,
                  type: set.input.type,
                  weightKg: set.input.weightKg,
                  reps: set.input.reps,
                  rir: set.input.rir,
                  completedAt: set.completedAt,
                ),
            ],
          ),
      ],
    );
  }

  /// Lo guardado de la sesión terminada o en curso más reciente (pruebas).
  List<LoggedSet> setsOf(String exerciseId) {
    final s = _sessions.where((x) => !x.deleted).lastOrNull;
    if (s == null) return const [];
    return [
      for (final set in s.sets.where(
        (x) => x.exerciseId == exerciseId && !x.deleted,
      ))
        LoggedSet(
          id: set.id,
          setIndex: set.index,
          type: set.input.type,
          weightKg: set.input.weightKg,
          reps: set.input.reps,
          rir: set.input.rir,
          completedAt: set.completedAt,
        ),
    ];
  }

  /// La sesión más reciente (terminada o no), para comprobar lo guardado.
  ({DateTime? endedAt, double? rpe, String? notes, bool deleted})? get last {
    final s = _sessions.lastOrNull;
    if (s == null) return null;
    return (endedAt: s.endedAt, rpe: s.rpe, notes: s.notes, deleted: s.deleted);
  }

  @override
  Stream<ActiveSession?> watchActiveSession() => _watch(_snapshot);

  @override
  Stream<List<SessionSummary>> watchRecentSessions({int? limit = 20}) =>
      _watch(() {
        final done =
            _sessions.where((s) => s.endedAt != null && !s.deleted).toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return [
          for (final s in (limit == null ? done : done.take(limit)))
            SessionSummary(
              id: s.id,
              localDate: s.localDate,
              startedAt: s.startedAt,
              endedAt: s.endedAt,
              exerciseNames: [
                for (final e
                    in (s.entries.where((e) => !e.deleted).toList()
                      ..sort((a, b) => a.position.compareTo(b.position))))
                  _names[e.exerciseId] ?? e.exerciseId,
              ],
              setCount: s.sets.where((x) => !x.deleted).length,
              volumeKg: setsVolumeKg(_loggedOf(s, null)),
              sessionRpe: s.rpe,
            ),
        ];
      });

  List<LoggedSet> _loggedOf(_Session s, String? exerciseId) {
    final list =
        s.sets
            .where(
              (x) =>
                  !x.deleted &&
                  (exerciseId == null || x.exerciseId == exerciseId),
            )
            .toList()
          ..sort((a, b) => a.index.compareTo(b.index));
    return [
      for (final x in list)
        LoggedSet(
          id: x.id,
          setIndex: x.index,
          type: x.input.type,
          weightKg: x.input.weightKg,
          reps: x.input.reps,
          rir: x.input.rir,
          completedAt: x.completedAt,
        ),
    ];
  }

  List<_Session> get _finished =>
      _sessions.where((s) => s.endedAt != null && !s.deleted).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  @override
  Stream<SessionDetail?> watchSession(String sessionId) => _watch(() {
    final s = _finished.where((x) => x.id == sessionId).firstOrNull;
    if (s == null) return null;
    final entries = s.entries.where((e) => !e.deleted).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return SessionDetail(
      id: s.id,
      localDate: s.localDate,
      startedAt: s.startedAt,
      endedAt: s.endedAt,
      sessionRpe: s.rpe,
      notes: s.notes,
      entries: [
        for (final e in entries)
          SessionEntry(
            id: e.id,
            exerciseId: e.exerciseId,
            exerciseName: _names[e.exerciseId] ?? e.exerciseId,
            position: e.position,
            restSeconds: _rest[e.exerciseId],
            sets: _loggedOf(s, e.exerciseId),
          ),
      ],
    );
  });

  @override
  Stream<List<ExerciseHistoryItem>> watchExercisesWithHistory() => _watch(() {
    final count = <String, int>{};
    final last = <String, LocalDate>{};
    for (final s in _finished) {
      for (final id in {
        for (final x in s.sets.where((x) => !x.deleted)) x.exerciseId,
      }) {
        count[id] = (count[id] ?? 0) + 1;
        last.putIfAbsent(id, () => s.localDate); // _finished: recientes antes
      }
    }
    return [
      for (final id in count.keys)
        ExerciseHistoryItem(
          exerciseId: id,
          name: _names[id] ?? id,
          sessionCount: count[id]!,
          lastDate: last[id]!,
        ),
    ]..sort((a, b) => b.lastDate.compareTo(a.lastDate));
  });

  @override
  Stream<List<ExerciseSessionLog>> watchExerciseHistory(String exerciseId) =>
      _watch(() {
        return [
          for (final s in _finished)
            if (_loggedOf(s, exerciseId).isNotEmpty)
              ExerciseSessionLog(
                sessionId: s.id,
                localDate: s.localDate,
                sets: _loggedOf(s, exerciseId),
              ),
        ];
      });

  @override
  Future<int> discardSessionsWithNotes(String notes) async {
    final hit = _sessions.where((s) => s.notes == notes && !s.deleted).toList();
    for (final s in hit) {
      s.deleted = true;
    }
    _notify();
    return hit.length;
  }

  @override
  Future<Map<String, PreviousPerformance>> previousPerformance(
    List<String> exerciseIds,
  ) async {
    final result = <String, PreviousPerformance>{};
    final done =
        _sessions.where((s) => s.endedAt != null && !s.deleted).toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    for (final id in {...exerciseIds}) {
      for (final s in done) {
        final sets =
            s.sets.where((x) => x.exerciseId == id && !x.deleted).toList()
              ..sort((a, b) => a.index.compareTo(b.index));
        if (sets.isEmpty) continue;
        result[id] = PreviousPerformance(
          localDate: s.localDate,
          sets: [
            for (final x in sets)
              LoggedSet(
                id: x.id,
                setIndex: x.index,
                type: x.input.type,
                weightKg: x.input.weightKg,
                reps: x.input.reps,
                rir: x.input.rir,
                completedAt: x.completedAt,
              ),
          ],
        );
        break;
      }
    }
    return result;
  }

  @override
  Future<void> setExerciseRest(String exerciseId, int? seconds) async {
    _rest[exerciseId] = seconds;
    _notify();
  }

  @override
  Future<List<String>> exerciseIdsOf(String sessionId) async {
    final s = _sessions.firstWhere((x) => x.id == sessionId);
    final entries = s.entries.where((e) => !e.deleted).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return [for (final e in entries) e.exerciseId];
  }

  @override
  Future<String> startSession({
    required DateTime startedAt,
    required LocalDate localDate,
    List<String> exerciseIds = const [],
  }) async {
    final s = _Session(
      id: 'session-${_next++}',
      startedAt: startedAt,
      localDate: localDate,
    );
    _sessions.add(s);
    _addEntries(s, exerciseIds);
    _notify();
    return s.id;
  }

  void _addEntries(_Session s, Iterable<String> exerciseIds) {
    final present = {
      for (final e in s.entries.where((e) => !e.deleted)) e.exerciseId,
    };
    var pos =
        s.entries
            .where((e) => !e.deleted)
            .fold<int>(-1, (m, e) => e.position > m ? e.position : m) +
        1;
    for (final id in {...exerciseIds}.difference(present)) {
      s.entries.add(_Entry('e-${_next++}', id, pos++));
    }
  }

  @override
  Future<void> addExercises(String sessionId, List<String> exerciseIds) async {
    _addEntries(_sessions.firstWhere((s) => s.id == sessionId), exerciseIds);
    _notify();
  }

  @override
  Future<void> removeExercise(String entryId) async {
    for (final s in _sessions) {
      for (final e in s.entries.where((e) => e.id == entryId)) {
        e.deleted = true;
        for (final set in s.sets.where((x) => x.exerciseId == e.exerciseId)) {
          set.deleted = true;
        }
      }
    }
    _notify();
  }

  @override
  Future<void> reorderExercises(
    String sessionId,
    List<String> orderedEntryIds,
  ) async {
    final s = _sessions.firstWhere((x) => x.id == sessionId);
    for (final (i, id) in orderedEntryIds.indexed) {
      s.entries.firstWhere((e) => e.id == id).position = i;
    }
    _notify();
  }

  @override
  Future<bool> logSet(LogSetCommand c) async {
    logSetCalls++;
    await logGate?.future;
    if (failNextLogSet) {
      failNextLogSet = false;
      throw StateError('fallo simulado de escritura');
    }
    final s = _sessions.where((x) => x.id == c.sessionId).firstOrNull;
    if (s == null || s.endedAt != null || s.deleted) return false;
    final index =
        s.sets
            .where((x) => x.exerciseId == c.exerciseId && !x.deleted)
            .fold<int>(-1, (m, x) => x.index > m ? x.index : m) +
        1;
    s.sets.add(
      _Set(
        id: c.id,
        exerciseId: c.exerciseId,
        index: index,
        input: c.input,
        completedAt: c.completedAt,
      ),
    );
    _notify();
    return true;
  }

  @override
  Future<bool> updateSet(String setId, SetInput input) async {
    for (final s in _sessions) {
      for (final set in s.sets.where((x) => x.id == setId && !x.deleted)) {
        if (s.endedAt != null) return false;
        set.input = input;
        _notify();
        return true;
      }
    }
    return false;
  }

  @override
  Future<void> deleteSet(String setId) async {
    for (final s in _sessions) {
      for (final set in s.sets.where((x) => x.id == setId)) {
        set.deleted = true;
      }
    }
    _notify();
  }

  @override
  Future<bool> finishSession({
    required String sessionId,
    required DateTime endedAt,
    double? sessionRpe,
    String? notes,
  }) async {
    final s = _sessions.where((x) => x.id == sessionId).firstOrNull;
    if (s == null || s.endedAt != null || s.deleted) return false;
    s
      ..endedAt = endedAt
      ..rpe = sessionRpe
      ..notes = notes;
    _notify();
    return true;
  }

  @override
  Future<void> discardSession(String sessionId) async {
    _sessions.firstWhere((s) => s.id == sessionId).deleted = true;
    _notify();
  }
}

class _Session {
  new({required this.id, required this.startedAt, required this.localDate});

  final String id;
  final DateTime startedAt;
  final LocalDate localDate;
  DateTime? endedAt;
  double? rpe;
  String? notes;
  bool deleted = false;
  final entries = <_Entry>[];
  final sets = <_Set>[];
}

class _Entry {
  new(this.id, this.exerciseId, this.position);

  final String id;
  final String exerciseId;
  int position;
  bool deleted = false;
}

class _Set {
  new({
    required this.id,
    required this.exerciseId,
    required this.index,
    required this.input,
    this.completedAt,
  });

  final String id;
  final String exerciseId;
  final int index;
  SetInput input;
  final DateTime? completedAt;
  bool deleted = false;
}

/// Atajo para crear comandos de serie en pruebas.
abstract final class LogSetCommandFor {
  static LogSetCommand of(
    String sessionId,
    String exerciseId,
    int reps,
    DateTime at,
  ) => LogSetCommand(
    id: 'set-$reps-$exerciseId-${at.microsecondsSinceEpoch}',
    sessionId: sessionId,
    exerciseId: exerciseId,
    input: SetInput(type: SetType.working, weightKg: 0, reps: reps, rir: null),
    completedAt: at,
  );
}
