import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';

/// Lo que el usuario indica al terminar la sesión.
class FinishForm {
  const new({this.sessionRpe, this.notes});

  /// sRPE, escala CR-10 (0–10); `null` si lo omite.
  final double? sessionRpe;
  final String? notes;
}

/// Hoja para terminar la sesión: duración, sRPE (0–10) y notas opcionales.
class FinishSessionSheet extends StatefulWidget {
  const new({required this.duration, super.key});

  final Duration duration;

  @override
  State<FinishSessionSheet> createState() => _FinishSessionSheetState();
}

class _FinishSessionSheetState extends State<FinishSessionSheet> {
  final _notes = TextEditingController();
  int? _rpe;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _submit({required bool withRpe}) => Navigator.of(context).pop(
    FinishForm(
      sessionRpe: withRpe ? _rpe?.toDouble() : null,
      notes: _notes.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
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
                  l10n.finishTitle.toUpperCase(),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AscendSpacing.xs),
              Text(
                l10n.finishDuration(l10n.durationText(widget.duration)),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AscendSpacing.lg),
              Text(l10n.finishRpeQuestion, style: theme.textTheme.titleSmall),
              const SizedBox(height: AscendSpacing.xs),
              Wrap(
                spacing: AscendSpacing.xs,
                children: [
                  for (var i = 0; i <= 10; i++)
                    AscendChip(
                      dense: true,
                      label: '$i',
                      semanticLabel: l10n.finishRpeSemantics(i),
                      selected: _rpe == i,
                      onSelected: (selected) =>
                          setState(() => _rpe = selected ? i : null),
                    ),
                ],
              ),
              Text(
                l10n.finishRpeHelp,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: AscendSpacing.lg),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.finishNotesLabel),
              ),
              const SizedBox(height: AscendSpacing.lg),
              AscendButton(
                label: l10n.finishSave,
                icon: Icons.check,
                expanded: true,
                onPressed: _rpe == null ? null : () => _submit(withRpe: true),
              ),
              const SizedBox(height: AscendSpacing.xs),
              AscendButton(
                label: l10n.finishSkipRpe,
                variant: AscendButtonVariant.ghost,
                expanded: true,
                onPressed: () => _submit(withRpe: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
