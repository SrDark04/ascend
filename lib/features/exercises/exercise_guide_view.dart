import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/features/exercises/exercise_l10n.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/angled_card.dart';
import 'package:ascend/ui/illustrations/movement_illustration.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';

/// Ilustración y guía de técnica de un ejercicio (1.1b).
class ExerciseGuideView extends StatelessWidget {
  const new({required this.exercise, required this.catalog, super.key});

  final Exercise exercise;
  final ExerciseGuideCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final pattern = catalog.patternFor(exercise.id);
    final guide = catalog.guideFor(exercise.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pattern != null) ...[
          AngledCard(
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: MovementIllustration(
                    pattern: pattern,
                    equipment: exercise.equipment,
                    semanticLabel: l10n.illustrationSemantics(
                      l10n.movementPatternName(pattern),
                    ),
                    startLabel: l10n.illustrationStart,
                    endLabel: l10n.illustrationEnd,
                  ),
                ),
                const SizedBox(height: AscendSpacing.sm),
                ExcludeSemantics(
                  child: Text(
                    l10n.illustrationCaption(l10n.movementPatternName(pattern)),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AscendSpacing.xl),
        ],
        Semantics(
          header: true,
          child: Text(
            l10n.guideTitle.toUpperCase(),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: AscendSpacing.md),
        if (guide == null)
          _Notice(
            icon: Icons.hourglass_empty,
            color: colors.textMuted,
            title: l10n.guidePendingTitle,
            message: l10n.guidePendingMessage,
          )
        else ...[
          _Section(title: l10n.guidePreparation, items: guide.preparation),
          _Section(title: l10n.guideSteps, items: guide.steps, numbered: true),
          _Section(
            title: l10n.guideCues,
            items: guide.cues,
            icon: Icons.check_circle_outline,
            iconColor: colors.success,
          ),
          _Section(
            title: l10n.guideErrors,
            items: guide.commonErrors,
            icon: Icons.warning_amber_rounded,
            iconColor: colors.warning,
          ),
          if (guide.safety case final safety?)
            _Notice(
              icon: Icons.health_and_safety_outlined,
              color: colors.warning,
              title: l10n.guideSafety,
              message: safety,
            ),
        ],
        const SizedBox(height: AscendSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 18, color: colors.textMuted),
            const SizedBox(width: AscendSpacing.sm),
            Expanded(
              child: Text(
                l10n.guideDisclaimer,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const new({
    required this.title,
    required this.items,
    this.numbered = false,
    this.icon,
    this.iconColor,
  });

  final String title;
  final List<String> items;
  final bool numbered;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AscendSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleSmall),
          ),
          const SizedBox(height: AscendSpacing.sm),
          for (final (i, item) in items.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AscendSpacing.sm),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 28,
                      child: numbered
                          ? Text(
                              '${i + 1}.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                icon ?? Icons.circle,
                                size: icon == null ? 6 : 18,
                                color: iconColor ?? colors.textMuted,
                              ),
                            ),
                    ),
                    Expanded(
                      child: Text(item, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Recuadro con ícono + título + texto (el color nunca va solo).
class _Notice extends StatelessWidget {
  const new({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AscendSpacing.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          borderRadius: BorderRadius.circular(AscendShapes.radius),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AscendSpacing.md),
          child: MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(width: AscendSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: AscendSpacing.xs),
                      Text(message, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
