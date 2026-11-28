import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:drift/drift.dart';

/// [WorkoutRepository] sobre Drift. Toda escritura es una transacción.
class DriftWorkoutRepository implements WorkoutRepository {
  new({required this._db, required this._clock, required this._ids});

  final AppDatabase _db;
  final Clock _clock;
  final UuidV7Generator _ids;

  // --- Lecturas ------------------------------------------------------------

  @override
  Stream<ActiveSession?> watchActiveSession() {
    final query =
        _db.select(_db.workoutSessions).join([
          leftOuterJoin(
            _db.sessionExercises,
            _db.sessionExercises.sessionId.equalsExp(_db.workoutSessions.id) &
                _db.sessionExercises.deletedAt.isNull(),
          ),
          leftOuterJoin(
            _db.exercises,
            _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
          ),
          leftOuterJoin(
            _db.workoutSets,
            _db.workoutSets.sessionId.equalsExp(_db.workoutSessions.id) &
                _db.workoutSets.exerciseId.equalsExp(
                  _db.sessionExercises.exerciseId,
                ) &
                _db.workoutSets.deletedAt.isNull(),
          ),
        ])..where(
          _db.workoutSessions.endedAt.isNull() &
              _db.workoutSessions.deletedAt.isNull(),
        );
    return query.watch().map(_toActive);
  }

  ActiveSession? _toActive(List<TypedResult> rows) {
    if (rows.isEmpty) return null;
    // Normalmente hay una sola; si hubiera varias, la más reciente.
    final sessions = <String, WorkoutSessionRow>{};
    for (final r in rows) {
      final s = r.readTable(_db.workoutSessions);
      sessions[s.id] = s;
    }
    final session = sessions.values.reduce(
      (a, b) => a.startedAt.isAfter(b.startedAt) ? a : b,
    );

    final entries = <String, SessionExerciseRow>{};
    final names = <String, String>{};
    final rests = <String, int?>{};
    final sets = <String, Map<String, WorkoutSetRow>>{};
    for (final r in rows) {
      if (r.readTable(_db.workoutSessions).id != session.id) continue;
      final entry = r.readTableOrNull(_db.sessionExercises);
      if (entry == null) continue;
      entries[entry.id] = entry;
      final exercise = r.readTable(_db.exercises);
      names[entry.id] = exercise.name;
      rests[entry.id] = exercise.defaultRestS;
      final set = r.readTableOrNull(_db.workoutSets);
      if (set != null) {
        (sets[entry.id] ??= {})[set.id] = set;
      }
    }

    final ordered = entries.values.toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return ActiveSession(
      id: session.id,
      startedAt: session.startedAt,
      localDate: session.localDate,
      entries: [
        for (final e in ordered)
          SessionEntry(
            id: e.id,
            exerciseId: e.exerciseId,
            exerciseName: names[e.id]!,
            position: e.position,
            restSeconds: rests[e.id],
            sets: _loggedSets(sets[e.id]?.values ?? const []),
          ),
      ],
    );
  }

  List<LoggedSet> _loggedSets(Iterable<WorkoutSetRow> rows) {
    final list = rows.toList()
      ..sort((a, b) {
        final byIndex = a.setIndex.compareTo(b.setIndex);
        return byIndex != 0 ? byIndex : a.id.compareTo(b.id);
      });
    return [
      for (final s in list)
        LoggedSet(
          id: s.id,
          setIndex: s.setIndex,
          type: SetType.fromCode(s.setType),
          weightKg: s.weightKg,
          reps: s.reps,
          rir: s.rir,
          completedAt: s.completedAt,
        ),
    ];
  }

  @override
  Stream<List<SessionSummary>> watchRecentSessions({int limit = 20}) {
    final query = _db.select(_db.workoutSessions)
      ..where((s) => s.endedAt.isNotNull() & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
      ..limit(limit);
    return query.watch().asyncMap((sessions) async {
      return [
        for (final s in sessions)
          SessionSummary(
            id: s.id,
            localDate: s.localDate,
            startedAt: s.startedAt,
            endedAt: s.endedAt,
            exerciseNames: await _exerciseNames(s.id),
            setCount: await _setCount(s.id),
          ),
      ];
    });
  }

  Future<List<String>> _exerciseNames(String sessionId) async {
    final query =
        _db.select(_db.sessionExercises).join([
            innerJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
            ),
          ])
          ..where(
            _db.sessionExercises.sessionId.equals(sessionId) &
                _db.sessionExercises.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.asc(_db.sessionExercises.position)]);
    return [for (final r in await query.get()) r.readTable(_db.exercises).name];
  }

  Future<int> _setCount(String sessionId) async {
    final count = _db.workoutSets.id.count();
    final row =
        await (_db.selectOnly(_db.workoutSets)
              ..addColumns([count])
              ..where(
                _db.workoutSets.sessionId.equals(sessionId) &
                    _db.workoutSets.deletedAt.isNull(),
              ))
            .getSingle();
    final total = row.read(count);
    return total ?? 0;
  }

  @override
  Future<Map<String, PreviousPerformance>> previousPerformance(
    List<String> exerciseIds,
  ) async {
    final result = <String, PreviousPerformance>{};
    for (final exerciseId in {...exerciseIds}) {
      // La sesión terminada más reciente con series de este ejercicio.
      final latest =
          await (_db.select(_db.workoutSets).join([
                  innerJoin(
                    _db.workoutSessions,
                    _db.workoutSessions.id.equalsExp(_db.workoutSets.sessionId),
                  ),
                ])
                ..where(
                  _db.workoutSets.exerciseId.equals(exerciseId) &
                      _db.workoutSets.deletedAt.isNull() &
                      _db.workoutSessions.endedAt.isNotNull() &
                      _db.workoutSessions.deletedAt.isNull(),
                )
                ..orderBy([OrderingTerm.desc(_db.workoutSessions.startedAt)])
                ..limit(1))
              .getSingleOrNull();
      if (latest == null) continue;

      final session = latest.readTable(_db.workoutSessions);
      final rows =
          await (_db.select(_db.workoutSets)..where(
                (s) =>
                    s.sessionId.equals(session.id) &
                    s.exerciseId.equals(exerciseId) &
                    s.deletedAt.isNull(),
              ))
              .get();
      result[exerciseId] = PreviousPerformance(
        localDate: session.localDate,
        sets: _loggedSets(rows),
      );
    }
    return result;
  }

  @override
  Future<void> setExerciseRest(String exerciseId, int? seconds) async {
    if (!RestRules.isValidConfigured(seconds)) {
      throw ArgumentError.value(
        seconds,
        'seconds',
        'debe estar entre ${RestRules.minConfiguredSeconds} y '
            '${RestRules.maxConfiguredSeconds} s',
      );
    }
    await (_db.update(
      _db.exercises,
    )..where((e) => e.id.equals(exerciseId))).write(
      ExercisesCompanion(
        defaultRestS: Value(seconds),
        updatedAt: Value(_clock.now()),
      ),
    );
  }

  @override
  Future<List<String>> exerciseIdsOf(String sessionId) async {
    final rows =
        await (_db.select(_db.sessionExercises)
              ..where(
                (e) => e.sessionId.equals(sessionId) & e.deletedAt.isNull(),
              )
              ..orderBy([(e) => OrderingTerm.asc(e.position)]))
            .get();
    return [for (final e in rows) e.exerciseId];
  }

  // --- Escrituras (todas transaccionales) ----------------------------------

  /// Usuario único de la app: se crea la primera vez que hace falta.
  Future<String> _ensureUserId() async {
    final existing =
        await (_db.select(_db.userProfiles)
              ..where((u) => u.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    final now = _clock.now();
    final id = _ids.next();
    await _db
        .into(_db.userProfiles)
        .insert(
          UserProfilesCompanion.insert(id: id, createdAt: now, updatedAt: now),
        );
    return id;
  }

  Future<void> _insertEntries(
    String sessionId,
    Iterable<String> exerciseIds, {
    required int startPosition,
    required DateTime now,
  }) async {
    var position = startPosition;
    for (final exerciseId in exerciseIds) {
      await _db
          .into(_db.sessionExercises)
          .insert(
            SessionExercisesCompanion.insert(
              id: _ids.next(),
              sessionId: sessionId,
              exerciseId: exerciseId,
              position: position++,
              updatedAt: now,
            ),
          );
    }
  }

  @override
  Future<String> startSession({
    required DateTime startedAt,
    required LocalDate localDate,
    List<String> exerciseIds = const [],
  }) {
    return _db.transaction(() async {
      final userId = await _ensureUserId();
      final id = _ids.next();
      final now = _clock.now();
      await _db
          .into(_db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: id,
              userId: userId,
              startedAt: startedAt,
              localDate: localDate,
              updatedAt: now,
            ),
          );
      await _insertEntries(id, {...exerciseIds}, startPosition: 0, now: now);
      return id;
    });
  }

  @override
  Future<void> addExercises(String sessionId, List<String> exerciseIds) {
    return _db.transaction(() async {
      final current =
          await (_db.select(_db.sessionExercises)..where(
                (e) => e.sessionId.equals(sessionId) & e.deletedAt.isNull(),
              ))
              .get();
      final present = {for (final e in current) e.exerciseId};
      final next =
          current.fold<int>(-1, (m, e) => e.position > m ? e.position : m) + 1;
      await _insertEntries(
        sessionId,
        {...exerciseIds}.difference(present),
        startPosition: next,
        now: _clock.now(),
      );
    });
  }

  @override
  Future<void> removeExercise(String entryId) {
    return _db.transaction(() async {
      final entry = await (_db.select(
        _db.sessionExercises,
      )..where((e) => e.id.equals(entryId))).getSingleOrNull();
      if (entry == null) return;
      final now = _clock.now();
      await (_db.update(
        _db.sessionExercises,
      )..where((e) => e.id.equals(entryId))).write(
        SessionExercisesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await (_db.update(_db.workoutSets)..where(
            (s) =>
                s.sessionId.equals(entry.sessionId) &
                s.exerciseId.equals(entry.exerciseId) &
                s.deletedAt.isNull(),
          ))
          .write(
            WorkoutSetsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
          );
    });
  }

  @override
  Future<void> reorderExercises(
    String sessionId,
    List<String> orderedEntryIds,
  ) {
    return _db.transaction(() async {
      final now = _clock.now();
      for (final (i, id) in orderedEntryIds.indexed) {
        await (_db.update(
          _db.sessionExercises,
        )..where((e) => e.id.equals(id) & e.sessionId.equals(sessionId))).write(
          SessionExercisesCompanion(position: Value(i), updatedAt: Value(now)),
        );
      }
    });
  }

  Future<bool> _isActive(String sessionId) async {
    final s = await (_db.select(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).getSingleOrNull();
    return s != null && s.endedAt == null && s.deletedAt == null;
  }

  @override
  Future<bool> logSet(LogSetCommand c) {
    return _db.transaction(() async {
      if (!await _isActive(c.sessionId)) return false;
      final maxCol = _db.workoutSets.setIndex.max();
      final row =
          await (_db.selectOnly(_db.workoutSets)
                ..addColumns([maxCol])
                ..where(
                  _db.workoutSets.sessionId.equals(c.sessionId) &
                      _db.workoutSets.exerciseId.equals(c.exerciseId) &
                      _db.workoutSets.deletedAt.isNull(),
                ))
              .getSingle();
      final index = (row.read(maxCol) ?? -1) + 1;
      final now = _clock.now();
      await _db
          .into(_db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: c.id,
              sessionId: c.sessionId,
              exerciseId: c.exerciseId,
              setIndex: index,
              setType: Value(c.input.type.code),
              weightKg: Value(c.input.weightKg),
              reps: Value(c.input.reps),
              rir: Value(c.input.rir),
              completedAt: Value(c.completedAt),
              updatedAt: now,
            ),
          );
      await (_db.update(_db.workoutSessions)
            ..where((s) => s.id.equals(c.sessionId)))
          .write(WorkoutSessionsCompanion(updatedAt: Value(now)));
      return true;
    });
  }

  @override
  Future<bool> updateSet(String setId, SetInput input) {
    return _db.transaction(() async {
      final set =
          await (_db.select(_db.workoutSets)
                ..where((s) => s.id.equals(setId) & s.deletedAt.isNull()))
              .getSingleOrNull();
      if (set == null || !await _isActive(set.sessionId)) return false;
      await (_db.update(
        _db.workoutSets,
      )..where((s) => s.id.equals(setId))).write(
        WorkoutSetsCompanion(
          setType: Value(input.type.code),
          weightKg: Value(input.weightKg),
          reps: Value(input.reps),
          rir: Value(input.rir),
          updatedAt: Value(_clock.now()),
        ),
      );
      return true;
    });
  }

  @override
  Future<void> deleteSet(String setId) async {
    final now = _clock.now();
    await (_db.update(_db.workoutSets)..where((s) => s.id.equals(setId))).write(
      WorkoutSetsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  @override
  Future<bool> finishSession({
    required String sessionId,
    required DateTime endedAt,
    double? sessionRpe,
    String? notes,
  }) {
    return _db.transaction(() async {
      if (!await _isActive(sessionId)) return false;
      await (_db.update(
        _db.workoutSessions,
      )..where((s) => s.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          endedAt: Value(endedAt),
          sessionRpe: Value(sessionRpe),
          notes: Value(notes),
          updatedAt: Value(_clock.now()),
        ),
      );
      return true;
    });
  }

  @override
  Future<void> discardSession(String sessionId) {
    return _db.transaction(() async {
      final now = _clock.now();
      final deleted = (deletedAt: Value(now), updatedAt: Value(now));
      await (_db.update(
        _db.workoutSessions,
      )..where((s) => s.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          deletedAt: deleted.deletedAt,
          updatedAt: deleted.updatedAt,
        ),
      );
      await (_db.update(
        _db.sessionExercises,
      )..where((e) => e.sessionId.equals(sessionId))).write(
        SessionExercisesCompanion(
          deletedAt: deleted.deletedAt,
          updatedAt: deleted.updatedAt,
        ),
      );
      await (_db.update(
        _db.workoutSets,
      )..where((s) => s.sessionId.equals(sessionId))).write(
        WorkoutSetsCompanion(
          deletedAt: deleted.deletedAt,
          updatedAt: deleted.updatedAt,
        ),
      );
    });
  }
}
