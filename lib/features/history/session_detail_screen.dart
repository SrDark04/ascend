import 'package:ascend/app/router.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/history/history_format.dart';
import 'package:ascend/features/settings/weight_unit_controller.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/ascend_tag.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:ascend/ui/components/stat_tile.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Detalle de una sesión terminada: totales, notas y todas sus series.
class SessionDetailScreen extends ConsumerWidget {
  const new({required this.sessionId, super.key});

  final String sessionId;

  Future<void> _repeat(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (ref.read(activeSessionProvider).value != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.sessionDetailRepeatBusy)),
      );
      return;
    }
    await ref.read(repeatSessionProvider).execute(sessionId);
    if (context.mounted) context.go(AppRoutes.train);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    SessionDetail session,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sessionDetailDeleteTitle),
        content: Text(l10n.sessionDetailDeleteMessage(session.totalSets)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.sessionDetailDeleteConfirm),
          ),
        ],
      ),
    );
    if (!(ok ?? false)) return;
    await ref.read(finishSessionProvider).discard(session.id);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.history);
    }
    messenger.showSnackBar(SnackBar(content: Text(l10n.sessionDetailDeleted)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final detail = ref.watch(sessionDetailProvider(sessionId));
    final session = detail.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          session == null
              ? l10n.sessionDetailTitle
              : material.formatMediumDate(session.localDate.toLocalDateTime()),
        ),
        actions: [
          if (session != null)
            PopupMenuButton<void>(
              itemBuilder: (context) => [
                PopupMenuItem<void>(
                  onTap: () => _delete(context, ref, session),
                  child: Text(l10n.sessionDetailDelete),
                ),
              ],
            ),
        ],
      ),
      body: switch (detail) {
        AsyncData(value: final s?) => _DetailBody(
          session: s,
          onRepeat: () => _repeat(context, ref),
        ),
        AsyncData() => EmptyState(
          icon: Icons.event_busy_outlined,
          title: l10n.sessionDetailTitle,
          message: l10n.sessionDetailNotFound,
        ),
        AsyncError() => EmptyState(
          icon: Icons.error_outline,
          title: l10n.sessionDetailTitle,
          message: l10n.sessionSaveFailed,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const new({required this.session, required this.onRepeat});

  final SessionDetail session;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final duration = session.duration;
    final rpe = session.sessionRpe;
    final volume = session.volumeKg;
    final notes = session.notes;

    return ListView(
      padding: const EdgeInsets.all(AscendSpacing.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.sessionDetailDuration,
                value: duration == null ? '—' : l10n.durationText(duration),
                icon: Icons.timer_outlined,
              ),
            ),
            Expanded(
              child: StatTile(
                label: l10n.sessionDetailSets,
                value: '${session.totalSets}',
                icon: Icons.format_list_numbered,
              ),
            ),
          ],
        ),
        const SizedBox(height: AscendSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatTile(
                label: l10n.sessionDetailVolume,
                value: weightText(volume, unit, locale),
                unit: l10n.unitName(unit),
                icon: Icons.scale_outlined,
              ),
            ),
            Expanded(
              child: StatTile(
                label: l10n.sessionDetailEffort,
                value: rpe == null ? '—' : l10n.rpeText(rpe, locale),
                caption: rpe == null ? l10n.sessionDetailEffortNone : null,
                icon: Icons.local_fire_department_outlined,
              ),
            ),
          ],
        ),
        if (notes != null && notes.isNotEmpty) ...[
          const SizedBox(height: AscendSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              l10n.sessionDetailNotes.toUpperCase(),
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: AscendSpacing.xs),
          Text(notes, style: theme.textTheme.bodyLarge),
        ],
        const SizedBox(height: AscendSpacing.lg),
        for (final entry in session.entries) _EntryCard(entry: entry),
        const SizedBox(height: AscendSpacing.md),
        AscendButton(
          label: l10n.sessionDetailRepeat,
          icon: Icons.replay,
          expanded: true,
          onPressed: onRepeat,
        ),
      ],
    );
  }
}

class _EntryCard extends ConsumerWidget {
  const new({required this.entry});

  final SessionEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final best = bestSetOf(entry.sets);
    final e1rm = e1rmOfSet(best);

    return Card(
      margin: const EdgeInsets.only(bottom: AscendSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AscendSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: l10n.sessionDetailExerciseHistory(entry.exerciseName),
              excludeSemantics: true,
              child: InkWell(
                onTap: () =>
                    context.push(AppRoutes.historyExercise(entry.exerciseId)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.exerciseName,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Icon(Icons.show_chart, color: colors.primaryText),
                    ],
                  ),
                ),
              ),
            ),
            if (e1rm != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AscendSpacing.xs),
                child: Text(
                  l10n.previousE1rm(l10n.loadText(e1rm, unit, locale)),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primaryText,
                  ),
                ),
              ),
            for (final (i, set) in entry.sets.indexed)
              MergeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${i + 1}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          l10n.setLine(
                            weightKg: set.weightKg,
                            reps: set.reps,
                            rir: set.rir,
                            unit: unit,
                            locale: locale,
                          ),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Wrap(
                        spacing: AscendSpacing.xs,
                        children: [
                          if (set.type != SetType.working)
                            AscendTag(
                              label: l10n.setTypeName(set.type),
                              tone: AscendTagTone.muted,
                            ),
                          if (identical(set, best))
                            AscendTag(
                              label: l10n.sessionDetailBestSet,
                              tone: AscendTagTone.accent,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
