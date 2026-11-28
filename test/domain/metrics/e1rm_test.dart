import 'package:ascend/domain/metrics/e1rm.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('estimateE1rm (§3.2.1)', () {
    test('ejemplo del documento: 100 kg × 5 a RIR 2 ≈ 121,7 kg', () {
      expect(
        estimateE1rm(weightKg: 100, reps: 5, rir: 2),
        closeTo(121.7, 0.05),
      );
    });

    test('es el promedio de Epley (123,3) y Brzycki (120,0)', () {
      const w = 100.0;
      const r = 7.0; // 5 reps + RIR 2
      const epley = w * (1 + r / 30);
      const brzycki = w * 36 / (37 - r);
      expect(epley, closeTo(123.33, 0.01));
      expect(brzycki, closeTo(120.0, 0.001));
      expect(
        estimateE1rm(weightKg: w, reps: 5, rir: 2),
        closeTo((epley + brzycki) / 2, 1e-9),
      );
    });

    test('sin RIR se usan solo las repeticiones hechas', () {
      // 100 × 5: Epley 116,67, Brzycki 112,5 → 114,58.
      expect(estimateE1rm(weightKg: 100, reps: 5), closeTo(114.58, 0.01));
      expect(
        estimateE1rm(weightKg: 100, reps: 5),
        estimateE1rm(weightKg: 100, reps: 5, rir: 0),
      );
    });

    test('una repetición real: el e1RM es casi la propia carga', () {
      // Brzycki(1) = w; Epley(1) = w × 1,033 → promedio ligeramente mayor.
      expect(estimateE1rm(weightKg: 100, reps: 1), closeTo(101.67, 0.01));
      // Un RIR 0 y 1 rep nunca puede dar menos que la carga movida.
      expect(estimateE1rm(weightKg: 100, reps: 1), greaterThanOrEqualTo(100));
    });

    test('válido de 1 a 10 repeticiones; fuera de ahí, null', () {
      for (var r = 1; r <= maxRepsForE1rm; r++) {
        expect(estimateE1rm(weightKg: 60, reps: r), isNotNull, reason: '$r');
      }
      expect(estimateE1rm(weightKg: 60, reps: 11), isNull);
      expect(estimateE1rm(weightKg: 60, reps: 20), isNull);
      expect(estimateE1rm(weightKg: 60, reps: 0), isNull);
      expect(estimateE1rm(weightKg: 60, reps: -1), isNull);
    });

    test(
      'el límite de 10 cuenta las repeticiones registradas, no las ajustadas',
      () {
        // 8 reps con RIR 4 → 12 «potenciales», pero se hicieron 8.
        expect(estimateE1rm(weightKg: 60, reps: 8, rir: 4), isNotNull);
        expect(estimateE1rm(weightKg: 60, reps: 10, rir: 10), isNotNull);
      },
    );

    test('carga cero o negativa (peso corporal): null', () {
      expect(estimateE1rm(weightKg: 0, reps: 8), isNull);
      expect(estimateE1rm(weightKg: -10, reps: 8), isNull);
    });

    test('RIR fuera de 0–10: null', () {
      expect(estimateE1rm(weightKg: 60, reps: 5, rir: -1), isNull);
      expect(estimateE1rm(weightKg: 60, reps: 5, rir: 10.5), isNull);
    });

    test('valores no finitos: null', () {
      expect(estimateE1rm(weightKg: double.nan, reps: 5), isNull);
      expect(estimateE1rm(weightKg: double.infinity, reps: 5), isNull);
      expect(estimateE1rm(weightKg: 60, reps: 5, rir: double.nan), isNull);
    });

    test('«5+» (RIR 5) cuenta como 5 repeticiones en reserva', () {
      expect(
        estimateE1rm(weightKg: 80, reps: 5, rir: 5),
        closeTo(estimateE1rm(weightKg: 80, reps: 10)!, 1e-9),
      );
    });

    group('propiedades', () {
      test('más carga ⇒ más e1RM (con las mismas reps)', () {
        for (var r = 1; r <= 10; r++) {
          double? prev;
          for (var w = 10.0; w <= 200; w += 7.5) {
            final e = estimateE1rm(weightKg: w, reps: r, rir: 1)!;
            if (prev != null) expect(e, greaterThan(prev));
            prev = e;
          }
        }
      });

      test('más repeticiones ⇒ más e1RM (con la misma carga)', () {
        double? prev;
        for (var r = 1; r <= 10; r++) {
          final e = estimateE1rm(weightKg: 100, reps: r)!;
          if (prev != null) expect(e, greaterThan(prev));
          prev = e;
        }
      });

      test('más RIR ⇒ más e1RM (había más reserva)', () {
        double? prev;
        for (var rir = 0; rir <= 5; rir++) {
          final e = estimateE1rm(weightKg: 100, reps: 5, rir: rir.toDouble())!;
          if (prev != null) expect(e, greaterThan(prev));
          prev = e;
        }
      });

      test('escala linealmente con la carga', () {
        final a = estimateE1rm(weightKg: 50, reps: 6, rir: 2)!;
        final b = estimateE1rm(weightKg: 100, reps: 6, rir: 2)!;
        expect(b, closeTo(2 * a, 1e-9));
      });

      test('nunca es menor que la carga movida', () {
        for (var r = 1; r <= 10; r++) {
          expect(
            estimateE1rm(weightKg: 75, reps: r),
            greaterThanOrEqualTo(75),
            reason: '$r reps',
          );
        }
      });
    });
  });
}
