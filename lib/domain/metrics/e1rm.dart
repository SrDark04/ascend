/// 1RM estimado (e1RM), §3.2.1. Dart puro.
library;

/// Por encima de 10 repeticiones el error crece mucho (§3.2.1): no se
/// calcula.
const maxRepsForE1rm = 10;

/// Estimación del 1RM como **promedio de Epley y Brzycki** (§3.2.1):
///
/// ```text
/// Epley:   w × (1 + r / 30)
/// Brzycki: w × 36 / (37 − r)
/// ```
///
/// Si hay [rir] se usan las repeticiones potenciales `r = reps + RIR`.
/// Ejemplo del documento: 100 kg × 5 a RIR 2 → r = 7 → Epley 123,3 y
/// Brzycki 120,0 → **121,7 kg**.
///
/// Devuelve `null` cuando no es válido: carga ≤ 0 (peso corporal),
/// repeticiones fuera de 1–[maxRepsForE1rm] (las REGISTRADAS, no las
/// ajustadas), RIR negativo o mayor que 10, o valores no finitos.
///
/// Es una estimación: varía ±5–10 % según ejercicio y persona.
double? estimateE1rm({
  required double weightKg,
  required int reps,
  double? rir,
}) {
  if (!weightKg.isFinite || weightKg <= 0) return null;
  if (reps < 1 || reps > maxRepsForE1rm) return null;
  final extra = rir ?? 0;
  if (!extra.isFinite || extra < 0 || extra > 10) return null;

  final r = reps + extra;
  if (r >= 37) return null; // Brzycki divide por (37 − r); inalcanzable aquí
  final epley = weightKg * (1 + r / 30);
  final brzycki = weightKg * 36 / (37 - r);
  return (epley + brzycki) / 2;
}
