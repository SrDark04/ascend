/// Temporizador de descanso entre series (RF-04). Dart puro.
library;

/// Reglas del descanso. Los límites son de interfaz (no de fisiología): el
/// descanso «correcto» depende del ejercicio y de la persona.
abstract final class RestRules {
  /// Descanso por defecto si el ejercicio no tiene uno configurado.
  static const defaultSeconds = 90;

  /// Lo que suman o restan los botones +15 s / −15 s.
  static const stepSeconds = 15;

  /// Rango del descanso configurable por ejercicio.
  static const minConfiguredSeconds = 15;
  static const maxConfiguredSeconds = 600;

  /// Tope del tiempo restante al sumar tiempo en pleno descanso.
  static const maxRemaining = Duration(minutes: 30);

  /// `null` (usar el predeterminado) o un valor dentro del rango.
  static bool isValidConfigured(int? seconds) =>
      seconds == null ||
      (seconds >= minConfiguredSeconds && seconds <= maxConfiguredSeconds);
}

/// Un descanso en marcha. Guarda la hora de FIN absoluta, no un contador:
/// así el tiempo restante es correcto aunque la app haya estado en segundo
/// plano, y se puede recuperar tras un cierre.
final class RestTimer {
  const new({
    required this.exerciseId,
    required this.exerciseName,
    required this.startedAt,
    required this.endsAt,
  });

  /// Empieza un descanso de [seconds] segundos a partir de [now].
  factory start({
    required String exerciseId,
    required String exerciseName,
    required DateTime now,
    int seconds = RestRules.defaultSeconds,
  }) {
    final clamped = seconds.clamp(1, RestRules.maxRemaining.inSeconds);
    return RestTimer(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      startedAt: now,
      endsAt: now.add(Duration(seconds: clamped)),
    );
  }

  final String exerciseId;
  final String exerciseName;
  final DateTime startedAt;
  final DateTime endsAt;

  /// Duración total prevista (cambia al sumar o restar tiempo).
  Duration get total => endsAt.difference(startedAt);

  /// Tiempo que falta (nunca negativo).
  Duration remaining(DateTime now) {
    final d = endsAt.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  bool hasEnded(DateTime now) => !now.isBefore(endsAt);

  /// Avance 0–1 para la barra de progreso.
  double progress(DateTime now) {
    final totalMs = total.inMilliseconds;
    if (totalMs <= 0) return 1;
    final elapsed = totalMs - remaining(now).inMilliseconds;
    return (elapsed / totalMs).clamp(0.0, 1.0);
  }

  /// Suma o resta [delta] al final. Nunca deja más de
  /// [RestRules.maxRemaining] por delante; si resta más de lo que queda,
  /// el descanso termina ahora.
  RestTimer adjusted(Duration delta, DateTime now) {
    var end = endsAt.add(delta);
    final latest = now.add(RestRules.maxRemaining);
    if (end.isAfter(latest)) end = latest;
    if (end.isBefore(now)) end = now;
    return RestTimer(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      startedAt: startedAt,
      endsAt: end,
    );
  }
}
