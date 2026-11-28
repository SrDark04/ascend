import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';

extension WorkoutL10n on AppLocalizations {
  String setTypeName(SetType type) => switch (type) {
    SetType.warmup => setTypeWarmup,
    SetType.working => setTypeWorking,
    SetType.drop => setTypeDrop,
    SetType.failure => setTypeFailure,
    SetType.backoff => setTypeBackoff,
  };

  /// «52 min» o «1 h 05 min».
  String durationText(Duration d) {
    final minutes = d.inMinutes;
    if (minutes < 60) return durationMinutes(minutes);
    return durationHoursMinutes(d.inHours, minutes % 60);
  }

  String unitName(WeightUnit unit) => unit == WeightUnit.kg ? unitKg : unitLb;

  /// «60 kg × 8 · RIR 2»: una serie en la unidad elegida.
  String setLine({
    required double? weightKg,
    required int? reps,
    required double? rir,
    required WeightUnit unit,
    required String locale,
  }) {
    final weight =
        '${weightText(weightKg ?? 0, unit, locale)} ${unitName(unit)}';
    final base = setSummary(weight, reps ?? 0);
    return rir == null ? base : '$base · ${rirText(rir)}';
  }

  /// RIR para mostrar: «5+» cuando vale 5 o más.
  String rirText(double? rir) {
    if (rir == null) return setRirNone;
    return setRirSummary(rir >= rirFivePlus ? '5+' : rir.toStringAsFixed(0));
  }
}

/// Cronómetro: `mm:ss`, o `h:mm:ss` desde la primera hora.
String formatStopwatch(Duration d) {
  final h = d.inHours;
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// Carga para mostrar en la unidad elegida (en la BD siempre son kg).
String weightText(double kg, WeightUnit unit, String locale) {
  final f = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = 1;
  return f.format(unit.fromKg(kg));
}

/// Paso del selector de carga: 2,5 kg o 5 lb (los discos habituales).
double weightStep(WeightUnit unit) => unit == WeightUnit.kg ? 2.5 : 5;

/// Valor mostrado ↔ kg guardados, redondeando para no acumular decimales.
double displayWeight(double kg, WeightUnit unit) =>
    double.parse(unit.fromKg(kg).toStringAsFixed(1));

double storedWeight(double displayed, WeightUnit unit) =>
    double.parse(unit.toKg(displayed).toStringAsFixed(2));
