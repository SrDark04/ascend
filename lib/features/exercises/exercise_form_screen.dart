import 'package:ascend/app/router.dart';
import 'package:ascend/application/usecases/exercise_library.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/features/exercises/exercise_guide_view.dart';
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

/// Crear, ver o editar un ejercicio. Sin [exerciseId], crea uno propio.
/// Los del seed se muestran en solo lectura y solo se pueden ocultar.
class ExerciseFormScreen extends ConsumerWidget {
  const new({super.key, this.exerciseId});

  final String? exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = exerciseId;
    if (id == null) return const _EditableExercise();

    final exercise = ref
        .watch(exercisesProvider)
        .whenData((all) => all.where((e) => e.id == id).firstOrNull);
    return switch (exercise) {
      AsyncData(value: final exercise?) when exercise.isCustom =>
        _EditableExercise(initial: exercise),
      AsyncData(value: final exercise?) => _SeedExercise(exercise: exercise),
      AsyncData() || AsyncError() => Scaffold(
        appBar: AppBar(title: Text(l10n.exerciseDetail)),
        body: EmptyState(
          icon: Icons.search_off,
          title: l10n.exerciseDetail,
          message: l10n.exerciseNotFound,
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: Text(l10n.exerciseDetail)),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

void _showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Ejercicio del seed: datos, ilustración y guía de técnica, y
/// ocultar/mostrar. No se edita.
class _SeedExercise extends ConsumerWidget {
  const new({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final muscles = ref.watch(musclesProvider).value ?? const [];
    final names = {for (final m in muscles) m.id: m.name};
    final catalog = ref.watch(exerciseGuidesProvider);
    final library = ref.read(exerciseLibraryProvider);
    final e = exercise;

    Widget tagRow(String title, List<AscendTag> tags) => tags.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: AscendSpacing.md),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.labelMedium),
                  const SizedBox(height: AscendSpacing.xs),
                  Wrap(spacing: 6, runSpacing: 4, children: tags),
                ],
              ),
            ),
          );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.exerciseDetail)),
      body: ListView(
        padding: const EdgeInsets.all(AscendSpacing.lg),
        children: [
          Semantics(
            header: true,
            child: Text(e.name, style: theme.textTheme.headlineLarge),
          ),
          if (e.isArchived) ...[
            const SizedBox(height: AscendSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: AscendTag(
                label: l10n.exerciseHiddenBadge,
                tone: AscendTagTone.muted,
                icon: Icons.visibility_off_outlined,
              ),
            ),
          ],
          const SizedBox(height: AscendSpacing.lg),
          tagRow(l10n.exercisePrimaryLabel, [
            for (final id in e.primaryMuscleIds)
              if (names[id] case final n?) AscendTag(label: n),
          ]),
          tagRow(l10n.exerciseSecondaryLabel, [
            for (final id in e.secondaryMuscleIds)
              if (names[id] case final n?) AscendTag(label: n),
          ]),
          tagRow(l10n.exerciseEquipmentLabel, [
            if (e.equipment case final eq?)
              AscendTag(label: l10n.equipmentName(eq)),
            if (e.mechanics case final m?)
              AscendTag(label: l10n.mechanicsName(m)),
            if (e.isUnilateral) AscendTag(label: l10n.exerciseUnilateralBadge),
          ]),
          const SizedBox(height: AscendSpacing.md),
          switch (catalog) {
            AsyncData(value: final c) => ExerciseGuideView(
              exercise: e,
              catalog: c,
              muscleNames: names,
            ),
            AsyncError() => const SizedBox.shrink(),
            _ => const Center(child: CircularProgressIndicator()),
          },
          const SizedBox(height: AscendSpacing.lg),
          Text(
            l10n.exerciseSeedNote,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AscendSpacing.md),
          AscendButton(
            expanded: true,
            variant: AscendButtonVariant.secondary,
            icon: e.isArchived
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            label: e.isArchived ? l10n.exerciseUnhide : l10n.exerciseHide,
            onPressed: () async {
              if (e.isArchived) {
                await library.restore(e.id);
                if (context.mounted) {
                  _showSnack(context, l10n.exerciseRestoredDone);
                }
              } else {
                await library.archive(e.id);
                if (context.mounted) {
                  _showSnack(context, l10n.exerciseHiddenDone);
                  context.go(AppRoutes.exercises);
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Formulario de un ejercicio propio (nuevo si [initial] es `null`).
class _EditableExercise extends ConsumerStatefulWidget {
  const new({this.initial});

  final Exercise? initial;

  @override
  ConsumerState<_EditableExercise> createState() => _EditableExerciseState();
}

class _EditableExerciseState extends ConsumerState<_EditableExercise> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial?.name,
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.initial?.techniqueNotes,
  );
  late Equipment? _equipment = widget.initial?.equipment;
  late Mechanics? _mechanics = widget.initial?.mechanics;
  late bool _unilateral = widget.initial?.isUnilateral ?? false;
  late final Set<String> _primary = {...?widget.initial?.primaryMuscleIds};
  late final Set<String> _secondary = {...?widget.initial?.secondaryMuscleIds};
  Set<ExerciseDraftError> _errors = const {};
  bool _saving = false;

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  ExerciseDraft get _draft => ExerciseDraft(
    name: _name.text,
    equipment: _equipment,
    mechanics: _mechanics,
    isUnilateral: _unilateral,
    primaryMuscleIds: _primary,
    secondaryMuscleIds: _secondary,
    techniqueNotes: _notes.text,
  );

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final library = ref.read(exerciseLibraryProvider);
    setState(() => _saving = true);
    final result = _isNew
        ? await library.create(_draft)
        : await library.update(widget.initial!.id, _draft);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case ExerciseSaved():
        _showSnack(context, l10n.exerciseSaved);
        context.go(AppRoutes.exercises);
      case ExerciseInvalid(:final errors):
        setState(() => _errors = errors);
      case ExerciseNotEditable():
        _showSnack(context, l10n.exerciseSeedNote);
    }
  }

  Future<void> _toggleArchive() async {
    final l10n = AppLocalizations.of(context);
    final library = ref.read(exerciseLibraryProvider);
    final e = widget.initial!;
    if (e.isArchived) {
      await library.restore(e.id);
      if (mounted) _showSnack(context, l10n.exerciseRestoredDone);
    } else {
      await library.archive(e.id);
      if (mounted) {
        _showSnack(context, l10n.exerciseArchivedDone);
        context.go(AppRoutes.exercises);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final muscles = ref.watch(musclesProvider).value ?? const [];

    String? errorFor(Iterable<ExerciseDraftError> kinds) {
      final found = kinds.where(_errors.contains);
      return found.isEmpty ? null : found.map(l10n.exerciseError).join('\n');
    }

    Widget label(String text, {String? error}) => Padding(
      padding: const EdgeInsets.only(
        top: AscendSpacing.xl,
        bottom: AscendSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: theme.textTheme.titleSmall),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 16, color: colors.danger),
                  const SizedBox(width: AscendSpacing.xs),
                  Expanded(
                    child: Text(
                      error,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    Widget chips<T>(
      Map<T, String> options,
      bool Function(T) selected,
      void Function(T value, {required bool selected}) onChanged,
    ) => Wrap(
      spacing: AscendSpacing.sm,
      runSpacing: AscendSpacing.sm,
      children: [
        for (final MapEntry(key: value, value: name) in options.entries)
          AscendChip(
            label: name,
            selected: selected(value),
            onSelected: (s) => setState(() => onChanged(value, selected: s)),
          ),
      ],
    );

    final muscleOptions = {for (final m in muscles) m.id: m.name};

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.exerciseNew : l10n.exerciseEdit),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: widget.initial!.isArchived
                  ? l10n.exerciseRestore
                  : l10n.exerciseArchive,
              icon: Icon(
                widget.initial!.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
              onPressed: _toggleArchive,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AscendSpacing.lg),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            maxLength: ExerciseRules.maxNameLength,
            decoration: InputDecoration(
              labelText: l10n.exerciseNameLabel,
              errorText: errorFor(const [
                ExerciseDraftError.nameTooShort,
                ExerciseDraftError.nameTooLong,
                ExerciseDraftError.duplicateName,
              ]),
              errorMaxLines: 3,
            ),
          ),
          label(
            l10n.exercisePrimaryLabel,
            error: errorFor(const [
              ExerciseDraftError.missingPrimaryMuscle,
              ExerciseDraftError.muscleBothPrimaryAndSecondary,
            ]),
          ),
          chips<String>(muscleOptions, _primary.contains, (
            id, {
            required selected,
          }) {
            if (selected) {
              _primary.add(id);
              _secondary.remove(id);
            } else {
              _primary.remove(id);
            }
          }),
          label(l10n.exerciseSecondaryLabel),
          chips<String>(
            {
              for (final MapEntry(:key, :value) in muscleOptions.entries)
                if (!_primary.contains(key)) key: value,
            },
            _secondary.contains,
            (id, {required selected}) =>
                selected ? _secondary.add(id) : _secondary.remove(id),
          ),
          label(
            l10n.exerciseEquipmentLabel,
            error: errorFor(const [ExerciseDraftError.missingEquipment]),
          ),
          chips<Equipment>(
            {for (final e in Equipment.values) e: l10n.equipmentName(e)},
            (e) => _equipment == e,
            (e, {required selected}) => _equipment = selected ? e : null,
          ),
          label(
            l10n.exerciseMechanicsLabel,
            error: errorFor(const [ExerciseDraftError.missingMechanics]),
          ),
          chips<Mechanics>(
            {for (final m in Mechanics.values) m: l10n.mechanicsName(m)},
            (m) => _mechanics == m,
            (m, {required selected}) => _mechanics = selected ? m : null,
          ),
          const SizedBox(height: AscendSpacing.lg),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.exerciseUnilateralLabel),
            subtitle: Text(l10n.exerciseUnilateralHelp),
            value: _unilateral,
            onChanged: (v) => setState(() => _unilateral = v),
          ),
          const SizedBox(height: AscendSpacing.lg),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 8,
            maxLength: ExerciseRules.maxNotesLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.techniqueNotesLabel,
              hintText: l10n.techniqueNotesHint,
              alignLabelWithHint: true,
              errorText: errorFor(const [ExerciseDraftError.notesTooLong]),
            ),
          ),
          const SizedBox(height: AscendSpacing.xl),
          AscendButton(
            expanded: true,
            icon: Icons.check,
            label: l10n.exerciseSave,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
