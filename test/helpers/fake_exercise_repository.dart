import 'dart:async';

import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';

/// Repositorio en memoria para pruebas de UI (Drift real no funciona dentro
/// del reloj simulado de testWidgets; se prueba aparte, contra SQLCipher).
class FakeExerciseRepository implements ExerciseRepository {
  final _exercises = <String, Exercise>{};
  List<MuscleGroup> _muscles = const [];
  final _changes = StreamController<void>.broadcast(sync: true);
  int _nextId = 1;

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  void _notify() => _changes.add(null);

  @override
  Stream<List<Exercise>> watchExercises() =>
      _watch(() => _exercises.values.toList());

  @override
  Stream<List<MuscleGroup>> watchMuscles() => _watch(() => _muscles);

  @override
  Future<Exercise?> findById(String id) async => _exercises[id];

  @override
  Future<SeedResult> applySeed(ExerciseSeed seed) async {
    _muscles = seed.muscles;
    var added = 0;
    for (final e in seed.exercises) {
      if (_exercises.containsKey(e.id)) continue;
      _exercises[e.id] = e;
      added++;
    }
    _notify();
    return SeedResult(added: added, updated: 0);
  }

  Exercise _from(String id, ExerciseDraft d, {bool archived = false}) =>
      Exercise(
        id: id,
        name: d.cleanName,
        equipment: d.equipment,
        mechanics: d.mechanics,
        isUnilateral: d.isUnilateral,
        isCustom: true,
        isArchived: archived,
        primaryMuscleIds: d.primaryMuscleIds,
        secondaryMuscleIds: d.secondaryMuscleIds,
        techniqueNotes: d.cleanNotes,
      );

  @override
  Future<String> create(ExerciseDraft draft) async {
    final id = 'custom-${_nextId++}';
    _exercises[id] = _from(id, draft);
    _notify();
    return id;
  }

  @override
  Future<void> update(String id, ExerciseDraft draft) async {
    _exercises[id] = _from(id, draft, archived: _exercises[id]!.isArchived);
    _notify();
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    final e = _exercises[id]!;
    _exercises[id] = Exercise(
      id: e.id,
      name: e.name,
      equipment: e.equipment,
      mechanics: e.mechanics,
      isUnilateral: e.isUnilateral,
      isCustom: e.isCustom,
      isArchived: archived,
      primaryMuscleIds: e.primaryMuscleIds,
      secondaryMuscleIds: e.secondaryMuscleIds,
      techniqueNotes: e.techniqueNotes,
    );
    _notify();
  }
}
