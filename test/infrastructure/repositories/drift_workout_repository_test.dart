import 'dart:io';

import 'package:ascend/application/usecases/workout_session.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:ascend/infrastructure/repositories/drift_workout_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FixedClock clock;
  late UuidV7Generator ids;
  late DriftWorkoutRepository repo;
  late StartSession start;
  late LogSet logSet;
  late FinishSession finish;

  Future<void> insertExercises(AppDatabase target) async {
    for (final (id, name) in [
      ('e1', 'Press de banca'),
      ('e2', 'Remo con barra'),
      ('e3', 'Sentadilla'),
    ]) {
      await target
          .into(target.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: id,
              name: name,
              updatedAt: DateTime.utc(2026, 11, 19),
            ),
          );
    }
  }

  void wire(AppDatabase target) {
    db = target;
    repo = DriftWorkoutRepository(db: db, clock: clock, ids: ids);
    start = StartSession(repository: repo, clock: clock);
    logSet = LogSet(repository: repo, clock: clock);
    finish = FinishSession(repository: repo, clock: clock);
  }

  setUp(() async {
    clock = FixedClock(DateTime(2026, 11, 19, 18));
    ids = UuidV7Generator(clock: clock);
    wire(AppDatabase(NativeDatabase.memory()));
    await insertExercises(db);
  });
  tearDown(() => db.close());

  const working = SetInput(
    type: SetType.working,
    weightKg: 60,
    reps: 8,
    rir: 2,
  );

  Future<ActiveSession> active() async =>
      (await repo.watchActiveSession().first)!;

  Future<LogSetResult> log(
    String sessionId,
    String exerciseId, [
    SetInput input = working,
  ]) => logSet.execute(
    id: ids.next(),
    sessionId: sessionId,
    exerciseId: exerciseId,
    input: input,
  );

  Future<void> finishWithOneSet() async {
    final sid = (await active()).id;
    await log(sid, 'e1');
    await finish.execute(sessionId: sid);
  }

  group('empezar sesión', () {
    test('sin sesión no hay nada activo', () async {
      expect(await repo.watchActiveSession().first, isNull);
    });

    test('una sesión vacía queda en curso con su fecha local', () async {
      final id = await start.execute();
      final s = await active();
      expect(s.id, id);
      expect(s.entries, isEmpty);
      expect(s.startedAt, DateTime(2026, 11, 19, 18));
      expect(s.localDate.toString(), '2026-11-19');
    });

    test('solo puede haber una en curso', () async {
      final first = await start.execute(exerciseIds: ['e1']);
      final second = await start.execute(exerciseIds: ['e2']);
      expect(second, first);
      expect((await active()).entries.map((e) => e.exerciseId), ['e1']);
    });

    test('con ejercicios los guarda en orden y sin repetir', () async {
      await start.execute(exerciseIds: ['e2', 'e1', 'e2']);
      final s = await active();
      expect(s.entries.map((e) => e.exerciseName), [
        'Remo con barra',
        'Press de banca',
      ]);
      expect(s.entries.map((e) => e.position), [0, 1]);
    });

    test('crea el usuario una sola vez', () async {
      await start.execute();
      await finishWithOneSet();
      await start.execute();
      expect(await db.select(db.userProfiles).get(), hasLength(1));
    });
  });

  group('LogSet', () {
    test('guarda la serie en kg con su hora y la devuelve el stream', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      final result = await log(sid, 'e1');
      expect(result, isA<SetSaved>());

      final set = (await active()).entries.single.sets.single;
      expect(set.weightKg, 60);
      expect(set.reps, 8);
      expect(set.rir, 2);
      expect(set.type, SetType.working);
      expect(set.completedAt, clock.now());
      expect(set.id, (result as SetSaved).id);
    });

    test('el índice crece por ejercicio, de forma independiente', () async {
      final sid = await start.execute(exerciseIds: ['e1', 'e2']);
      await log(sid, 'e1');
      await log(sid, 'e1');
      await log(sid, 'e2');
      await log(sid, 'e1');
      final s = await active();
      expect(s.entries[0].sets.map((x) => x.setIndex), [0, 1, 2]);
      expect(s.entries[1].sets.map((x) => x.setIndex), [0]);
      expect(s.totalSets, 4);
    });

    test('guarda todos los tipos de serie', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      for (final type in SetType.values) {
        await log(
          sid,
          'e1',
          SetInput(type: type, weightKg: 20, reps: 5, rir: null),
        );
      }
      final types = (await active()).entries.single.sets.map((x) => x.type);
      expect(types, SetType.values);
    });

    group('validaciones', () {
      Future<void> expectRejected(SetInput input, SetInputError error) async {
        final sid = await start.execute(exerciseIds: ['e1']);
        final result = await log(sid, 'e1', input);
        expect(result, isA<SetInvalid>());
        expect((result as SetInvalid).errors, contains(error));
        expect(
          (await active()).totalSets,
          0,
          reason: 'una serie inválida no escribe nada',
        );
      }

      test('reps ≥ 1', () async {
        await expectRejected(
          const SetInput(type: SetType.working, weightKg: 60, reps: 0, rir: 2),
          SetInputError.repsTooLow,
        );
      });

      test('kg ≥ 0', () async {
        await expectRejected(
          const SetInput(type: SetType.working, weightKg: -5, reps: 8, rir: 2),
          SetInputError.weightNegative,
        );
      });

      test('RIR entre 0 y 10', () async {
        await expectRejected(
          const SetInput(type: SetType.working, weightKg: 60, reps: 8, rir: 11),
          SetInputError.rirOutOfRange,
        );
      });

      test('peso corporal (0 kg) y RIR 0 sí son válidos', () async {
        final sid = await start.execute(exerciseIds: ['e1']);
        final result = await log(
          sid,
          'e1',
          const SetInput(type: SetType.failure, weightKg: 0, reps: 12, rir: 0),
        );
        expect(result, isA<SetSaved>());
      });
    });

    test('es atómico: si falla la escritura no queda nada a medias', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      final before =
          (await db.select(db.workoutSessions).getSingle()).updatedAt;
      clock.advance(const Duration(minutes: 1));

      // «nope» no existe: la clave foránea hace fallar el INSERT.
      await expectLater(log(sid, 'nope'), throwsA(isA<Exception>()));
      expect(await db.select(db.workoutSets).get(), hasLength(1));
      expect(
        (await db.select(db.workoutSessions).getSingle()).updatedAt,
        before,
        reason: 'la transacción entera se revirtió',
      );
    });

    test('tras terminar la sesión ya no admite series', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      await finish.execute(sessionId: sid);
      expect(await log(sid, 'e1'), isA<SetSessionClosed>());
    });

    test('corregir una serie conserva su id y su posición', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      final second = (await log(sid, 'e1') as SetSaved).id;
      await log(sid, 'e1');

      final result = await logSet.update(
        second,
        const SetInput(type: SetType.drop, weightKg: 45, reps: 10, rir: 0),
      );
      expect(result, isA<SetSaved>());
      final sets = (await active()).entries.single.sets;
      expect(sets.map((s) => s.id).toList()[1], second);
      expect(sets[1].weightKg, 45);
      expect(sets[1].type, SetType.drop);
      expect(sets.map((s) => s.setIndex), [0, 1, 2]);
    });

    test('corregir con valores inválidos no cambia nada', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      final id = (await log(sid, 'e1') as SetSaved).id;
      final result = await logSet.update(
        id,
        const SetInput(type: SetType.working, weightKg: 60, reps: 0, rir: 2),
      );
      expect(result, isA<SetInvalid>());
      expect((await active()).entries.single.sets.single.reps, 8);
    });

    test('borrar una serie es lógico: sigue en la BD con deleted_at', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      final id = (await log(sid, 'e1') as SetSaved).id;
      await logSet.delete(id);
      expect((await active()).totalSets, 0);
      final row = await db.select(db.workoutSets).getSingle();
      expect(row.deletedAt, isNotNull);
    });
  });

  group('ejercicios de la sesión', () {
    test('añadir ejercicios al final, sin repetir los que ya están', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await repo.addExercises(sid, ['e1', 'e3', 'e2']);
      expect((await active()).entries.map((e) => e.exerciseId), [
        'e1',
        'e3',
        'e2',
      ]);
    });

    test('reordenar cambia las posiciones', () async {
      final sid = await start.execute(exerciseIds: ['e1', 'e2', 'e3']);
      final entries = (await active()).entries;
      await repo.reorderExercises(sid, [
        entries[2].id,
        entries[0].id,
        entries[1].id,
      ]);
      expect((await active()).entries.map((e) => e.exerciseId), [
        'e3',
        'e1',
        'e2',
      ]);
    });

    test('quitar un ejercicio descarta también sus series', () async {
      final sid = await start.execute(exerciseIds: ['e1', 'e2']);
      await log(sid, 'e1');
      await log(sid, 'e2');
      final press = (await active()).entries.first;
      await repo.removeExercise(press.id);

      final s = await active();
      expect(s.entries.map((e) => e.exerciseId), ['e2']);
      expect(s.totalSets, 1);
      final removed = await (db.select(
        db.workoutSets,
      )..where((t) => t.exerciseId.equals('e1'))).getSingle();
      expect(removed.deletedAt, isNotNull);
    });

    test(
      'un ejercicio quitado puede volver a añadirse, sin sus series',
      () async {
        final sid = await start.execute(exerciseIds: ['e1']);
        await log(sid, 'e1');
        await repo.removeExercise((await active()).entries.single.id);
        await repo.addExercises(sid, ['e1']);
        final entry = (await active()).entries.single;
        expect(entry.sets, isEmpty);
      },
    );
  });

  group('terminar sesión', () {
    test('sin ninguna serie ofrece descartar en vez de guardar', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      expect(await finish.execute(sessionId: sid), isA<FinishNoSets>());
      expect(await repo.watchActiveSession().first, isNotNull);
    });

    test('calcula la duración y guarda sRPE y notas', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      clock.advance(const Duration(minutes: 52));

      final result = await finish.execute(
        sessionId: sid,
        sessionRpe: 7,
        notes: '  Buen día, subí 2,5 kg.  ',
      );
      expect(result, isA<SessionFinished>());
      expect((result as SessionFinished).duration, const Duration(minutes: 52));
      expect(result.setCount, 1);

      final row = await db.select(db.workoutSessions).getSingle();
      expect(row.endedAt, clock.now());
      expect(row.sessionRpe, 7);
      expect(row.notes, 'Buen día, subí 2,5 kg.');
      expect(await repo.watchActiveSession().first, isNull);
    });

    test(
      'el sRPE y las notas son opcionales; notas en blanco = null',
      () async {
        final sid = await start.execute(exerciseIds: ['e1']);
        await log(sid, 'e1');
        await finish.execute(sessionId: sid, notes: '   ');
        final row = await db.select(db.workoutSessions).getSingle();
        expect(row.sessionRpe, isNull);
        expect(row.notes, isNull);
      },
    );

    test('rechaza un sRPE fuera de 0–10 y no cierra la sesión', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      expect(
        await finish.execute(sessionId: sid, sessionRpe: 11),
        isA<FinishInvalidRpe>(),
      );
      expect(await repo.watchActiveSession().first, isNotNull);
    });

    test('terminar dos veces no hace nada la segunda', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      await finish.execute(sessionId: sid);
      expect(await finish.execute(sessionId: sid), isA<FinishNotActive>());
    });

    test('descartar deja la sesión sin rastro visible', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      await log(sid, 'e1');
      await finish.discard(sid);
      expect(await repo.watchActiveSession().first, isNull);
      expect(await repo.watchRecentSessions().first, isEmpty);
      final row = await db.select(db.workoutSessions).getSingle();
      expect(row.deletedAt, isNotNull);
    });
  });

  group('repetir una sesión anterior', () {
    test(
      'crea una sesión nueva con los mismos ejercicios y sin series',
      () async {
        final first = await start.execute(exerciseIds: ['e2', 'e1']);
        await log(first, 'e2');
        await log(first, 'e1');
        clock.advance(const Duration(minutes: 40));
        await finish.execute(sessionId: first, sessionRpe: 6);

        final summaries = await repo.watchRecentSessions().first;
        expect(summaries.single.exerciseNames, [
          'Remo con barra',
          'Press de banca',
        ]);
        expect(summaries.single.setCount, 2);
        expect(summaries.single.duration, const Duration(minutes: 40));

        clock.advance(const Duration(days: 2));
        final second = await RepeatSession(
          repository: repo,
          start: start,
        ).execute(first);
        expect(second, isNot(first));
        final s = await active();
        expect(s.entries.map((e) => e.exerciseName), [
          'Remo con barra',
          'Press de banca',
        ]);
        expect(s.totalSets, 0);
        expect(s.localDate.toString(), '2026-11-21');
      },
    );

    test(
      'las sesiones recientes salen de la más nueva a la más antigua',
      () async {
        for (var i = 0; i < 3; i++) {
          final sid = await start.execute(exerciseIds: ['e1']);
          await log(sid, 'e1');
          await finish.execute(sessionId: sid);
          clock.advance(const Duration(days: 1));
        }
        final list = await repo.watchRecentSessions(limit: 2).first;
        expect(list, hasLength(2));
        expect(list.first.startedAt.isAfter(list.last.startedAt), isTrue);
      },
    );
  });

  group('sesión anterior (valores «fantasma»)', () {
    /// Registra y termina una sesión; devuelve su id.
    Future<String> doneSession(
      Map<String, List<(double, int, double?)>> sets, {
      Duration after = const Duration(days: 1),
    }) async {
      final sid = await start.execute(exerciseIds: sets.keys.toList());
      for (final MapEntry(key: exerciseId, value: list) in sets.entries) {
        for (final (kg, reps, rir) in list) {
          await log(
            sid,
            exerciseId,
            SetInput(type: SetType.working, weightKg: kg, reps: reps, rir: rir),
          );
        }
      }
      await finish.execute(sessionId: sid);
      clock.advance(after);
      return sid;
    }

    test('sin historial no hay nada', () async {
      expect(await repo.previousPerformance(['e1']), isEmpty);
      await start.execute(exerciseIds: ['e1']);
      expect(
        await repo.previousPerformance(['e1']),
        isEmpty,
        reason: 'la sesión en curso no cuenta',
      );
    });

    test(
      'devuelve las series de la última sesión terminada, en orden',
      () async {
        await doneSession({
          'e1': [(50, 10, null)],
        });
        await doneSession({
          'e1': [(60, 8, 2), (62.5, 6, 1), (62.5, 5, 0)],
        });

        final prev = (await repo.previousPerformance(['e1']))['e1']!;
        expect(prev.sets.map((s) => (s.weightKg, s.reps, s.rir)), [
          (60.0, 8, 2.0),
          (62.5, 6, 1.0),
          (62.5, 5, 0.0),
        ]);
        expect(prev.localDate.toString(), '2026-11-20');
        expect(prev.setAt(1)!.weightKg, 62.5);
        expect(prev.setAt(3), isNull);
      },
    );

    test(
      'ignora la sesión en curso aunque tenga series del ejercicio',
      () async {
        await doneSession({
          'e1': [(60, 8, 2)],
        });
        final sid = await start.execute(exerciseIds: ['e1']);
        await log(
          sid,
          'e1',
          const SetInput(type: SetType.working, weightKg: 99, reps: 3, rir: 0),
        );

        final prev = (await repo.previousPerformance(['e1']))['e1']!;
        expect(prev.sets.single.weightKg, 60);
      },
    );

    test('ignora sesiones descartadas y series borradas', () async {
      await doneSession({
        'e1': [(60, 8, 2), (65, 5, 1)],
      });
      // Una sesión posterior terminada y luego descartada.
      final discarded = await doneSession({
        'e1': [(100, 3, 0)],
      });
      await finish.discard(discarded);
      // Y se borra una serie de la buena.
      final good = await repo.previousPerformance(['e1']);
      await logSet.delete(good['e1']!.sets.last.id);

      final prev = (await repo.previousPerformance(['e1']))['e1']!;
      expect(prev.sets.map((s) => s.weightKg), [60.0]);
    });

    test(
      'un ejercicio que faltó la última vez usa la última sesión que lo tuvo',
      () async {
        await doneSession({
          'e1': [(60, 8, 2)],
          'e2': [(40, 10, null)],
        });
        await doneSession({
          'e1': [(65, 6, 1)],
        }); // e2 no se hizo esta vez

        final prev = await repo.previousPerformance(['e1', 'e2']);
        expect(prev['e1']!.sets.single.weightKg, 65);
        expect(prev['e2']!.sets.single.weightKg, 40);
        expect(prev['e1']!.localDate.isAfter(prev['e2']!.localDate), isTrue);
      },
    );

    test(
      'no mezcla ejercicios y un ejercicio sin historial no aparece',
      () async {
        await doneSession({
          'e1': [(60, 8, 2)],
        });
        final prev = await repo.previousPerformance(['e1', 'e3']);
        expect(prev.keys, ['e1']);
      },
    );

    test('la mejor serie y el e1RM salen de lo guardado', () async {
      await doneSession({
        'e1': [(100, 5, 2), (60, 10, null)],
      });
      final prev = (await repo.previousPerformance(['e1']))['e1']!;
      expect(prev.best!.weightKg, 100);
      expect(prev.bestE1rm, closeTo(121.7, 0.05));
    });
  });

  group('historial (RF-05)', () {
    /// Entrena y termina una sesión; devuelve su id. El reloj avanza
    /// [afterDays] días antes de empezar.
    Future<String> trained(
      Map<String, List<SetInput>> byExercise, {
      int afterDays = 1,
      double? rpe,
      String? notes,
    }) async {
      clock.advance(Duration(days: afterDays));
      final sid = await start.execute(exerciseIds: byExercise.keys.toList());
      for (final MapEntry(key: exerciseId, value: sets) in byExercise.entries) {
        for (final input in sets) {
          await log(sid, exerciseId, input);
        }
      }
      clock.advance(const Duration(minutes: 50));
      await finish.execute(sessionId: sid, sessionRpe: rpe, notes: notes);
      return sid;
    }

    const warmup = SetInput(
      type: SetType.warmup,
      weightKg: 30,
      reps: 10,
      rir: null,
    );

    test('lista todas las sesiones terminadas, la última primero', () async {
      final a = await trained({
        'e1': [working],
      });
      final b = await trained({
        'e2': [working, working],
      });
      final c = await trained({
        'e1': [working],
      });
      final all = await repo.watchRecentSessions(limit: null).first;
      expect(all.map((s) => s.id), [c, b, a]);
      expect(
        (await repo.watchRecentSessions(limit: 2).first).map((s) => s.id),
        [c, b],
      );
    });

    test(
      'resumen: ejercicios en orden, series, volumen sin calentar y sRPE',
      () async {
        await trained({
          'e2': [working],
          'e1': [warmup, working, working],
        }, rpe: 7.5);
        final s = (await repo.watchRecentSessions(limit: null).first).single;
        expect(s.exerciseNames, ['Remo con barra', 'Press de banca']);
        expect(s.setCount, 4);
        expect(s.volumeKg, 60 * 8 * 3, reason: 'sin el calentamiento');
        expect(s.sessionRpe, 7.5);
        expect(s.duration, const Duration(minutes: 50));
      },
    );

    test('no incluye la sesión en curso ni las descartadas', () async {
      final done = await trained({
        'e1': [working],
      });
      final dropped = await trained({
        'e2': [working],
      });
      await repo.discardSession(dropped);
      await start.execute(exerciseIds: ['e3']); // en curso
      final all = await repo.watchRecentSessions(limit: null).first;
      expect(all.map((s) => s.id), [done]);
    });

    test('las series borradas no cuentan en series ni volumen', () async {
      final sid = await start.execute(exerciseIds: ['e1']);
      final first = (await log(sid, 'e1')) as SetSaved;
      await log(sid, 'e1');
      await repo.deleteSet(first.id);
      await finish.execute(sessionId: sid);
      final s = (await repo.watchRecentSessions(limit: null).first).single;
      expect(s.setCount, 1);
      expect(s.volumeKg, 480);
    });

    test('el stream se actualiza al terminar una sesión', () async {
      final seen = <int>[];
      final sub = repo
          .watchRecentSessions(limit: null)
          .listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await trained({
        'e1': [working],
      });
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, 0);
      expect(seen.last, 1);
    });

    test('detalle: ejercicios, series, notas y sRPE', () async {
      final sid = await trained(
        {
          'e1': [warmup, working],
          'e2': [working],
        },
        rpe: 8,
        notes: 'Buen día',
      );
      final d = (await repo.watchSession(sid).first)!;
      expect(d.localDate.toString(), '2026-11-20');
      expect(d.sessionRpe, 8);
      expect(d.notes, 'Buen día');
      expect(d.duration, const Duration(minutes: 50));
      expect(d.entries.map((e) => e.exerciseName), [
        'Press de banca',
        'Remo con barra',
      ]);
      expect(d.entries.first.sets.map((s) => s.type), [
        SetType.warmup,
        SetType.working,
      ]);
      expect(d.entries.last.sets.single.weightKg, 60);
      expect(d.totalSets, 3);
      expect(d.volumeKg, 480 + 480);
    });

    test('detalle: null si no existe, sigue en curso o se descartó', () async {
      expect(await repo.watchSession('nada').first, isNull);
      final live = await start.execute(exerciseIds: ['e1']);
      expect(await repo.watchSession(live).first, isNull);
      await log(live, 'e1');
      await finish.execute(sessionId: live);
      expect(await repo.watchSession(live).first, isNotNull);
      await repo.discardSession(live);
      expect(await repo.watchSession(live).first, isNull);
    });

    test('detalle: emite null cuando se descarta mientras se mira', () async {
      final sid = await trained({
        'e1': [working],
      });
      final seen = <bool>[];
      final sub = repo.watchSession(sid).listen((d) => seen.add(d != null));
      await pumpEventQueue();
      await repo.discardSession(sid);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [true, false]);
    });

    test(
      'historial de un ejercicio: por sesión, la más reciente primero',
      () async {
        final a = await trained({
          'e1': [working],
          'e2': [working],
        });
        final b = await trained({
          'e1': [warmup, working, working],
        });
        await trained({
          'e2': [working],
        }); // otro ejercicio
        final logs = await repo.watchExerciseHistory('e1').first;
        expect(logs.map((l) => l.sessionId), [b, a]);
        expect(logs.first.sets, hasLength(3));
        expect(logs.last.sets, hasLength(1));
        expect(logs.first.localDate.toString(), '2026-11-21');
        expect(logs.first.bestE1rm, isNotNull);
      },
    );

    test(
      'historial de un ejercicio ignora en curso, descartadas y borradas',
      () async {
        final keep = await trained({
          'e1': [working],
        });
        final dropped = await trained({
          'e1': [working],
        });
        await repo.discardSession(dropped);
        final live = await start.execute(exerciseIds: ['e1']);
        await log(live, 'e1');
        final logs = await repo.watchExerciseHistory('e1').first;
        expect(logs.map((l) => l.sessionId), [keep]);
        expect(await repo.watchExerciseHistory('e3').first, isEmpty);
      },
    );

    test('ejercicios con historial: sesiones, última fecha y orden', () async {
      await trained({
        'e1': [working],
        'e2': [working],
      });
      await trained({
        'e1': [working, working],
      });
      await trained({
        'e3': [working],
      });
      final items = await repo.watchExercisesWithHistory().first;
      expect(items.map((i) => i.name), [
        'Sentadilla',
        'Press de banca',
        'Remo con barra',
      ], reason: 'el último entrenado primero');
      final press = items.firstWhere((i) => i.exerciseId == 'e1');
      expect(press.sessionCount, 2, reason: 'sesiones, no series');
      expect(press.lastDate.toString(), '2026-11-21');
      final row = items.firstWhere((i) => i.exerciseId == 'e2');
      expect(row.sessionCount, 1);
      expect(row.lastDate.toString(), '2026-11-20');
    });

    test('ejercicios con historial no incluye sesiones descartadas', () async {
      final sid = await trained({
        'e3': [working],
      });
      await repo.discardSession(sid);
      expect(await repo.watchExercisesWithHistory().first, isEmpty);
    });

    test('descartar por notas solo quita las sesiones marcadas', () async {
      final real = await trained({
        'e1': [working],
      }, notes: 'mi nota');
      await trained({
        'e1': [working],
      }, notes: 'marca');
      await trained({
        'e2': [working],
      }, notes: 'marca');
      expect(await repo.discardSessionsWithNotes('marca'), 2);
      expect(await repo.discardSessionsWithNotes('marca'), 0);
      final left = await repo.watchRecentSessions(limit: null).first;
      expect(left.map((s) => s.id), [real]);
      expect(await repo.watchExerciseHistory('e2').first, isEmpty);
    });
  });

  group('descanso por ejercicio (RF-04)', () {
    test(
      'sin configurar, la entrada no trae descanso (usa el de 90 s)',
      () async {
        await start.execute(exerciseIds: ['e1']);
        expect((await active()).entries.single.restSeconds, isNull);
      },
    );

    test('se guarda por ejercicio y llega a la sesión en curso', () async {
      await start.execute(exerciseIds: ['e1', 'e2']);
      await repo.setExerciseRest('e1', 150);

      final entries = (await active()).entries;
      expect(entries.firstWhere((e) => e.exerciseId == 'e1').restSeconds, 150);
      expect(
        entries.firstWhere((e) => e.exerciseId == 'e2').restSeconds,
        isNull,
        reason: 'los demás ejercicios no cambian',
      );
    });

    test('el stream de la sesión se actualiza al cambiarlo', () async {
      await start.execute(exerciseIds: ['e1']);
      final values = <int?>[];
      final sub = repo.watchActiveSession().listen(
        (s) => values.add(s?.entries.single.restSeconds),
      );
      await pumpEventQueue();
      await repo.setExerciseRest('e1', 60);
      await pumpEventQueue();
      await sub.cancel();
      expect(values, [null, 60]);
    });

    test('null vuelve al predeterminado', () async {
      await start.execute(exerciseIds: ['e1']);
      await repo.setExerciseRest('e1', 120);
      await repo.setExerciseRest('e1', null);
      expect((await active()).entries.single.restSeconds, isNull);
    });

    test('acepta de 15 a 600 s y rechaza lo demás sin tocar nada', () async {
      await start.execute(exerciseIds: ['e1']);
      for (final ok in [15, 90, 600]) {
        await repo.setExerciseRest('e1', ok);
        expect((await active()).entries.single.restSeconds, ok);
      }
      for (final bad in [0, 14, 601, -30]) {
        await expectLater(
          repo.setExerciseRest('e1', bad),
          throwsArgumentError,
          reason: '$bad',
        );
      }
      expect((await active()).entries.single.restSeconds, 600);
    });

    test('anota updated_at del ejercicio', () async {
      final before = clock.now();
      clock.advance(const Duration(minutes: 3));
      await repo.setExerciseRest('e1', 75);
      final row = await (db.select(
        db.exercises,
      )..where((e) => e.id.equals('e1'))).getSingle();
      expect(row.updatedAt.isAfter(before), isTrue);
      expect(row.defaultRestS, 75);
    });
  });

  group('recuperación tras un cierre forzado (RNF-05)', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('ascend_session_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('la sesión en curso y sus series vuelven al reabrir la BD', () async {
      final file = File('${dir.path}/ascend_test.db');

      // «Primera ejecución»: se registran series y la app muere sin cerrar
      // la sesión (no se llama a finish ni a discard).
      var first = AppDatabase(NativeDatabase(file));
      await insertExercises(first);
      wire(first);
      final sid = await start.execute(exerciseIds: ['e1', 'e2']);
      await log(sid, 'e1');
      await log(
        sid,
        'e1',
        const SetInput(type: SetType.failure, weightKg: 65, reps: 5, rir: 0),
      );
      await log(sid, 'e2');
      final startedAt = (await active()).startedAt;
      await first.close();

      // «Segunda ejecución»: otra conexión al mismo archivo, horas después.
      clock.advance(const Duration(hours: 1, minutes: 5));
      first = AppDatabase(NativeDatabase(file));
      wire(first);

      final recovered = await active();
      expect(recovered.id, sid);
      expect(recovered.startedAt, startedAt);
      expect(recovered.totalSets, 3);
      expect(recovered.entries.first.sets.map((s) => s.weightKg), [60, 65]);
      expect(recovered.entries.first.sets.last.type, SetType.failure);
      expect(
        recovered.elapsed(clock.now()),
        const Duration(hours: 1, minutes: 5),
        reason: 'el tiempo sigue corriendo desde el inicio real',
      );

      // Y se puede seguir registrando y terminar con normalidad.
      expect(await log(sid, 'e2'), isA<SetSaved>());
      expect(
        await finish.execute(sessionId: sid, sessionRpe: 8),
        isA<SessionFinished>(),
      );
    });
  });
}
