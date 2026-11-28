import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/number_stepper.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';

/// Lo elegido en la hoja: [seconds] `null` = volver al predeterminado.
class RestChoice {
  const new(this.seconds);

  final int? seconds;
}

/// Hoja para configurar el descanso de un ejercicio (15–600 s).
class RestConfigSheet extends StatefulWidget {
  const new({
    required this.exerciseName,
    required this.currentSeconds,
    super.key,
  });

  final String exerciseName;

  /// El configurado, o `null` si usa el predeterminado.
  final int? currentSeconds;

  @override
  State<RestConfigSheet> createState() => _RestConfigSheetState();
}

class _RestConfigSheetState extends State<RestConfigSheet> {
  late int _seconds = widget.currentSeconds ?? RestRules.defaultSeconds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AscendSpacing.lg,
          0,
          AscendSpacing.lg,
          AscendSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.restConfigTitle(widget.exerciseName).toUpperCase(),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: AscendSpacing.xs),
            Text(l10n.restConfigHelp, style: theme.textTheme.bodySmall),
            const SizedBox(height: AscendSpacing.lg),
            NumberStepper(
              label: l10n.restSecondsLabel,
              unit: 's',
              value: _seconds.toDouble(),
              step: RestRules.stepSeconds.toDouble(),
              min: RestRules.minConfiguredSeconds.toDouble(),
              max: RestRules.maxConfiguredSeconds.toDouble(),
              fractionDigits: 0,
              onChanged: (v) => setState(() => _seconds = v.round()),
            ),
            Center(
              child: Text(
                l10n.restText(_seconds),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: AscendSpacing.lg),
            AscendButton(
              label: l10n.restConfigSave,
              icon: Icons.check,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(RestChoice(_seconds)),
            ),
            const SizedBox(height: AscendSpacing.xs),
            AscendButton(
              label: l10n.restConfigReset(
                l10n.restText(RestRules.defaultSeconds),
              ),
              variant: AscendButtonVariant.ghost,
              expanded: true,
              onPressed: () =>
                  Navigator.of(context).pop(const RestChoice(null)),
            ),
          ],
        ),
      ),
    );
  }
}
