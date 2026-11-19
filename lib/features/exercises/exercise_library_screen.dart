import 'package:ascend/app/router.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/features/exercises/exercise_l10n.dart';
import 'package:ascend/features/exercises/exercise_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:ascend/ui/components/ascend_tag.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Biblioteca de ejercicios: búsqueda, filtros por músculo y equipo, y
/// acceso a crear o ver cada ejercicio (RF-01, RF-02).
class ExerciseLibraryScreen extends ConsumerStatefulWidget {
  const new({super.key, this.pickMode = false});

  /// Modo «elegir»: sirve para añadir ejercicios a la sesión. Tocar un
  /// ejercicio lo marca (selección múltiple) y el botón de abajo devuelve
  /// los ids elegidos en lugar de abrir la ficha.
  final bool pickMode;

  @override
  ConsumerState<ExerciseLibraryScreen> createState() =>
      _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends ConsumerState<ExerciseLibraryScreen> {
  final Set<String> _selected = {};

  late final TextEditingController _search = TextEditingController(
    text: ref.read(exerciseFilterProvider).query,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filter = ref.watch(exerciseFilterProvider);
    final controller = ref.read(exerciseFilterProvider.notifier);
    final seed = ref.watch(exerciseSeedProvider);
    final exercises = ref.watch(filteredExercisesProvider);
    final muscles = ref.watch(musclesProvider).value ?? const [];
    final muscleNames = {for (final m in muscles) m.id: m.name};

    String label(String base, int count) =>
        count == 0 ? base : l10n.exerciseFilterWithCount(base, count);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.pickMode ? l10n.pickTitle : l10n.exerciseLibraryTitle,
        ),
        actions: [
          if (!widget.pickMode)
            IconButton(
              tooltip: l10n.exerciseNew,
              icon: const Icon(Icons.add),
              onPressed: () => context.go(AppRoutes.exerciseNew),
            ),
        ],
      ),
      bottomNavigationBar: widget.pickMode
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AscendSpacing.md),
                child: AscendButton(
                  label: l10n.pickAdd(_selected.length),
                  icon: Icons.add,
                  expanded: true,
                  onPressed: _selected.isEmpty
                      ? null
                      : () => context.pop(_selected.toList()),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AscendSpacing.lg,
              AscendSpacing.sm,
              AscendSpacing.lg,
              AscendSpacing.sm,
            ),
            child: TextField(
              controller: _search,
              onChanged: controller.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.exerciseSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.exerciseSearchClear,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          controller.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: AscendShapes.minTouch,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: AscendSpacing.lg),
                    children: [
                      AscendChip(
                        dense: true,
                        showDropdown: true,
                        label: label(
                          l10n.exerciseFilterMuscle,
                          filter.muscleIds.length,
                        ),
                        semanticLabel: l10n.exerciseFilterOpenSemantics(
                          label(
                            l10n.exerciseFilterMuscle,
                            filter.muscleIds.length,
                          ),
                        ),
                        selected: filter.muscleIds.isNotEmpty,
                        onSelected: (_) => _pickMuscles(context),
                      ),
                      const SizedBox(width: AscendSpacing.sm),
                      AscendChip(
                        dense: true,
                        showDropdown: true,
                        label: label(
                          l10n.exerciseFilterEquipment,
                          filter.equipment.length,
                        ),
                        semanticLabel: l10n.exerciseFilterOpenSemantics(
                          label(
                            l10n.exerciseFilterEquipment,
                            filter.equipment.length,
                          ),
                        ),
                        selected: filter.equipment.isNotEmpty,
                        onSelected: (_) => _pickEquipment(context),
                      ),
                      const SizedBox(width: AscendSpacing.sm),
                      AscendChip(
                        dense: true,
                        label: l10n.exerciseFilterShowHidden,
                        semanticLabel: l10n.exerciseFilterShowHiddenSemantics,
                        selected: filter.includeArchived,
                        onSelected: (_) => controller.toggleArchived(),
                      ),
                      if (!filter.isEmpty)
                        TextButton(
                          onPressed: () {
                            _search.clear();
                            controller.clear();
                          },
                          child: Text(l10n.exerciseFilterClear),
                        ),
                    ],
                  ),
                ),
              ),
              if (exercises case AsyncData(value: final list))
                Padding(
                  padding: const EdgeInsets.only(
                    left: AscendSpacing.sm,
                    right: AscendSpacing.lg,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.exerciseResultCount(list.length),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: switch ((seed, exercises)) {
              (AsyncError(), _) || (_, AsyncError()) => EmptyState(
                icon: Icons.error_outline,
                title: l10n.exerciseNoResultsTitle,
                message: l10n.exerciseLoadError,
              ),
              (AsyncLoading(), _) || (_, AsyncLoading()) => const Center(
                child: CircularProgressIndicator(),
              ),
              (_, AsyncData(value: final list)) when list.isEmpty => EmptyState(
                icon: Icons.search_off,
                title: l10n.exerciseNoResultsTitle,
                message: l10n.exerciseNoResultsMessage,
              ),
              (_, AsyncData(value: final list)) => ListView.separated(
                padding: const EdgeInsets.only(bottom: AscendSpacing.xl),
                itemCount: list.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, indent: AscendSpacing.lg),
                itemBuilder: (context, i) {
                  final e = list[i];
                  return _ExerciseTile(
                    exercise: e,
                    muscleNames: muscleNames,
                    selected: widget.pickMode ? _selected.contains(e.id) : null,
                    onTap: widget.pickMode
                        ? () => setState(
                            () => _selected.contains(e.id)
                                ? _selected.remove(e.id)
                                : _selected.add(e.id),
                          )
                        : null,
                  );
                },
              ),
            },
          ),
        ],
      ),
    );
  }

  // La hoja inferior puede reconstruirse cuando esta pantalla ya no está
  // activa (p. ej. al cambiar de pestaña con la hoja abierta): todo lo que
  // necesita se lee ANTES de abrirla, nunca con `ref` dentro del builder.
  Future<void> _pickMuscles(BuildContext context) async {
    final muscles = ref.read(musclesProvider).value ?? const [];
    final initial = ref.read(exerciseFilterProvider).muscleIds;
    final controller = ref.read(exerciseFilterProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MultiSelectSheet<String>(
        title: l10n.exerciseFilterMuscle,
        help: l10n.exerciseFilterMuscleHelp,
        sections: {
          for (final region in MuscleRegion.values)
            l10n.muscleRegionName(region): {
              for (final m in muscles)
                if (m.region == region) m.id: m.name,
            },
        },
        initial: initial,
      ),
    );
    if (result != null) controller.setMuscles(result);
  }

  Future<void> _pickEquipment(BuildContext context) async {
    final initial = ref.read(exerciseFilterProvider).equipment;
    final controller = ref.read(exerciseFilterProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final result = await showModalBottomSheet<Set<Equipment>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MultiSelectSheet<Equipment>(
        title: l10n.exerciseFilterEquipment,
        sections: {
          '': {for (final e in Equipment.values) e: l10n.equipmentName(e)},
        },
        initial: initial,
      ),
    );
    if (result != null) controller.setEquipment(result);
  }
}

class _ExerciseTile extends StatelessWidget {
  const new({
    required this.exercise,
    required this.muscleNames,
    this.selected,
    this.onTap,
  });

  final Exercise exercise;
  final Map<String, String> muscleNames;

  /// En modo «elegir»: si está marcado. `null` fuera de ese modo.
  final bool? selected;

  /// Por defecto abre la ficha.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final e = exercise;
    final tags = <AscendTag>[
      for (final id in e.primaryMuscleIds)
        if (muscleNames[id] case final name?) AscendTag(label: name),
      if (e.equipment case final eq?) AscendTag(label: l10n.equipmentName(eq)),
      if (e.isCustom)
        AscendTag(label: l10n.exerciseCustomBadge, tone: AscendTagTone.accent),
      if (e.isArchived)
        AscendTag(
          label: e.isCustom
              ? l10n.exerciseArchivedBadge
              : l10n.exerciseHiddenBadge,
          tone: AscendTagTone.muted,
          icon: Icons.visibility_off_outlined,
        ),
    ];
    final picked = selected;
    return MergeSemantics(
      child: Semantics(
        selected: picked,
        child: InkWell(
          onTap: onTap ?? () => context.go(AppRoutes.exerciseDetail(e.id)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AscendSpacing.lg,
                AscendSpacing.md,
                AscendSpacing.sm,
                AscendSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: e.isArchived ? colors.textMuted : null,
                          ),
                        ),
                        const SizedBox(height: AscendSpacing.xs + 2),
                        Wrap(
                          spacing: AscendSpacing.xs + 2,
                          runSpacing: AscendSpacing.xs,
                          children: tags,
                        ),
                      ],
                    ),
                  ),
                  if (picked == null)
                    Icon(Icons.chevron_right, color: colors.textMuted)
                  else
                    Icon(
                      picked ? Icons.check_circle : Icons.circle_outlined,
                      color: picked ? colors.primaryText : colors.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior con fichas de selección múltiple.
class _MultiSelectSheet<T> extends StatefulWidget {
  const new({
    required this.title,
    required this.initial,
    required this.sections,
    this.help,
  });

  final String title;
  final String? help;

  /// Opciones por sección; una sección con título vacío no lo muestra.
  final Map<String, Map<T, String>> sections;
  final Set<T> initial;

  @override
  State<_MultiSelectSheet<T>> createState() => _MultiSelectSheetState<T>();
}

class _MultiSelectSheetState<T> extends State<_MultiSelectSheet<T>> {
  late final Set<T> _selected = {...widget.initial};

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
                widget.title.toUpperCase(),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            if (widget.help != null) ...[
              const SizedBox(height: AscendSpacing.xs),
              Text(widget.help!, style: theme.textTheme.bodySmall),
            ],
            for (final MapEntry(key: header, value: options)
                in widget.sections.entries)
              if (options.isNotEmpty) ...[
                const SizedBox(height: AscendSpacing.md),
                if (header.isNotEmpty) ...[
                  Text(header, style: theme.textTheme.labelMedium),
                  const SizedBox(height: AscendSpacing.xs),
                ],
                Wrap(
                  spacing: AscendSpacing.sm,
                  children: [
                    for (final MapEntry(key: value, value: name)
                        in options.entries)
                      AscendChip(
                        dense: true,
                        label: name,
                        selected: _selected.contains(value),
                        onSelected: (s) => setState(
                          () => s
                              ? _selected.add(value)
                              : _selected.remove(value),
                        ),
                      ),
                  ],
                ),
              ],
            const SizedBox(height: AscendSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: AscendButton(
                    label: l10n.exerciseFilterClear,
                    variant: AscendButtonVariant.ghost,
                    onPressed: () => setState(_selected.clear),
                  ),
                ),
                const SizedBox(width: AscendSpacing.sm),
                Expanded(
                  child: AscendButton(
                    label: l10n.exerciseFilterApply,
                    onPressed: () => Navigator.of(context).pop(_selected),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
