import 'package:ascend/app/providers.dart';
import 'package:ascend/app/router.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/workout/exercise_entry_card.dart';
import 'package:ascend/features/workout/finish_session_flow.dart';
import 'package:ascend/features/workout/rest_timer_bar.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:ascend/ui/theme/typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// La sesión en curso: cronómetro, ejercicios con sus series (se pueden
/// reordenar), y «Añadir ejercicio» / «Terminar» al alcance del pulgar.
class ActiveSessionView extends ConsumerWidget {
  const new({required this.session, super.key});

  final ActiveSession session;

  Future<void> _addExercises(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(workoutRepositoryProvider);
    final ids = await context.push<List<String>>(AppRoutes.pickExercises);
    if (ids != null && ids.isNotEmpty) {
      await repo.addExercises(session.id, ids);
    }
  }

  Future<void> _onReorder(WidgetRef ref, int oldIndex, int newIndex) {
    final ids = [for (final e in session.entries) e.id];
    ids.insert(newIndex, ids.removeAt(oldIndex));
    return ref
        .read(workoutRepositoryProvider)
        .reorderExercises(session.id, ids);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        _SessionHeader(session: session),
        Expanded(
          child: session.entries.isEmpty
              ? EmptyState(
                  icon: Icons.fitness_center_outlined,
                  title: l10n.sessionEmptyTitle,
                  message: l10n.sessionEmptyMessage,
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(
                    AscendSpacing.lg,
                    AscendSpacing.sm,
                    AscendSpacing.lg,
                    AscendSpacing.lg,
                  ),
                  itemCount: session.entries.length,
                  onReorderItem: (o, n) => _onReorder(ref, o, n),
                  itemBuilder: (context, i) => Padding(
                    key: ValueKey(session.entries[i].id),
                    padding: const EdgeInsets.only(bottom: AscendSpacing.md),
                    child: ExerciseEntryCard(
                      session: session,
                      entry: session.entries[i],
                      index: i,
                    ),
                  ),
                ),
        ),
        const RestTimerBar(),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.ascendColors.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AscendSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: AscendButton(
                    label: l10n.sessionAddExercise,
                    icon: Icons.add,
                    variant: AscendButtonVariant.secondary,
                    expanded: true,
                    onPressed: () => _addExercises(context, ref),
                  ),
                ),
                const SizedBox(width: AscendSpacing.sm),
                Expanded(
                  child: AscendButton(
                    label: l10n.sessionFinish,
                    icon: Icons.flag_outlined,
                    expanded: true,
                    onPressed: () => runFinishFlow(context, ref, session),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SessionHeader extends ConsumerWidget {
  const new({required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ascendColors;
    final now =
        ref.watch(sessionTickProvider).value ?? ref.watch(clockProvider).now();
    final time = formatStopwatch(session.elapsed(now));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AscendSpacing.lg,
        AscendSpacing.xs,
        AscendSpacing.lg,
        AscendSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 20, color: colors.primaryText),
          const SizedBox(width: AscendSpacing.sm),
          Semantics(
            label: l10n.sessionElapsedSemantics(time),
            excludeSemantics: true,
            child: Text(
              time,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontFeatures: AscendFonts.tabular),
            ),
          ),
          const SizedBox(width: AscendSpacing.md),
          // Flexible: con letra grande se ajusta en vez de desbordar.
          Expanded(
            child: Text(
              l10n.sessionSetsCount(session.totalSets),
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
