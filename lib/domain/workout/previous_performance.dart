import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/metrics/e1rm.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Lo que el usuario hizo la última vez con un ejercicio: las series de la
/// sesión terminada más reciente que lo incluyó (RF-03, valores «fantasma»).
final class PreviousPerformance {
  const new({required this.localDate, required this.sets});

  final LocalDate localDate;

  /// Todas las series de esa sesión, por orden de registro.
  final List<LoggedSet> sets;

  /// La serie con la que se compara la siguiente vez.
  LoggedSet? get best => bestSetOf(sets);

  /// e1RM de la mejor serie; `null` si no se puede estimar.
  double? get bestE1rm {
    final b = best;
    if (b == null || b.weightKg == null || b.reps == null) return null;
    return estimateE1rm(weightKg: b.weightKg!, reps: b.reps!, rir: b.rir);
  }

  /// La serie número [index] (0 = la primera) de la sesión anterior, o
  /// `null` si entonces hubo menos series.
  LoggedSet? setAt(int index) =>
      index >= 0 && index < sets.length ? sets[index] : null;
}

/// La mejor serie de [sets]: la de mayor e1RM; si ninguna se puede estimar
/// (más de 10 repeticiones, peso corporal…), la de más carga y, a igualdad,
/// más repeticiones. Los calentamientos no cuentan.
LoggedSet? bestSetOf(Iterable<LoggedSet> sets) {
  LoggedSet? best;
  double? bestScore;
  var bestByEstimate = false;

  for (final s in sets) {
    if (s.type == SetType.warmup) continue;
    final w = s.weightKg;
    final r = s.reps;
    if (w == null || r == null) continue;

    final e = estimateE1rm(weightKg: w, reps: r, rir: s.rir);
    if (e != null) {
      if (!bestByEstimate || e > bestScore!) {
        best = s;
        bestScore = e;
        bestByEstimate = true;
      }
    } else if (!bestByEstimate) {
      // Sin estimaciones todavía: gana la mayor carga, luego las reps.
      final better =
          best == null ||
          w > best.weightKg! ||
          (w == best.weightKg && r > best.reps!);
      if (better) best = s;
    }
  }
  return best;
}
