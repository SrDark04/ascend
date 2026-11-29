import 'package:ascend/domain/common/units.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';

extension HistoryL10n on AppLocalizations {
  /// «4.200 kg» o «9.260 lb» (volumen o e1RM en la unidad elegida).
  String loadText(double kg, WeightUnit unit, String locale) =>
      '${weightText(kg, unit, locale)} ${unitName(unit)}';

  /// sRPE sin decimales inútiles: «7» o «7,5».
  String rpeNumber(double rpe, String locale) {
    final f = NumberFormat.decimalPattern(locale)
      ..minimumFractionDigits = 0
      ..maximumFractionDigits = 1;
    return f.format(rpe);
  }

  /// «7/10».
  String rpeText(double rpe, String locale) =>
      sessionDetailEffortValue(rpeNumber(rpe, locale));
}
