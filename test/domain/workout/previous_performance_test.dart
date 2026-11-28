import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/metrics/e1rm.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var n = 0;
  LoggedSet set(
    double? kg,
    int? reps, {
    double? rir,
    SetType type = SetType.working,
  }) => LoggedSet(
    id: 's${n++}',
    setIndex: n,
    type: type,
    weightKg: kg,
    reps: reps,
    rir: rir,
    completedAt: null,
  );

  group('bestSetOf', () {
    test('sin series no hay mejor', () {
      expect(bestSetOf(const []), isNull);
    });

    test('gana la de mayor e1RM, no la más pesada', () {
      final heavy = set(100, 1); // e1RM ≈ 101,7
      final volume = set(80, 8); // e1RM ≈ 100,0 + …
      final best = bestSetOf([volume, heavy]);
      final eHeavy = estimateE1rm(weightKg: 100, reps: 1)!;
      final eVolume = estimateE1rm(weightKg: 80, reps: 8)!;
      expect(best, eHeavy >= eVolume ? heavy : volume);
    });

    test('el RIR cuenta: 80 × 5 a RIR 3 supera a 85 × 5 a RIR 0', () {
      final a = set(80, 5, rir: 3);
      final b = set(85, 5, rir: 0);
      final ea = estimateE1rm(weightKg: 80, reps: 5, rir: 3)!;
      final eb = estimateE1rm(weightKg: 85, reps: 5, rir: 0)!;
      expect(bestSetOf([a, b]), ea > eb ? a : b);
    });

    test('los calentamientos no cuentan, aunque pesen más', () {
      final warm = set(200, 3, type: SetType.warmup);
      final work = set(60, 8);
      expect(bestSetOf([warm, work]), work);
      expect(bestSetOf([warm]), isNull);
    });

    test('una serie estimable gana a una que no se puede estimar', () {
      final longSet = set(30, 15); // > 10 reps: sin e1RM
      final normal = set(40, 5);
      expect(bestSetOf([longSet, normal]), normal);
    });

    test('sin ninguna estimable, la de más carga y luego más reps', () {
      final a = set(0, 20); // peso corporal
      final b = set(10, 15);
      final c = set(10, 18);
      expect(bestSetOf([a, b, c]), c);
      expect(bestSetOf([c, b, a]), c);
    });

    test('ignora series sin carga o sin repeticiones', () {
      expect(bestSetOf([set(null, 8), set(60, null)]), isNull);
    });
  });

  group('PreviousPerformance', () {
    final date = LocalDate(2026, 11, 12);

    test('setAt devuelve la misma serie o null si hubo menos', () {
      final p = PreviousPerformance(
        localDate: date,
        sets: [set(50, 8), set(52.5, 6)],
      );
      expect(p.setAt(0)!.weightKg, 50);
      expect(p.setAt(1)!.weightKg, 52.5);
      expect(p.setAt(2), isNull);
      expect(p.setAt(-1), isNull);
    });

    test('mejor serie y su e1RM', () {
      final p = PreviousPerformance(
        localDate: date,
        sets: [set(100, 5, rir: 2), set(60, 10)],
      );
      expect(p.best!.weightKg, 100);
      expect(p.bestE1rm, closeTo(121.7, 0.05));
    });

    test('si la mejor serie no se puede estimar, no hay e1RM', () {
      final p = PreviousPerformance(localDate: date, sets: [set(0, 20)]);
      expect(p.best, isNotNull);
      expect(p.bestE1rm, isNull);
    });
  });
}
