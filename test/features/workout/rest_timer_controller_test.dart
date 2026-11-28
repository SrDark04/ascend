import 'dart:async';

import 'package:ascend/app/providers.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_workout_repository.dart';
import '../../helpers/fakes.dart';

void main() {
  late FixedClock clock;
  late FakeRestNotifier notifier;
  late FakeRestAlerts alerts;
  late MemoryRestTimerStore store;
  late FakeLog log;
  late FakeWorkoutRepository repo;
  late StreamController<DateTime> ticks;

  ProviderContainer make({RestTimer? initial}) {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        appLogProvider.overrideWithValue(log),
        restNotifierProvider.overrideWithValue(notifier),
        restAlertsProvider.overrideWithValue(alerts),
        restTimerStoreProvider.overrideWithValue(store),
        workoutRepositoryProvider.overrideWithValue(repo),
        sessionTickProvider.overrideWith((ref) => ticks.stream),
        initialRestTimerProvider.overrideWithValue(initial),
      ],
    );
    addTearDown(c.dispose);
    c
      ..listen(restTimerProvider, (_, _) {})
      ..listen(activeSessionProvider, (_, _) {});
    return c;
  }

  late ProviderContainer container;
  RestTimerController controller() =>
      container.read(restTimerProvider.notifier);
  RestTimerState state() => container.read(restTimerProvider);

  /// Avanza el reloj y emite un tick, como un segundo real.
  Future<void> advance(Duration d) async {
    clock.advance(d);
    ticks.add(clock.now());
    await pumpEventQueue();
  }

  /// Una sesión en curso: el descanso solo existe dentro de una sesión.
  Future<void> withActiveSession() async {
    await repo.startSession(
      startedAt: clock.now(),
      localDate: clock.today(),
      exerciseIds: ['e1'],
    );
  }

  setUp(() {
    clock = FixedClock(DateTime(2026, 11, 20, 18));
    notifier = FakeRestNotifier();
    alerts = FakeRestAlerts();
    store = MemoryRestTimerStore();
    log = FakeLog();
    repo = FakeWorkoutRepository({'e1': 'Press de banca'});
    ticks = StreamController<DateTime>.broadcast();
    addTearDown(ticks.close);
  });

  /// Contenedor con una sesión activa y su primera emisión ya procesada.
  Future<void> setUpContainer() async {
    await withActiveSession();
    container = make();
    await pumpEventQueue();
  }

  group('arrancar', () {
    setUp(setUpContainer);

    test('sin descanso al principio', () {
      expect(state().isIdle, isTrue);
    });

    test('90 s por defecto: corre, se guarda y programa el aviso', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press de banca',
      );

      expect(state().isRunning, isTrue);
      final timer = state().timer!;
      expect(timer.endsAt, clock.now().add(const Duration(seconds: 90)));
      expect(store.saved?.endsAt, timer.endsAt);

      final n = notifier.scheduled.single;
      expect(n.at, timer.endsAt);
      expect(n.title, 'Descanso terminado');
      expect(n.body, 'Toca la siguiente serie de Press de banca.');
    });

    test('usa el descanso configurado del ejercicio', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press de banca',
        seconds: 150,
      );
      expect(state().timer!.total, const Duration(seconds: 150));
      expect(
        notifier.scheduled.single.at,
        clock.now().add(const Duration(seconds: 150)),
      );
    });

    test('un descanso nuevo sustituye al anterior', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        seconds: 60,
      );
      await advance(const Duration(seconds: 20));
      await controller().start(
        exerciseId: 'e2',
        exerciseName: 'Remo',
        seconds: 90,
      );
      expect(state().timer!.exerciseId, 'e2');
      expect(
        state().timer!.remaining(clock.now()),
        const Duration(seconds: 90),
      );
      expect(notifier.scheduled.last.body, contains('Remo'));
    });

    test('si falla el aviso el descanso sigue y se registra', () async {
      notifier.failSchedule = Exception('sin plugin');
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      expect(state().isRunning, isTrue, reason: 'nunca rompe el registro');
      expect(log.entries.single, contains('No se pudo programar el aviso'));
    });
  });

  group('ajustar ±15 s', () {
    setUp(setUpContainer);

    test('+15 s alarga y reprograma el aviso', () async {
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      await controller().adjust(const Duration(seconds: 15));

      expect(
        state().timer!.remaining(clock.now()),
        const Duration(seconds: 105),
      );
      expect(notifier.scheduled, hasLength(2));
      expect(
        notifier.scheduled.last.at,
        clock.now().add(const Duration(seconds: 105)),
      );
      expect(store.saved!.endsAt, state().timer!.endsAt);
    });

    test('−15 s acorta y reprograma el aviso', () async {
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      await controller().adjust(const Duration(seconds: -15));
      expect(
        state().timer!.remaining(clock.now()),
        const Duration(seconds: 75),
      );
      expect(
        notifier.scheduled.last.at,
        clock.now().add(const Duration(seconds: 75)),
      );
    });

    test(
      'restar más de lo que queda lo termina, sin vibrar y cancelando el aviso',
      () async {
        await controller().start(
          exerciseId: 'e1',
          exerciseName: 'Press',
          seconds: 60,
        );
        await advance(const Duration(seconds: 50)); // quedan 10 s
        await controller().adjust(const Duration(seconds: -15));

        expect(state().isFinished, isTrue);
        expect(alerts.vibrations, 0, reason: 'lo terminó el propio usuario');
        expect(notifier.cancels, 1, reason: 'no debe sonar a destiempo');
        expect(store.saved, isNull);
      },
    );

    test('sumar nunca pasa de 30 min', () async {
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      for (var i = 0; i < 200; i++) {
        await controller().adjust(const Duration(seconds: 15));
      }
      expect(state().timer!.remaining(clock.now()), RestRules.maxRemaining);
    });

    test('no hace nada sin descanso o con el descanso ya terminado', () async {
      await controller().adjust(const Duration(seconds: 15));
      expect(state().isIdle, isTrue);

      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        seconds: 30,
      );
      await advance(const Duration(seconds: 31));
      expect(state().isFinished, isTrue);
      final scheduledBefore = notifier.scheduled.length;
      await controller().adjust(const Duration(seconds: 15));
      expect(state().isFinished, isTrue);
      expect(notifier.scheduled, hasLength(scheduledBefore));
    });
  });

  group('saltar', () {
    setUp(setUpContainer);

    test('vuelve a reposo, cancela el aviso y borra lo guardado', () async {
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      await controller().skip();
      expect(state().isIdle, isTrue);
      expect(notifier.cancels, 1);
      expect(store.saved, isNull);
    });

    test('también cierra el aviso de «terminado»', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        seconds: 20,
      );
      await advance(const Duration(seconds: 20));
      expect(state().isFinished, isTrue);
      await controller().skip();
      expect(state().isIdle, isTrue);
    });
  });

  group('al terminar', () {
    setUp(setUpContainer);

    test('antes de la hora sigue corriendo', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        seconds: 60,
      );
      await advance(const Duration(seconds: 59));
      expect(state().isRunning, isTrue);
      expect(alerts.vibrations, 0);
    });

    test(
      'a la hora: termina, vibra una sola vez y limpia lo guardado',
      () async {
        await controller().start(
          exerciseId: 'e1',
          exerciseName: 'Press',
          seconds: 60,
        );
        await advance(const Duration(seconds: 60));

        expect(state().isFinished, isTrue);
        expect(alerts.vibrations, 1);
        expect(store.saved, isNull);

        // Los ticks siguientes no vuelven a vibrar.
        await advance(const Duration(seconds: 1));
        await advance(const Duration(seconds: 1));
        expect(alerts.vibrations, 1);
      },
    );

    test('si la app estaba en segundo plano y ya pasó, no vibra', () async {
      await controller().start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        seconds: 60,
      );
      // La app «despierta» 10 s después del fin: ya avisó la notificación.
      await advance(const Duration(seconds: 70));
      expect(state().isFinished, isTrue);
      expect(alerts.vibrations, 0);
    });

    test('un fallo al vibrar no rompe nada', () async {
      final failing = _ThrowingAlerts();
      final c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          appLogProvider.overrideWithValue(log),
          restNotifierProvider.overrideWithValue(notifier),
          restAlertsProvider.overrideWithValue(failing),
          restTimerStoreProvider.overrideWithValue(store),
          workoutRepositoryProvider.overrideWithValue(repo),
          sessionTickProvider.overrideWith((ref) => ticks.stream),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(restTimerProvider, (_, _) {})
        ..listen(activeSessionProvider, (_, _) {});
      await pumpEventQueue(); // primera emisión: hay sesión activa
      await c
          .read(restTimerProvider.notifier)
          .start(exerciseId: 'e1', exerciseName: 'Press', seconds: 10);
      clock.advance(const Duration(seconds: 10));
      ticks.add(clock.now());
      await pumpEventQueue();
      expect(c.read(restTimerProvider).isFinished, isTrue);
      expect(log.entries.last, contains('No se pudo avisar del fin'));
    });
  });

  group('sesión', () {
    test('al terminar o descartar la sesión se cancela el descanso', () async {
      final sid = await repo.startSession(
        startedAt: clock.now(),
        localDate: clock.today(),
        exerciseIds: ['e1'],
      );
      container = make();
      await pumpEventQueue();
      await controller().start(exerciseId: 'e1', exerciseName: 'Press');
      expect(state().isRunning, isTrue);

      await repo.discardSession(sid);
      await pumpEventQueue();
      expect(state().isIdle, isTrue);
      expect(notifier.cancels, 1);
      expect(store.saved, isNull);
    });
  });

  group('recuperar tras un cierre', () {
    test('un descanso que sigue en marcha continúa', () async {
      await withActiveSession();
      final recovered = RestTimer.start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        now: clock.now().subtract(const Duration(seconds: 30)),
      );
      final c = make(initial: recovered);
      await pumpEventQueue(); // la sesión sigue en curso: no se cancela
      expect(c.read(restTimerProvider).isRunning, isTrue);
      expect(
        c.read(restTimerProvider).timer!.remaining(clock.now()),
        const Duration(seconds: 60),
      );
    });

    test(
      'si la sesión ya no existe, el descanso recuperado se descarta',
      () async {
        final recovered = RestTimer.start(
          exerciseId: 'e1',
          exerciseName: 'Press',
          now: clock.now().subtract(const Duration(seconds: 30)),
        );
        final c = make(initial: recovered);
        await pumpEventQueue(); // no hay sesión activa
        expect(c.read(restTimerProvider).isIdle, isTrue);
        expect(notifier.cancels, 1);
      },
    );

    test('uno que ya terminó se ve como terminado, sin vibrar', () async {
      await withActiveSession();
      final recovered = RestTimer.start(
        exerciseId: 'e1',
        exerciseName: 'Press',
        now: clock.now().subtract(const Duration(minutes: 5)),
      );
      final c = make(initial: recovered);
      await pumpEventQueue();
      expect(c.read(restTimerProvider).isFinished, isTrue);
      expect(alerts.vibrations, 0);
    });
  });
}

class _ThrowingAlerts extends FakeRestAlerts {
  @override
  Future<void> vibrate() async => throw StateError('sin vibrador');
}
