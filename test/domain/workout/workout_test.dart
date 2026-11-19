import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SetInput input({
    double? kg = 60,
    int? reps = 8,
    double? rir = 2,
    SetType type = SetType.working,
  }) => SetInput(type: type, weightKg: kg, reps: reps, rir: rir);

  group('validateSetInput (RF-03, §3.1)', () {
    test('una serie normal es válida', () {
      expect(validateSetInput(input()), isEmpty);
    });

    test('reps ≥ 1', () {
      expect(validateSetInput(input(reps: 0)), {SetInputError.repsTooLow});
      expect(validateSetInput(input(reps: -3)), {SetInputError.repsTooLow});
      expect(validateSetInput(input(reps: null)), {SetInputError.repsTooLow});
      expect(validateSetInput(input(reps: 1)), isEmpty);
    });

    test('kg ≥ 0: el cero (peso corporal) es válido', () {
      expect(validateSetInput(input(kg: -0.5)), {SetInputError.weightNegative});
      expect(validateSetInput(input(kg: 0)), isEmpty);
      expect(validateSetInput(input(kg: null)), isEmpty);
    });

    test('RIR entre 0 y 10, y «5+» vale 5', () {
      expect(validateSetInput(input(rir: -1)), {SetInputError.rirOutOfRange});
      expect(validateSetInput(input(rir: 10.5)), {SetInputError.rirOutOfRange});
      for (final v in <double>[0, 1, 2, 3, 4, rirFivePlus, 10]) {
        expect(validateSetInput(input(rir: v)), isEmpty, reason: '$v');
      }
      expect(validateSetInput(input(rir: null)), isEmpty);
    });

    test('rechaza NaN e infinito', () {
      expect(validateSetInput(input(kg: double.nan)), {
        SetInputError.notFinite,
      });
      expect(validateSetInput(input(rir: double.infinity)), {
        SetInputError.notFinite,
      });
    });

    test('acumula varios problemas', () {
      expect(validateSetInput(input(kg: -1, reps: 0, rir: 11)), {
        SetInputError.weightNegative,
        SetInputError.repsTooLow,
        SetInputError.rirOutOfRange,
      });
    });
  });

  group('sRPE (CR-10)', () {
    test('0–10 o sin dato', () {
      for (final v in <double?>[null, 0, 5, 7.5, 10]) {
        expect(isValidSessionRpe(v), isTrue, reason: '$v');
      }
      for (final v in <double>[-0.1, 10.1, double.nan]) {
        expect(isValidSessionRpe(v), isFalse, reason: '$v');
      }
    });
  });

  group('duración', () {
    test('es la diferencia entre inicio y fin', () {
      final a = DateTime(2026, 11, 19, 18);
      expect(
        sessionDuration(a, a.add(const Duration(minutes: 52))),
        const Duration(minutes: 52),
      );
    });

    test('si el reloj retrocede es cero, nunca negativa', () {
      final a = DateTime(2026, 11, 19, 18);
      expect(
        sessionDuration(a, a.subtract(const Duration(hours: 1))),
        Duration.zero,
      );
    });

    test('ActiveSession.elapsed', () {
      final start = DateTime(2026, 11, 19, 18);
      final s = ActiveSession(
        id: 's',
        startedAt: start,
        localDate: LocalDate(2026, 11, 19),
        entries: const [],
      );
      expect(
        s.elapsed(start.add(const Duration(seconds: 75))),
        const Duration(seconds: 75),
      );
    });
  });

  group('SetType', () {
    test('códigos de la BD y calentamiento fuera del volumen', () {
      expect(SetType.values.map((t) => t.code), [
        'warmup',
        'working',
        'drop',
        'failure',
        'backoff',
      ]);
      expect(SetType.fromCode('drop'), SetType.drop);
      expect(SetType.fromCode(null), SetType.working);
      expect(SetType.fromCode('???'), SetType.working);
      expect(SetType.warmup.countsTowardVolume, isFalse);
      expect(
        SetType.values
            .where((t) => t != SetType.warmup)
            .every((t) => t.countsTowardVolume),
        isTrue,
      );
    });
  });
}
