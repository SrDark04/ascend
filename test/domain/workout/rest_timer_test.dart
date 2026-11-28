import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 11, 20, 18);

  RestTimer start({int seconds = RestRules.defaultSeconds}) => RestTimer.start(
    exerciseId: 'e1',
    exerciseName: 'Press',
    now: t0,
    seconds: seconds,
  );

  group('RestRules', () {
    test('90 s por defecto y pasos de 15 s', () {
      expect(RestRules.defaultSeconds, 90);
      expect(RestRules.stepSeconds, 15);
    });

    test('lo configurable va de 15 a 600 s, o sin configurar', () {
      expect(RestRules.isValidConfigured(null), isTrue);
      expect(RestRules.isValidConfigured(15), isTrue);
      expect(RestRules.isValidConfigured(600), isTrue);
      expect(RestRules.isValidConfigured(14), isFalse);
      expect(RestRules.isValidConfigured(601), isFalse);
      expect(RestRules.isValidConfigured(0), isFalse);
      expect(RestRules.isValidConfigured(-30), isFalse);
    });
  });

  group('RestTimer', () {
    test('empieza con 90 s por defecto y termina a la hora prevista', () {
      final t = start();
      expect(t.endsAt, t0.add(const Duration(seconds: 90)));
      expect(t.total, const Duration(seconds: 90));
      expect(t.remaining(t0), const Duration(seconds: 90));
      expect(t.hasEnded(t0), isFalse);
    });

    test('el tiempo restante baja y nunca es negativo', () {
      final t = start();
      expect(
        t.remaining(t0.add(const Duration(seconds: 30))),
        const Duration(seconds: 60),
      );
      expect(t.remaining(t0.add(const Duration(minutes: 5))), Duration.zero);
    });

    test('hasEnded: justo en la hora de fin ya terminó', () {
      final t = start();
      expect(
        t.hasEnded(t.endsAt.subtract(const Duration(milliseconds: 1))),
        isFalse,
      );
      expect(t.hasEnded(t.endsAt), isTrue);
      expect(t.hasEnded(t.endsAt.add(const Duration(hours: 1))), isTrue);
    });

    test('el progreso va de 0 a 1', () {
      final t = start(seconds: 100);
      expect(t.progress(t0), 0);
      expect(
        t.progress(t0.add(const Duration(seconds: 25))),
        closeTo(0.25, 1e-9),
      );
      expect(t.progress(t0.add(const Duration(seconds: 100))), 1);
      expect(t.progress(t0.add(const Duration(hours: 1))), 1);
    });

    test('segundos a medida: 120 s', () {
      expect(start(seconds: 120).total, const Duration(minutes: 2));
    });

    test('acota los segundos pedidos (mínimo 1 s, máximo 30 min)', () {
      expect(start(seconds: 0).total, const Duration(seconds: 1));
      expect(start(seconds: -5).total, const Duration(seconds: 1));
      expect(start(seconds: 99999).total, RestRules.maxRemaining);
    });

    group('adjusted (±15 s)', () {
      test('sumar 15 s alarga el final y conserva el inicio', () {
        final t = start().adjusted(const Duration(seconds: 15), t0);
        expect(t.endsAt, t0.add(const Duration(seconds: 105)));
        expect(t.startedAt, t0);
        expect(t.exerciseId, 'e1');
      });

      test('restar 15 s acorta el final', () {
        final t = start().adjusted(const Duration(seconds: -15), t0);
        expect(t.endsAt, t0.add(const Duration(seconds: 75)));
      });

      test('ajustes a mitad de descanso cuentan desde lo que queda', () {
        final now = t0.add(const Duration(seconds: 60));
        final t = start().adjusted(const Duration(seconds: 15), now);
        expect(t.remaining(now), const Duration(seconds: 45));
      });

      test('restar más de lo que queda termina el descanso ahora', () {
        final now = t0.add(const Duration(seconds: 80)); // quedan 10 s
        final t = start().adjusted(const Duration(seconds: -15), now);
        expect(t.endsAt, now);
        expect(t.hasEnded(now), isTrue);
        expect(t.remaining(now), Duration.zero);
      });

      test('sumar nunca pasa de 30 min por delante', () {
        var t = start();
        for (var i = 0; i < 200; i++) {
          t = t.adjusted(const Duration(seconds: 15), t0);
        }
        expect(t.remaining(t0), RestRules.maxRemaining);
      });

      test('el ajuste no cambia el original (inmutable)', () {
        final original = start();
        final changed = original.adjusted(const Duration(seconds: 15), t0);
        expect(original.endsAt, t0.add(const Duration(seconds: 90)));
        expect(changed.endsAt, isNot(original.endsAt));
      });
    });
  });
}
