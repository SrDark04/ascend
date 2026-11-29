import 'package:ascend/app/router.dart';
import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/history/history_format.dart';
import 'package:ascend/features/settings/weight_unit_controller.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:ascend/ui/components/stat_tile.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Historial de un ejercicio: lo hecho en cada sesión, con su mejor e1RM.
class ExerciseHistoryScreen extends ConsumerWidget {
  const new({required this.exerciseId, super.key});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logs = ref.watch(exerciseHistoryProvider(exerciseId));
    final name = ref
        .watch(exercisesWithHistoryProvider)
        .value
        ?.where((e) => e.exerciseId == exerciseId)
        .firstOrNull
        ?.name;

    return Scaffold(
      appBar: AppBar(title: Text(name ?? l10n.historySegmentExercises)),
      body: switch (logs) {
        AsyncData(value: final list) when list.isEmpty => EmptyState(
          icon: Icons.show_chart,
          title: name ?? l10n.historySegmentExercises,
          message: l10n.exerciseHistoryEmpty,
        ),
        AsyncData(value: final list) => _Body(logs: list),
        AsyncError() => EmptyState(
          icon: Icons.error_outline,
          title: name ?? l10n.historySegmentExercises,
          message: l10n.sessionSaveFailed,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const new({required this.logs});

  final List<ExerciseSessionLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final material = MaterialLocalizations.of(context);
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final bestE1rm = bestE1rmOf(logs);

    return ListView(
      padding: const EdgeInsets.all(AscendSpacing.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.exerciseHistoryBestE1rm,
                value: bestE1rm == null
                    ? '—'
                    : weightText(bestE1rm, unit, locale),
                unit: bestE1rm == null ? null : l10n.unitName(unit),
                caption: bestE1rm == null ? l10n.exerciseHistoryNoE1rm : null,
                emphasis: bestE1rm != null,
                icon: Icons.emoji_events_outlined,
              ),
            ),
            Expanded(
              child: StatTile(
                label: l10n.exerciseHistorySessionsTitle,
                value: '${logs.length}',
                icon: Icons.event_note_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AscendSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            l10n.exerciseHistorySessionsTitle.toUpperCase(),
            style: theme.textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: AscendSpacing.sm),
        for (final log in logs)
          Card(
            margin: const EdgeInsets.only(bottom: AscendSpacing.md),
            clipBehavior: Clip.antiAlias,
            child: Builder(
              builder: (context) {
                final date = material.formatMediumDate(
                  log.localDate.toLocalDateTime(),
                );
                final e1rm = log.bestE1rm;
                return Semantics(
                  button: true,
                  label: l10n.exerciseHistoryOpenSession(date),
                  excludeSemantics: true,
                  onTap: () =>
                      context.push(AppRoutes.historySession(log.sessionId)),
                  child: InkWell(
                    onTap: () =>
                        context.push(AppRoutes.historySession(log.sessionId)),
                    child: Padding(
                      padding: const EdgeInsets.all(AscendSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  date,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              if (e1rm != null)
                                Text(
                                  l10n.previousE1rm(
                                    l10n.loadText(e1rm, unit, locale),
                                  ),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primaryText,
                                  ),
                                ),
                              Icon(
                                Icons.chevron_right,
                                color: colors.textMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: AscendSpacing.xs),
                          for (final set in log.sets)
                            Text(
                              _setText(l10n, set, unit, locale),
                              style: theme.textTheme.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// «1.  60 kg × 8 · RIR 2», y el tipo si no es una serie efectiva.
String _setText(
  AppLocalizations l10n,
  LoggedSet set,
  WeightUnit unit,
  String locale,
) {
  final line = l10n.setLine(
    weightKg: set.weightKg,
    reps: set.reps,
    rir: set.rir,
    unit: unit,
    locale: locale,
  );
  final type = set.type == SetType.working
      ? ''
      : ' · ${l10n.setTypeName(set.type)}';
  return '${set.setIndex + 1}.  $line$type';
}
