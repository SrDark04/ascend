import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:flutter_test/flutter_test.dart';

LoggedSet set(
  int i, {
  SetType type = SetType.working,
  double? kg = 100,
  int? reps = 5,
  double? rir = 2,
}) => LoggedSet(
  id: 's$i',
  setIndex: i,
  type: type,
  weightKg: kg,
  reps: reps,
  rir: rir,
  completedAt: null,
);

void main() {
  group('setsVolumeKg', () {
    test('suma kg × reps de las series de trabajo', () {
      expect(setsVolumeKg([set(0), set(1, kg: 80, reps: 10)]), 1300);
    });

    test('los calentamientos no cuentan (§3.1)', () {
      expect(
        setsVolumeKg([set(0, type: SetType.warmup, kg: 40, reps: 10), set(1)]),
        500,
      );
    });

    test('drop, fallo y back-off sí cuentan', () {
      expect(
        setsVolumeKg([
          set(0, type: SetType.drop, kg: 50, reps: 10),
          set(1, type: SetType.failure, kg: 50, reps: 10),
          set(2, type: SetType.backoff, kg: 50, reps: 10),
        ]),
        1500,
      );
    });

    test(
      'series sin carga o sin repeticiones suman cero; peso corporal es 0',
      () {
        expect(setsVolumeKg([set(0, kg: null), set(1, reps: null)]), 0);
        expect(setsVolumeKg([set(0, kg: 0, reps: 8)]), 0);
        expect(setsVolumeKg(const []), 0);
      },
    );
  });

  group('SessionDetail', () {
    final detail = SessionDetail(
      id: 's1',
      localDate: LocalDate(2026, 11, 20),
      startedAt: DateTime(2026, 11, 20, 18),
      endedAt: DateTime(2026, 11, 20, 18, 52),
      sessionRpe: 7,
      notes: 'bien',
      entries: [
        SessionEntry(
          id: 'x1',
          exerciseId: 'e1',
          exerciseName: 'Press',
          position: 0,
          sets: [set(0), set(1)],
        ),
        SessionEntry(
          id: 'x2',
          exerciseId: 'e2',
          exerciseName: 'Remo',
          position: 1,
          sets: [set(0, kg: 60, reps: 10)],
        ),
      ],
    );

    test('duración, series y volumen', () {
      expect(detail.duration, const Duration(minutes: 52));
      expect(detail.totalSets, 3);
      expect(detail.volumeKg, 1600);
    });

    test('sin hora de fin no hay duración', () {
      final open = SessionDetail(
        id: 's',
        localDate: LocalDate(2026, 11, 20),
        startedAt: DateTime(2026, 11, 20, 18),
        entries: const [],
      );
      expect(open.duration, isNull);
      expect(open.totalSets, 0);
      expect(open.volumeKg, 0);
    });
  });

  group('ExerciseSessionLog', () {
    test('la mejor serie es la de mayor e1RM y excluye calentamientos', () {
      final log = ExerciseSessionLog(
        sessionId: 's',
        localDate: LocalDate(2026, 11, 20),
        sets: [
          set(0, type: SetType.warmup, kg: 200, reps: 1, rir: 0),
          set(1),
          set(2, kg: 90),
        ],
      );
      expect(log.best!.setIndex, 1);
      // §3.2.1: 100 kg × 5 @ RIR 2 ≈ 121,7 kg
      expect(log.bestE1rm, closeTo(121.7, 0.1));
      expect(log.volumeKg, 950);
    });

    test('sin estimación posible (más de 10 reps) no hay e1RM', () {
      final log = ExerciseSessionLog(
        sessionId: 's',
        localDate: LocalDate(2026, 11, 20),
        sets: [set(0, kg: 20, reps: 15, rir: 0)],
      );
      expect(log.best, isNotNull);
      expect(log.bestE1rm, isNull);
    });
  });

  group('bestE1rmOf', () {
    ExerciseSessionLog log(double kg) => ExerciseSessionLog(
      sessionId: 's$kg',
      localDate: LocalDate(2026, 11, 20),
      sets: [set(0, kg: kg)],
    );

    test('elige la mayor de todas las sesiones', () {
      final best = bestE1rmOf([log(80), log(100), log(90)])!;
      expect(best, closeTo(121.7, 0.1));
    });

    test('null si ninguna se puede estimar o no hay sesiones', () {
      expect(bestE1rmOf(const []), isNull);
      final none = ExerciseSessionLog(
        sessionId: 's',
        localDate: LocalDate(2026, 11, 20),
        sets: [set(0, kg: 20, reps: 15)],
      );
      expect(bestE1rmOf([none]), isNull);
    });
  });
}
