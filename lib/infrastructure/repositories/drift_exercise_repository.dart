import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:drift/drift.dart';

/// [ExerciseRepository] sobre Drift.
class DriftExerciseRepository implements ExerciseRepository {
  new({required this._db, required this._clock, required this._ids});

  final AppDatabase _db;
  final Clock _clock;
  final UuidV7Generator _ids;

  static const _primary = 'primary';
  static const _secondary = 'secondary';

  @override
  Stream<List<Exercise>> watchExercises() {
    final query = _db.select(_db.exercises).join([
      leftOuterJoin(
        _db.exerciseMuscles,
        _db.exerciseMuscles.exerciseId.equalsExp(_db.exercises.id) &
            _db.exerciseMuscles.deletedAt.isNull(),
      ),
    ])..where(_db.exercises.deletedAt.isNull());
    return query.watch().map(_group);
  }

  @override
  Future<Exercise?> findById(String id) async {
    final all = await watchExercises().first;
    for (final e in all) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<Exercise> _group(List<TypedResult> rows) {
    final byId = <String, ExerciseRow>{};
    final primary = <String, Set<String>>{};
    final secondary = <String, Set<String>>{};
    for (final row in rows) {
      final e = row.readTable(_db.exercises);
      byId[e.id] = e;
      final link = row.readTableOrNull(_db.exerciseMuscles);
      if (link == null) continue;
      (link.role == _primary ? primary : secondary)
          .putIfAbsent(e.id, () => {})
          .add(link.muscleId);
    }
    return [
      for (final e in byId.values)
        Exercise(
          id: e.id,
          name: e.name,
          equipment: Equipment.fromCode(e.equipment),
          mechanics: Mechanics.fromCode(e.mechanics),
          isUnilateral: e.isUnilateral,
          isCustom: e.isCustom,
          isArchived: e.archivedAt != null,
          primaryMuscleIds: primary[e.id] ?? const {},
          secondaryMuscleIds: secondary[e.id] ?? const {},
          techniqueNotes: e.techniqueNotes,
        ),
    ];
  }

  @override
  Stream<List<MuscleGroup>> watchMuscles() {
    final query = _db.select(_db.muscleGroups)
      ..where((m) => m.deletedAt.isNull())
      ..orderBy([(m) => OrderingTerm.asc(m.sortOrder)]);
    return query.watch().map(
      (rows) => [
        for (final m in rows)
          MuscleGroup(
            id: m.id,
            name: m.name,
            sortOrder: m.sortOrder,
            region: MuscleRegion.fromCode(m.region),
          ),
      ],
    );
  }

  @override
  Future<SeedResult> applySeed(ExerciseSeed seed) {
    final now = _clock.now();
    return _db.transaction(() async {
      // Estado actual, para insertar solo lo nuevo y actualizar solo lo
      // que cambió (así updated_at no se mueve en cada arranque).
      final current = {for (final e in await watchExercises().first) e.id: e};
      final currentMuscles = {
        for (final m in await _db.select(_db.muscleGroups).get()) m.id: m,
      };
      var added = 0;
      var updated = 0;

      for (final m in seed.muscles) {
        final old = currentMuscles[m.id];
        final companion = MuscleGroupsCompanion.insert(
          id: m.id,
          name: m.name,
          region: Value(m.region?.name),
          sortOrder: Value(m.sortOrder),
          updatedAt: now,
        );
        if (old == null) {
          await _db.into(_db.muscleGroups).insert(companion);
        } else if (old.name != m.name ||
            old.region != m.region?.name ||
            old.sortOrder != m.sortOrder) {
          await (_db.update(
            _db.muscleGroups,
          )..where((t) => t.id.equals(m.id))).write(companion);
        }
      }

      for (final e in seed.exercises) {
        final old = current[e.id];
        final draft = _draftOf(e);
        if (old == null) {
          await _db
              .into(_db.exercises)
              .insert(_companion(e.id, draft, now, isCustom: false));
          await _db.batch(
            (b) => b.insertAll(_db.exerciseMuscles, _links(e.id, draft, now)),
          );
          added++;
        } else if (!old.isCustom && !_sameData(old, e)) {
          // Corrección del seed: se actualiza, pero se conserva si el
          // usuario lo tenía oculto (archived_at no se toca).
          await _replace(e.id, draft, now);
          updated++;
        }
      }
      return SeedResult(added: added, updated: updated);
    });
  }

  static bool _sameData(Exercise a, Exercise b) =>
      a.name == b.name &&
      a.equipment == b.equipment &&
      a.mechanics == b.mechanics &&
      a.isUnilateral == b.isUnilateral &&
      _sameSet(a.primaryMuscleIds, b.primaryMuscleIds) &&
      _sameSet(a.secondaryMuscleIds, b.secondaryMuscleIds);

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// Reemplaza datos y músculos de un ejercicio (sin tocar archived_at).
  Future<void> _replace(String id, ExerciseDraft draft, DateTime now) async {
    await (_db.update(_db.exercises)..where((e) => e.id.equals(id))).write(
      ExercisesCompanion(
        name: Value(draft.cleanName),
        equipment: Value(draft.equipment?.code),
        mechanics: Value(draft.mechanics?.code),
        isUnilateral: Value(draft.isUnilateral),
        techniqueNotes: Value(draft.cleanNotes),
        updatedAt: Value(now),
      ),
    );
    await (_db.delete(
      _db.exerciseMuscles,
    )..where((l) => l.exerciseId.equals(id))).go();
    await _db.batch(
      (b) => b.insertAll(_db.exerciseMuscles, _links(id, draft, now)),
    );
  }

  @override
  Future<String> create(ExerciseDraft draft) async {
    final id = _ids.next();
    final now = _clock.now();
    await _db.transaction(() async {
      await _db
          .into(_db.exercises)
          .insert(_companion(id, draft, now, isCustom: true));
      await _db.batch(
        (b) => b.insertAll(_db.exerciseMuscles, _links(id, draft, now)),
      );
    });
    return id;
  }

  @override
  Future<void> update(String id, ExerciseDraft draft) =>
      _db.transaction(() => _replace(id, draft, _clock.now()));

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    final now = _clock.now();
    await (_db.update(_db.exercises)..where((e) => e.id.equals(id))).write(
      ExercisesCompanion(
        archivedAt: Value(archived ? now : null),
        updatedAt: Value(now),
      ),
    );
  }

  static ExerciseDraft _draftOf(Exercise e) => ExerciseDraft(
    name: e.name,
    equipment: e.equipment,
    mechanics: e.mechanics,
    isUnilateral: e.isUnilateral,
    primaryMuscleIds: e.primaryMuscleIds,
    secondaryMuscleIds: e.secondaryMuscleIds,
    techniqueNotes: e.techniqueNotes,
  );

  static ExercisesCompanion _companion(
    String id,
    ExerciseDraft d,
    DateTime now, {
    required bool isCustom,
  }) => ExercisesCompanion.insert(
    id: id,
    name: d.cleanName,
    equipment: Value(d.equipment?.code),
    mechanics: Value(d.mechanics?.code),
    isUnilateral: Value(d.isUnilateral),
    isCustom: Value(isCustom),
    techniqueNotes: Value(d.cleanNotes),
    updatedAt: now,
  );

  static List<ExerciseMusclesCompanion> _links(
    String id,
    ExerciseDraft d,
    DateTime now,
  ) => [
    for (final m in d.primaryMuscleIds)
      ExerciseMusclesCompanion.insert(
        exerciseId: id,
        muscleId: m,
        role: _primary,
        updatedAt: now,
      ),
    for (final m in d.secondaryMuscleIds)
      ExerciseMusclesCompanion.insert(
        exerciseId: id,
        muscleId: m,
        role: _secondary,
        updatedAt: now,
      ),
  ];
}
