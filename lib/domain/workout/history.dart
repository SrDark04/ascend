/// Historial de sesiones terminadas (RF-05). Dart puro.
library;

import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/metrics/e1rm.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Volumen (kg × reps) de [sets]. Los calentamientos no cuentan (§3.1) y
/// las series sin carga o sin repeticiones suman cero.
double setsVolumeKg(Iterable<LoggedSet> sets) {
  var total = 0.0;
  for (final s in sets) {
    if (!s.type.countsTowardVolume) continue;
    final w = s.weightKg;
    final r = s.reps;
    if (w == null || r == null) continue;
    total += w * r;
  }
  return total;
}

/// Una sesión terminada, completa, para su pantalla de detalle.
final class SessionDetail {
  const new({
    required this.id,
    required this.localDate,
    required this.startedAt,
    required this.entries,
    this.endedAt,
    this.sessionRpe,
    this.notes,
  });

  final String id;
  final LocalDate localDate;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// sRPE (CR-10, 0–10); `null` si no se valoró.
  final double? sessionRpe;
  final String? notes;

  /// Ordenados por posición.
  final List<SessionEntry> entries;

  Duration? get duration =>
      endedAt == null ? null : sessionDuration(startedAt, endedAt!);

  int get totalSets => entries.fold(0, (n, e) => n + e.sets.length);

  double get volumeKg =>
      entries.fold(0, (sum, e) => sum + setsVolumeKg(e.sets));
}

/// Un ejercicio que tiene historial (para la vista «Por ejercicio»).
final class ExerciseHistoryItem {
  const new({
    required this.exerciseId,
    required this.name,
    required this.sessionCount,
    required this.lastDate,
  });

  final String exerciseId;
  final String name;

  /// En cuántas sesiones terminadas aparece.
  final int sessionCount;
  final LocalDate lastDate;
}

/// Lo que se hizo con un ejercicio en UNA sesión terminada.
final class ExerciseSessionLog {
  const new({
    required this.sessionId,
    required this.localDate,
    required this.sets,
  });

  final String sessionId;
  final LocalDate localDate;

  /// Ordenadas por `setIndex`.
  final List<LoggedSet> sets;

  /// La mejor serie de la sesión (mayor e1RM; sin calentamientos).
  LoggedSet? get best => bestSetOf(sets);

  /// e1RM de la mejor serie; `null` si no se puede estimar.
  double? get bestE1rm => e1rmOfSet(best);

  double get volumeKg => setsVolumeKg(sets);
}

/// e1RM de una serie guardada, o `null` si no se puede estimar.
double? e1rmOfSet(LoggedSet? set) {
  if (set == null || set.weightKg == null || set.reps == null) return null;
  return estimateE1rm(weightKg: set.weightKg!, reps: set.reps!, rir: set.rir);
}

/// Mayor e1RM de todas las sesiones (para resaltarla en la lista); `null` si
/// ninguna se puede estimar.
double? bestE1rmOf(Iterable<ExerciseSessionLog> logs) {
  double? best;
  for (final l in logs) {
    final e = l.bestE1rm;
    if (e != null && (best == null || e > best)) best = e;
  }
  return best;
}
