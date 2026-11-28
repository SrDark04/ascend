import 'dart:async';

import 'package:ascend/app/providers.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/features/workout/session_controller.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_workout_repository.dart';
import '../../helpers/fakes.dart';

void main() {
  late FakeWorkoutRepository repo;
  late FixedClock clock;
  late FakeLog log;
  late ProviderContainer container;
  late FakeRestNotifier rest;
  late StreamController<DateTime> ticks;

  setUp(() {
    rest = FakeRestNotifier();
    ticks = StreamController<DateTime>.broadcast();
    addTearDown(ticks.close);
    repo = FakeWorkoutRepository({'e1': 'Press', 'e2': 'Remo'});
    clock = FixedClock(DateTime(2026, 11, 19, 18));
    log = FakeLog();
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(UuidV7Generator(clock: clock)),
        appLogProvider.overrideWithValue(log),
        workoutRepositoryProvider.overrideWithValue(repo),
        restNotifierProvider.overrideWithValue(rest),
        restAlertsProvider.overrideWithValue(FakeRestAlerts()),
        restTimerStoreProvider.overrideWithValue(MemoryRestTimerStore()),
        sessionTickProvider.overrideWith((ref) => ticks.stream),
      ],
    );
    addTearDown(container.dispose);
    // Mantiene vivos los providers, como hace la pantalla.
    container
      ..listen(activeSessionProvider, (_, _) {})
      ..listen(sessionControllerProvider, (_, _) {});
  });

  SessionController controller() =>
      container.read(sessionControllerProvider.notifier);
  SessionUiState ui() => container.read(sessionControllerProvider);

  Future<String> start([List<String> ids = const ['e1']]) async {
    final id = await container
        .read(startSessionProvider)
        .execute(exerciseIds: ids);
    await pumpEventQueue();
    return id;
  }

  test('sin sesión no hay borradores', () {
    expect(ui().sessionId, isNull);
    expect(ui().drafts, isEmpty);
  });

  test(
    'cada ejercicio estrena una fila pendiente con valores iniciales',
    () async {
      await start(['e1', 'e2']);
      for (final id in ['e1', 'e2']) {
        final drafts = ui().draftsFor(id);
        expect(drafts, hasLength(1));
        expect(drafts.single.isPending, isTrue);
        expect(drafts.single.weightKg, defaultWeightKg);
        expect(drafts.single.reps, defaultReps);
        expect(drafts.single.type, SetType.working);
        expect(drafts.single.rir, isNull);
      }
    },
  );

  test('los cambios de la fila no tocan la BD hasta ✓', () async {
    await start();
    final key = ui().draftsFor('e1').single.key;
    controller()
      ..setWeight('e1', key, 80)
      ..setReps('e1', key, 5)
      ..setType('e1', key, SetType.drop)
      ..toggleRir('e1', key, 2);
    final draft = ui().draftsFor('e1').single;
    expect(
      (draft.weightKg, draft.reps, draft.type, draft.rir),
      (80.0, 5, SetType.drop, 2.0),
    );
    expect(repo.logSetCalls, 0);
    expect(repo.setsOf('e1'), isEmpty);
  });

  test('tras ✓ la fila siguiente copia la serie (sin RIR)', () async {
    await start();
    final key = ui().draftsFor('e1').single.key;
    controller()
      ..setWeight('e1', key, 62.5)
      ..setReps('e1', key, 6)
      ..setType('e1', key, SetType.backoff)
      ..toggleRir('e1', key, 1);

    expect(await controller().complete('e1', key), SaveOutcome.saved);
    await pumpEventQueue();

    final saved = repo.setsOf('e1').single;
    expect((saved.weightKg, saved.reps, saved.rir), (62.5, 6, 1.0));
    final pending = ui().draftsFor('e1').where((d) => d.isPending).single;
    expect(
      (pending.weightKg, pending.reps, pending.type),
      (62.5, 6, SetType.backoff),
    );
    expect(pending.rir, isNull, reason: 'el esfuerzo es de cada serie');
    expect(
      ui().draftsFor('e1').where((d) => d.savedId != null),
      isEmpty,
      reason: 'la serie ya llegó de la BD',
    );
  });

  test('un ✓ doble no guarda la serie dos veces', () async {
    await start();
    final key = ui().draftsFor('e1').single.key;
    final first = controller().complete('e1', key);
    final second = await controller().complete('e1', key);
    await first;
    await pumpEventQueue();
    expect(second, SaveOutcome.failed);
    expect(repo.logSetCalls, 1);
    expect(repo.setsOf('e1'), hasLength(1));
  });

  test('si falla la escritura vuelve a pendiente, sin filas de más', () async {
    await start();
    final key = ui().draftsFor('e1').single.key;
    repo.failNextLogSet = true;

    expect(await controller().complete('e1', key), SaveOutcome.failed);
    await pumpEventQueue();

    final drafts = ui().draftsFor('e1');
    expect(drafts, hasLength(1));
    expect(drafts.single.isPending, isTrue);
    expect(drafts.single.key, key);
    expect(repo.setsOf('e1'), isEmpty);
    expect(log.entries.single, contains('No se pudo guardar una serie'));
  });

  test(
    'con la sesión cerrada avisa y no deja nada pendiente a medias',
    () async {
      final sid = await start();
      final key = ui().draftsFor('e1').single.key;
      await repo.finishSession(sessionId: sid, endedAt: clock.now());
      // La sesión terminó por otro camino mientras la fila seguía abierta.
      expect(await controller().complete('e1', key), SaveOutcome.failed);
    },
  );

  test('isFresh solo es cierto justo después de completar', () async {
    await start();
    final key = ui().draftsFor('e1').single.key;
    await controller().complete('e1', key);
    await pumpEventQueue();
    final id = repo.setsOf('e1').single.id;
    expect(controller().isFresh(id), isTrue);
    clock.advance(const Duration(seconds: 2));
    expect(controller().isFresh(id), isFalse);
    expect(controller().isFresh('desconocida'), isFalse);
  });

  group('descanso al completar una serie (RF-04)', () {
    RestTimerState rest0() => container.read(restTimerProvider);

    test(
      'arranca solo, con 90 s si el ejercicio no tiene configurado',
      () async {
        await start();
        expect(rest0().isIdle, isTrue);
        final key = ui().draftsFor('e1').single.key;
        await controller().complete('e1', key);
        await pumpEventQueue();

        expect(rest0().isRunning, isTrue);
        expect(rest0().timer!.exerciseId, 'e1');
        expect(rest0().timer!.exerciseName, 'Press');
        expect(rest0().timer!.total, const Duration(seconds: 90));
        expect(rest.scheduled.single.at, rest0().timer!.endsAt);
      },
    );

    test('usa el descanso configurado para ese ejercicio', () async {
      await repo.setExerciseRest('e1', 150);
      await start();
      final key = ui().draftsFor('e1').single.key;
      await controller().complete('e1', key);
      await pumpEventQueue();
      expect(rest0().timer!.total, const Duration(seconds: 150));
    });

    test(
      'al cambiar el descanso del ejercicio, la siguiente serie lo usa',
      () async {
        await start();
        final key = ui().draftsFor('e1').single.key;
        await controller().complete('e1', key);
        await pumpEventQueue();
        expect(rest0().timer!.total, const Duration(seconds: 90));

        await repo.setExerciseRest('e1', 45);
        await pumpEventQueue();
        final next = ui().draftsFor('e1').firstWhere((d) => d.isPending).key;
        await controller().complete('e1', next);
        await pumpEventQueue();
        expect(rest0().timer!.total, const Duration(seconds: 45));
      },
    );

    test('volver al predeterminado (null) vuelve a 90 s', () async {
      await repo.setExerciseRest('e1', 45);
      await repo.setExerciseRest('e1', null);
      await start();
      final key = ui().draftsFor('e1').single.key;
      await controller().complete('e1', key);
      await pumpEventQueue();
      expect(rest0().timer!.total, const Duration(seconds: 90));
    });

    test('los calentamientos también arrancan descanso', () async {
      await start();
      final key = ui().draftsFor('e1').single.key;
      controller().setType('e1', key, SetType.warmup);
      await controller().complete('e1', key);
      await pumpEventQueue();
      expect(rest0().isRunning, isTrue);
    });

    test('corregir una serie ya guardada NO arranca un descanso', () async {
      await start();
      final key = ui().draftsFor('e1').single.key;
      await controller().complete('e1', key);
      await pumpEventQueue();
      await container.read(restTimerProvider.notifier).skip();
      expect(rest0().isIdle, isTrue);

      final entry = (await repo.watchActiveSession().first)!.entries.single;
      controller().beginEdit(entry, entry.sets.single);
      final editKey = ui()
          .draftsFor('e1')
          .firstWhere((d) => d.editingSetId != null)
          .key;
      controller().setReps('e1', editKey, 10);
      await controller().complete('e1', editKey);
      await pumpEventQueue();
      expect(rest0().isIdle, isTrue);
    });

    test('si la serie no se guarda, no hay descanso', () async {
      await start();
      final key = ui().draftsFor('e1').single.key;
      repo.failNextLogSet = true;
      await controller().complete('e1', key);
      await pumpEventQueue();
      expect(rest0().isIdle, isTrue);
      expect(rest.scheduled, isEmpty);
    });
  });

  group('corregir una serie guardada', () {
    Future<(String, LoggedSet)> withOneSet() async {
      await start();
      final key = ui().draftsFor('e1').single.key;
      await controller().complete('e1', key);
      await pumpEventQueue();
      final active = (await repo.watchActiveSession().first)!;
      return (active.id, active.entries.single.sets.single);
    }

    test(
      'beginEdit abre un borrador sin tocar la BD; cancelar lo cierra',
      () async {
        final (_, set) = await withOneSet();
        final entry = (await repo.watchActiveSession().first)!.entries.single;
        controller().beginEdit(entry, set);
        final editing = ui()
            .draftsFor('e1')
            .where((d) => d.editingSetId == set.id);
        expect(editing, hasLength(1));
        controller().beginEdit(entry, set); // idempotente
        expect(
          ui().draftsFor('e1').where((d) => d.editingSetId == set.id),
          hasLength(1),
        );

        controller().cancelEdit('e1', editing.single.key);
        expect(
          ui().draftsFor('e1').where((d) => d.editingSetId != null),
          isEmpty,
        );
        expect(repo.setsOf('e1').single.reps, 8);
      },
    );

    test('✓ sobre la corrección actualiza la misma serie', () async {
      final (_, set) = await withOneSet();
      final entry = (await repo.watchActiveSession().first)!.entries.single;
      controller().beginEdit(entry, set);
      final key = ui()
          .draftsFor('e1')
          .firstWhere((d) => d.editingSetId != null)
          .key;
      controller().setReps('e1', key, 12);
      expect(await controller().complete('e1', key), SaveOutcome.saved);
      await pumpEventQueue();
      final after = repo.setsOf('e1').single;
      expect(after.id, set.id);
      expect(after.reps, 12);
      expect(
        ui().draftsFor('e1').where((d) => d.editingSetId != null),
        isEmpty,
      );
    });

    test('eliminar quita la serie y su borrador', () async {
      final (_, set) = await withOneSet();
      final entry = (await repo.watchActiveSession().first)!.entries.single;
      controller().beginEdit(entry, set);
      final key = ui()
          .draftsFor('e1')
          .firstWhere((d) => d.editingSetId != null)
          .key;
      await controller().deleteSet('e1', key, set.id);
      await pumpEventQueue();
      expect(repo.setsOf('e1'), isEmpty);
      expect(
        ui().draftsFor('e1').where((d) => d.editingSetId != null),
        isEmpty,
      );
    });
  });

  test(
    'al empezar otra sesión se descartan los borradores anteriores',
    () async {
      final first = await start();
      final oldKey = ui().draftsFor('e1').single.key;
      controller().setWeight('e1', oldKey, 100);
      await repo.discardSession(first);
      await pumpEventQueue();
      expect(ui().sessionId, isNull);

      final second = await start(['e1']);
      expect(ui().sessionId, second);
      final fresh = ui().draftsFor('e1').single;
      expect(
        fresh.weightKg,
        defaultWeightKg,
        reason: 'nada del borrador viejo',
      );
    },
  );

  test('añadir un ejercicio a la sesión le crea su fila pendiente', () async {
    final sid = await start();
    await repo.addExercises(sid, ['e2']);
    await pumpEventQueue();
    expect(ui().draftsFor('e2'), hasLength(1));
    expect(ui().draftsFor('e1'), hasLength(1), reason: 'el otro no cambia');
  });

  test(
    'al reabrir con series guardadas, la fila nueva copia la última',
    () async {
      final sid = await start();
      final key = ui().draftsFor('e1').single.key;
      controller()
        ..setWeight('e1', key, 90)
        ..setReps('e1', key, 4);
      await controller().complete('e1', key);
      await pumpEventQueue();

      // «Segunda ejecución»: un contenedor nuevo sobre la misma BD.
      final reopened = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          idGeneratorProvider.overrideWithValue(UuidV7Generator(clock: clock)),
          appLogProvider.overrideWithValue(log),
          workoutRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(reopened.dispose);
      reopened
        ..listen(activeSessionProvider, (_, _) {})
        ..listen(sessionControllerProvider, (_, _) {});
      await pumpEventQueue();

      final state = reopened.read(sessionControllerProvider);
      expect(state.sessionId, sid);
      final pending = state.draftsFor('e1').single;
      expect((pending.weightKg, pending.reps), (90.0, 4));
    },
  );
}
