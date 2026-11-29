/// Sesión de entrenamiento y series (RF-03, §3.1). Dart puro.
library;

import 'package:ascend/domain/common/local_date.dart';

/// Tipo de serie (§3.1). El código es el que se guarda en la BD.
enum SetType {
  warmup('warmup'),
  working('working'),
  drop('drop'),
  failure('failure'),
  backoff('backoff');

  new(this.code);

  final String code;

  /// Los calentamientos se excluyen del volumen (§3.1).
  bool get countsTowardVolume => this != warmup;

  static SetType fromCode(String? code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return working;
  }
}

/// «5+» en las fichas de RIR se guarda como 5 (§3.1: RIR 0–5+).
const rirFivePlus = 5.0;

/// Una serie ya registrada.
final class LoggedSet {
  const new({
    required this.id,
    required this.setIndex,
    required this.type,
    required this.weightKg,
    required this.reps,
    required this.rir,
    required this.completedAt,
  });

  final String id;
  final int setIndex;
  final SetType type;

  /// Siempre en kg; la unidad elegida solo afecta a lo que se muestra.
  final double? weightKg;
  final int? reps;
  final double? rir;
  final DateTime? completedAt;

  SetInput get input =>
      SetInput(type: type, weightKg: weightKg, reps: reps, rir: rir);
}

/// Un ejercicio dentro de la sesión, con sus series.
final class SessionEntry {
  const new({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.position,
    required this.sets,
    this.restSeconds,
  });

  final String id;
  final String exerciseId;
  final String exerciseName;
  final int position;

  /// Descanso configurado para este ejercicio; `null` = el predeterminado.
  final int? restSeconds;

  /// Ordenadas por `setIndex`.
  final List<LoggedSet> sets;
}

/// La sesión en curso (sin `ended_at`).
final class ActiveSession {
  const new({
    required this.id,
    required this.startedAt,
    required this.localDate,
    required this.entries,
  });

  final String id;
  final DateTime startedAt;
  final LocalDate localDate;

  /// Ordenados por `position`.
  final List<SessionEntry> entries;

  int get totalSets => entries.fold(0, (n, e) => n + e.sets.length);

  /// Tiempo transcurrido hasta [now] (nunca negativo).
  Duration elapsed(DateTime now) => sessionDuration(startedAt, now);
}

/// Resumen de una sesión terminada (para «repetir una anterior»).
final class SessionSummary {
  const new({
    required this.id,
    required this.localDate,
    required this.startedAt,
    required this.exerciseNames,
    required this.setCount,
    this.endedAt,
    this.volumeKg = 0,
    this.sessionRpe,
  });

  final String id;
  final LocalDate localDate;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<String> exerciseNames;
  final int setCount;

  /// kg × reps de las series de trabajo (sin calentamientos).
  final double volumeKg;

  /// sRPE (CR-10, 0–10); `null` si no se valoró.
  final double? sessionRpe;

  Duration? get duration =>
      endedAt == null ? null : sessionDuration(startedAt, endedAt!);
}

/// Duración entre inicio y fin; si el reloj retrocedió, cero.
Duration sessionDuration(DateTime start, DateTime end) {
  final d = end.difference(start);
  return d.isNegative ? Duration.zero : d;
}

/// Datos de una serie tal como los escribe el usuario.
final class SetInput {
  const new({
    required this.type,
    required this.weightKg,
    required this.reps,
    required this.rir,
  });

  final SetType type;
  final double? weightKg;
  final int? reps;

  /// 0–10; `null` si no se indica. «5+» es [rirFivePlus].
  final double? rir;
}

/// Problemas de validación de una serie (RF-03, §3.1).
enum SetInputError { weightNegative, repsTooLow, rirOutOfRange, notFinite }

/// reps ≥ 1, kg ≥ 0, RIR entre 0 y 10. Todo número debe ser finito.
Set<SetInputError> validateSetInput(SetInput input) {
  final errors = <SetInputError>{};
  final w = input.weightKg;
  final r = input.rir;
  if ((w != null && !w.isFinite) || (r != null && !r.isFinite)) {
    errors.add(SetInputError.notFinite);
    return errors;
  }
  if (w != null && w < 0) errors.add(SetInputError.weightNegative);
  final reps = input.reps;
  if (reps == null || reps < 1) errors.add(SetInputError.repsTooLow);
  if (r != null && (r < 0 || r > 10)) errors.add(SetInputError.rirOutOfRange);
  return errors;
}

/// sRPE de la sesión: escala CR-10 de Foster, 0–10 (§3.1). `null` = sin dato.
bool isValidSessionRpe(double? value) =>
    value == null || (value.isFinite && value >= 0 && value <= 10);
