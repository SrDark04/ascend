import 'dart:async';

import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/settings/weight_unit_controller.dart';
import 'package:ascend/features/workout/rest_permissions.dart';
import 'package:ascend/features/workout/session_controller.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:ascend/ui/components/ascend_tag.dart';
import 'package:ascend/ui/components/number_stepper.dart';
import 'package:ascend/ui/components/stamp_check_button.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Serie ya guardada, en una línea. Tocarla la abre para corregirla.
class CompletedSetRow extends ConsumerStatefulWidget {
  const new({
    required this.number,
    required this.type,
    required this.weightKg,
    required this.reps,
    required this.rir,
    required this.justLogged,
    this.onTap,
    super.key,
  });

  final int number;
  final SetType type;
  final double? weightKg;
  final int? reps;
  final double? rir;

  /// Se acaba de completar: el ✓ aparece con la animación de sello.
  final bool justLogged;

  /// `null` mientras se está guardando.
  final VoidCallback? onTap;

  @override
  ConsumerState<CompletedSetRow> createState() => _CompletedSetRowState();
}

class _CompletedSetRowState extends ConsumerState<CompletedSetRow> {
  // Se fija al crear la fila: aunque la serie pase de «en vuelo» a «de la
  // BD», la animación no se corta ni se repite.
  late final bool _stamp = widget.justLogged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final kg = widget.weightKg ?? 0;
    final weight = '${weightText(kg, unit, locale)} ${l10n.unitName(unit)}';
    final reps = widget.reps ?? 0;
    final typeName = l10n.setTypeName(widget.type);
    final rirLabel = l10n.rirText(widget.rir);

    Widget check = Icon(
      Icons.check_circle,
      color: colors.primaryText,
      size: 28,
    );
    if (_stamp && !MediaQuery.disableAnimationsOf(context)) {
      // Sello rojo: entra grande, girado y transparente, y «estampa».
      check = check
          .animate()
          .fadeIn(duration: 90.ms)
          .scale(
            begin: const Offset(2.6, 2.6),
            end: const Offset(1, 1),
            duration: 280.ms,
            curve: Curves.easeOutBack,
          )
          .rotate(begin: -0.08, end: 0, duration: 280.ms);
    }

    return Semantics(
      button: widget.onTap != null,
      label: l10n.setCompletedSemantics(
        widget.number,
        typeName,
        weight,
        reps,
        rirLabel,
      ),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(AscendShapes.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AscendSpacing.sm,
              vertical: AscendSpacing.sm,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '${widget.number}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AscendSpacing.sm,
                    runSpacing: AscendSpacing.xs,
                    children: [
                      Text(
                        l10n.setSummary(weight, reps),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (widget.type != SetType.working)
                        AscendTag(label: typeName),
                      if (widget.rir != null) AscendTag(label: rirLabel),
                    ],
                  ),
                ),
                check,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Editor de una serie: tipo, carga, repeticiones, RIR y ✓.
///
/// Sirve para la serie pendiente de un ejercicio y para corregir una ya
/// guardada (en ese caso la BD solo cambia al tocar ✓).
class DraftSetRow extends ConsumerWidget {
  const new({
    required this.exerciseId,
    required this.draft,
    required this.number,
    this.ghost,
    super.key,
  });

  final String exerciseId;
  final SetDraft draft;
  final int number;

  /// La misma serie de la sesión anterior (valor «fantasma»), si la hubo.
  final LoggedSet? ghost;

  bool _sameAsDraft(LoggedSet g) =>
      g.weightKg == draft.weightKg &&
      g.reps == draft.reps &&
      g.rir == draft.rir;

  static const List<double> _rirOptions = [
    0.0,
    1.0,
    2.0,
    3.0,
    4.0,
    rirFivePlus,
  ];

  Future<void> _pickType(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(sessionControllerProvider.notifier);
    final chosen = await showModalBottomSheet<SetType>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: RadioGroup<SetType>(
          groupValue: draft.type,
          onChanged: (value) => Navigator.of(context).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AscendSpacing.lg,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.setTypeLabel.toUpperCase(),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
              ),
              for (final type in SetType.values)
                RadioListTile<SetType>(
                  value: type,
                  title: Text(l10n.setTypeName(type)),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) controller.setType(exerciseId, draft.key, chosen);
  }

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref
        .read(sessionControllerProvider.notifier)
        .complete(exerciseId, draft.key);
    // Primera vez que arranca un descanso sin todos los permisos: se
    // explica para qué sirven (una sola vez).
    if (outcome == SaveOutcome.saved && draft.editingSetId == null) {
      if (context.mounted) await maybePromptRestPermissions(context, ref);
    }
    final message = switch (outcome) {
      SaveOutcome.saved => null,
      SaveOutcome.invalid => l10n.sessionInvalidSet,
      SaveOutcome.sessionClosed => l10n.sessionClosedError,
      SaveOutcome.failed => l10n.sessionSaveFailed,
    };
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final unit = ref.watch(weightUnitProvider);
    final controller = ref.read(sessionControllerProvider.notifier);
    final editing = draft.editingSetId != null;
    // El fantasma solo se ofrece mientras la fila no tenga ya esos valores.
    final g = ghost;
    final ghostToShow = g == null || editing || _sameAsDraft(g) ? null : g;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(AscendShapes.radius),
        border: Border.all(color: editing ? colors.primaryText : colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AscendSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      editing
                          ? l10n.setEditing(number)
                          : l10n.setNumber(number),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
                AscendChip(
                  dense: true,
                  showDropdown: true,
                  label: l10n.setTypeName(draft.type),
                  semanticLabel:
                      '${l10n.setTypeLabel}: ${l10n.setTypeName(draft.type)}',
                  selected: false,
                  onSelected: (_) => _pickType(context, ref),
                ),
                if (editing) ...[
                  IconButton(
                    tooltip: l10n.setDiscardChanges,
                    icon: const Icon(Icons.close),
                    onPressed: draft.saving
                        ? null
                        : () => controller.cancelEdit(exerciseId, draft.key),
                  ),
                  IconButton(
                    tooltip: l10n.setDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: draft.saving
                        ? null
                        : () => controller.deleteSet(
                            exerciseId,
                            draft.key,
                            draft.editingSetId!,
                          ),
                  ),
                ],
              ],
            ),
            if (ghostToShow != null)
              _GhostHint(
                line: l10n.setLine(
                  weightKg: ghostToShow.weightKg,
                  reps: ghostToShow.reps,
                  rir: ghostToShow.rir,
                  unit: unit,
                  locale: Localizations.localeOf(context).toLanguageTag(),
                ),
                onAccept: () {
                  unawaited(HapticFeedback.selectionClick());
                  controller.acceptGhost(exerciseId, draft.key, ghostToShow);
                },
              ),
            const SizedBox(height: AscendSpacing.sm),
            NumberStepper(
              label: l10n.setWeightLabel,
              unit: l10n.unitName(unit),
              value: displayWeight(draft.weightKg, unit),
              step: weightStep(unit),
              max: displayWeight(500, unit),
              fractionDigits: 1,
              onChanged: (v) => controller.setWeight(
                exerciseId,
                draft.key,
                storedWeight(v, unit),
              ),
            ),
            const SizedBox(height: AscendSpacing.sm),
            NumberStepper(
              label: l10n.repsLabel,
              value: draft.reps.toDouble(),
              min: 1,
              max: 100,
              onChanged: (v) =>
                  controller.setReps(exerciseId, draft.key, v.round()),
            ),
            const SizedBox(height: AscendSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.rirLabel, style: theme.textTheme.labelMedium),
                      Wrap(
                        spacing: AscendSpacing.xs,
                        children: [
                          for (final rir in _rirOptions)
                            AscendChip(
                              dense: true,
                              label: rir >= rirFivePlus
                                  ? l10n.rirFivePlus
                                  : rir.toStringAsFixed(0),
                              semanticLabel: rir >= rirFivePlus
                                  ? l10n.rirFivePlusSemantics
                                  : l10n.rirSemantics(rir.toStringAsFixed(0)),
                              selected: draft.rir == rir,
                              onSelected: (_) => controller.toggleRir(
                                exerciseId,
                                draft.key,
                                rir,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AscendSpacing.sm),
                StampCheckButton(
                  semanticLabel: editing
                      ? l10n.setSaveChanges
                      : l10n.setCompleteSemantics(number),
                  onPressed: draft.saving
                      ? null
                      : () => _complete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «Anterior: 60 kg × 8 · RIR 2», en gris. Un toque acepta esos valores.
class _GhostHint extends StatelessWidget {
  const new({required this.line, required this.onAccept});

  final String line;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ascendColors;
    return Semantics(
      button: true,
      label: l10n.ghostSemantics(line),
      excludeSemantics: true,
      onTap: onAccept,
      child: InkWell(
        onTap: onAccept,
        borderRadius: BorderRadius.circular(AscendShapes.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AscendShapes.minTouch),
          child: Row(
            children: [
              Icon(Icons.history, size: 18, color: colors.textMuted),
              const SizedBox(width: AscendSpacing.sm),
              Flexible(
                child: Text(
                  l10n.ghostLabel(line),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
