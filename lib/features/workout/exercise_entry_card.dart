import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/settings/weight_unit_controller.dart';
import 'package:ascend/features/workout/rest_config_sheet.dart';
import 'package:ascend/features/workout/session_controller.dart';
import 'package:ascend/features/workout/set_row.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _EntryAction { moveUp, moveDown, rest, remove }

/// Un ejercicio de la sesión con sus series. Las guardadas se ven en una
/// línea; la pendiente (y la que se corrige) con todos los controles.
class ExerciseEntryCard extends ConsumerWidget {
  const new({
    required this.session,
    required this.entry,
    required this.index,
    super.key,
  });

  final ActiveSession session;
  final SessionEntry entry;

  /// Posición actual (para arrastrar y mover).
  final int index;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _EntryAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final ids = [for (final e in session.entries) e.id];
    switch (action) {
      case _EntryAction.moveUp when index > 0:
        ids.insert(index - 1, ids.removeAt(index));
        await repo.reorderExercises(session.id, ids);
      case _EntryAction.moveDown when index < ids.length - 1:
        ids.insert(index + 1, ids.removeAt(index));
        await repo.reorderExercises(session.id, ids);
      case _EntryAction.rest:
        final choice = await showModalBottomSheet<RestChoice>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => RestConfigSheet(
            exerciseName: entry.exerciseName,
            currentSeconds: entry.restSeconds,
          ),
        );
        if (choice != null) {
          await repo.setExerciseRest(entry.exerciseId, choice.seconds);
        }
      case _EntryAction.remove:
        if (entry.sets.isNotEmpty) {
          final ok = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(l10n.entryRemoveTitle),
              content: Text(l10n.entryRemoveMessage(entry.sets.length)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(l10n.actionCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(l10n.entryRemoveConfirm),
                ),
              ],
            ),
          );
          if (ok != true) return;
        }
        await repo.removeExercise(entry.id);
      case _EntryAction.moveUp || _EntryAction.moveDown:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = ref.read(sessionControllerProvider.notifier);
    final drafts = ref.watch(
      sessionControllerProvider.select((s) => s.draftsFor(entry.exerciseId)),
    );
    final previous = ref
        .watch(previousPerformanceProvider)
        .value?[entry.exerciseId];

    final rows = <Widget>[];
    var number = 0;
    for (final set in entry.sets) {
      number++;
      final editing = drafts.where((d) => d.editingSetId == set.id).firstOrNull;
      rows.add(
        editing != null
            ? DraftSetRow(
                key: ValueKey('draft-${editing.key}'),
                exerciseId: entry.exerciseId,
                draft: editing,
                number: number,
                ghost: previous?.setAt(number - 1),
              )
            : CompletedSetRow(
                key: ValueKey('set-${set.id}'),
                number: number,
                type: set.type,
                weightKg: set.weightKg,
                reps: set.reps,
                rir: set.rir,
                justLogged: controller.isFresh(set.id),
                onTap: () => controller.beginEdit(entry, set),
              ),
      );
    }
    // Series ya enviadas a guardar (UI optimista), antes de que lleguen de
    // la BD: se ven completadas al instante, con la animación de sello.
    for (final d in drafts.where((d) => d.savedId != null)) {
      number++;
      rows.add(
        CompletedSetRow(
          key: ValueKey('set-${d.savedId}'),
          number: number,
          type: d.type,
          weightKg: d.weightKg,
          reps: d.reps,
          rir: d.rir,
          justLogged: true,
        ),
      );
    }
    for (final d in drafts.where((d) => d.isPending)) {
      number++;
      rows.add(
        DraftSetRow(
          key: ValueKey('draft-${d.key}'),
          exerciseId: entry.exerciseId,
          draft: d,
          number: number,
          ghost: previous?.setAt(number - 1),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AscendSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: l10n.entryDragHandle(entry.exerciseName),
                    child: const SizedBox.square(
                      dimension: AscendShapes.minTouch,
                      child: Icon(Icons.drag_indicator),
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      entry.exerciseName,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                PopupMenuButton<_EntryAction>(
                  tooltip: l10n.entryMenu(entry.exerciseName),
                  onSelected: (a) => _onAction(context, ref, a),
                  itemBuilder: (context) => [
                    if (index > 0)
                      PopupMenuItem(
                        value: _EntryAction.moveUp,
                        child: Text(l10n.entryMoveUp),
                      ),
                    if (index < session.entries.length - 1)
                      PopupMenuItem(
                        value: _EntryAction.moveDown,
                        child: Text(l10n.entryMoveDown),
                      ),
                    PopupMenuItem(
                      value: _EntryAction.rest,
                      child: Text(
                        l10n.restConfigItem(
                          l10n.restText(
                            entry.restSeconds ?? RestRules.defaultSeconds,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuItem(
                      value: _EntryAction.remove,
                      child: Text(l10n.entryRemove),
                    ),
                  ],
                ),
              ],
            ),
            if (previous != null) _PreviousBest(previous: previous),
            for (final row in rows) ...[
              row,
              const SizedBox(height: AscendSpacing.xs),
            ],
          ],
        ),
      ),
    );
  }
}

/// «Mejor serie anterior (12 nov): 80 kg × 5» y su e1RM estimado.
class _PreviousBest extends ConsumerWidget {
  const new({required this.previous});

  final PreviousPerformance previous;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final best = previous.best;
    if (best == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = MaterialLocalizations.of(context)
        .formatShortMonthDay(previous.localDate.toLocalDateTime());
    final line = l10n.setLine(
      weightKg: best.weightKg,
      reps: best.reps,
      rir: best.rir,
      unit: unit,
      locale: locale,
    );
    final e1rm = previous.bestE1rm;
    final e1rmText = e1rm == null
        ? null
        : '${weightText(e1rm, unit, locale)} ${l10n.unitName(unit)}';
    final muted = theme.textTheme.bodySmall?.copyWith(color: colors.textMuted);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AscendSpacing.sm,
        0,
        AscendSpacing.sm,
        AscendSpacing.sm,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.previousBest(date, line), style: muted),
            if (e1rmText != null)
              Semantics(
                label: l10n.previousE1rmSemantics(e1rmText),
                excludeSemantics: true,
                child: Text(
                  l10n.previousE1rm(e1rmText),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primaryText,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
