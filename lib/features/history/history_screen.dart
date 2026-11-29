import 'package:ascend/app/router.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/history/history_format.dart';
import 'package:ascend/features/settings/weight_unit_controller.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_tag.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum _HistoryView { sessions, exercises }

/// Pestaña Historial (RF-05): sesiones por fecha y ejercicios con su
/// evolución. El calendario tipo «heatmap» llega con las rachas (Fase 2).
class HistoryScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _HistoryView _view = _HistoryView.sessions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabHistory)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AscendSpacing.lg,
              AscendSpacing.sm,
              AscendSpacing.lg,
              AscendSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_HistoryView>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  minimumSize: WidgetStatePropertyAll(Size(0, 48)),
                ),
                segments: [
                  ButtonSegment(
                    value: _HistoryView.sessions,
                    label: Text(l10n.historySegmentSessions),
                    icon: const Icon(Icons.event_note_outlined),
                  ),
                  ButtonSegment(
                    value: _HistoryView.exercises,
                    label: Text(l10n.historySegmentExercises),
                    icon: const Icon(Icons.fitness_center_outlined),
                  ),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_view) {
              _HistoryView.sessions => const _SessionsList(),
              _HistoryView.exercises => const _ExercisesList(),
            },
          ),
        ],
      ),
    );
  }
}

/// Encabezado de mes o una sesión: lista plana para `ListView.builder`.
sealed class _Row {
  const new();
}

final class _MonthRow extends _Row {
  const new(this.year, this.month);
  final int year;
  final int month;
}

final class _SessionRow extends _Row {
  const new(this.session);
  final SessionSummary session;
}

List<_Row> _withMonthHeaders(List<SessionSummary> sessions) {
  final rows = <_Row>[];
  (int, int)? current;
  for (final s in sessions) {
    final key = (s.localDate.year, s.localDate.month);
    if (key != current) {
      rows.add(_MonthRow(key.$1, key.$2));
      current = key;
    }
    rows.add(_SessionRow(s));
  }
  return rows;
}

class _SessionsList extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(historySessionsProvider)) {
      AsyncData(value: final list) when list.isEmpty => EmptyState(
        icon: Icons.calendar_month_outlined,
        title: l10n.historyEmptyTitle,
        message: l10n.historyEmptyMessage,
      ),
      AsyncData(value: final list) => _SessionsBuilder(sessions: list),
      AsyncError() => EmptyState(
        icon: Icons.error_outline,
        title: l10n.historyEmptyTitle,
        message: l10n.sessionSaveFailed,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _SessionsBuilder extends ConsumerWidget {
  const new({required this.sessions});

  final List<SessionSummary> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = _withMonthHeaders(sessions);
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AscendSpacing.xxl),
      itemCount: rows.length,
      itemBuilder: (context, i) => switch (rows[i]) {
        _MonthRow(:final year, :final month) => Padding(
          padding: const EdgeInsets.fromLTRB(
            AscendSpacing.lg,
            AscendSpacing.lg,
            AscendSpacing.lg,
            AscendSpacing.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              material.formatMonthYear(DateTime(year, month)).toUpperCase(),
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
        _SessionRow(:final session) => _SessionCard(session: session),
      },
    );
  }
}

class _SessionCard extends ConsumerWidget {
  const new({required this.session});

  final SessionSummary session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final material = MaterialLocalizations.of(context);
    final unit = ref.watch(weightUnitProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final date = material.formatMediumDate(session.localDate.toLocalDateTime());
    final names = session.exerciseNames.join(' · ');
    final summary = l10n.repeatSummary(
      session.exerciseNames.length,
      session.setCount,
    );
    final duration = session.duration;
    final rpe = session.sessionRpe;
    final volume = session.volumeKg;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AscendSpacing.lg,
        vertical: AscendSpacing.xs,
      ),
      child: Semantics(
        button: true,
        label: l10n.historyCardSemantics(date, summary, names),
        excludeSemantics: true,
        onTap: () => context.push(AppRoutes.historySession(session.id)),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(AppRoutes.historySession(session.id)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.all(AscendSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(date, style: theme.textTheme.titleMedium),
                        ),
                        if (duration != null)
                          Text(
                            l10n.durationText(duration),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        const SizedBox(width: AscendSpacing.xs),
                        Icon(Icons.chevron_right, color: colors.textMuted),
                      ],
                    ),
                    const SizedBox(height: AscendSpacing.xs),
                    Text(
                      names,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AscendSpacing.sm),
                    Wrap(
                      spacing: AscendSpacing.sm,
                      runSpacing: AscendSpacing.xs,
                      children: [
                        AscendTag(label: summary),
                        if (volume > 0)
                          AscendTag(
                            label: l10n.historyCardVolume(
                              l10n.loadText(volume, unit, locale),
                            ),
                          ),
                        if (rpe != null)
                          AscendTag(
                            label: l10n.historyCardRpe(
                              l10n.rpeNumber(rpe, locale),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExercisesList extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_ExercisesList> createState() => _ExercisesListState();
}

class _ExercisesListState extends ConsumerState<_ExercisesList> {
  String _query = '';

  /// Sin tildes ni mayúsculas, para que «dominadas» encuentre «Dominadás».
  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final material = MaterialLocalizations.of(context);

    return switch (ref.watch(exercisesWithHistoryProvider)) {
      AsyncData(value: final list) when list.isEmpty => EmptyState(
        icon: Icons.fitness_center_outlined,
        title: l10n.historyExercisesEmptyTitle,
        message: l10n.historyExercisesEmptyMessage,
      ),
      AsyncData(value: final list) => Builder(
        builder: (context) {
          final q = _fold(_query.trim());
          final shown = [
            for (final e in list)
              if (q.isEmpty || _fold(e.name).contains(q)) e,
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AscendSpacing.lg,
                  vertical: AscendSpacing.xs,
                ),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l10n.historySearchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(AscendSpacing.xl),
                        child: Text(
                          l10n.historyNoMatches,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          bottom: AscendSpacing.xxl,
                        ),
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final e = shown[i];
                          final last = l10n.historyLastTrained(
                            material.formatMediumDate(
                              e.lastDate.toLocalDateTime(),
                            ),
                          );
                          final count = l10n.historySessionsCount(
                            e.sessionCount,
                          );
                          return MergeSemantics(
                            child: ListTile(
                              minTileHeight: 64,
                              title: Text(e.name),
                              subtitle: Text('$count · $last'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(
                                AppRoutes.historyExercise(e.exerciseId),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      AsyncError() => EmptyState(
        icon: Icons.error_outline,
        title: l10n.historyExercisesEmptyTitle,
        message: l10n.sessionSaveFailed,
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}
