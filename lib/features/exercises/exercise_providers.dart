import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/application/usecases/exercise_library.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/infrastructure/repositories/drift_exercise_repository.dart';
import 'package:ascend/infrastructure/seeds/asset_exercise_guide_source.dart';
import 'package:ascend/infrastructure/seeds/asset_exercise_seed_source.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => DriftExerciseRepository(
    db: ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final exerciseSeedSourceProvider = Provider<ExerciseSeedSource>(
  (ref) => const AssetExerciseSeedSource(),
);

final exerciseLibraryProvider = Provider<ExerciseLibrary>(
  (ref) => ExerciseLibrary(
    repository: ref.watch(exerciseRepositoryProvider),
    log: ref.watch(appLogProvider),
  ),
);

/// Carga el seed (idempotente). Se lanza en el arranque; la biblioteca lo
/// espera para no mostrar una lista vacía la primera vez.
final exerciseSeedProvider = FutureProvider<void>(
  (ref) => ref
      .watch(exerciseLibraryProvider)
      .seed(ref.watch(exerciseSeedSourceProvider)),
);

final exercisesProvider = StreamProvider<List<Exercise>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchExercises(),
);

final musclesProvider = StreamProvider<List<MuscleGroup>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchMuscles(),
);

final exerciseFilterProvider =
    NotifierProvider<ExerciseFilterController, ExerciseFilter>(
      ExerciseFilterController.new,
    );

class ExerciseFilterController extends Notifier<ExerciseFilter> {
  @override
  ExerciseFilter build() => const ExerciseFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setMuscles(Set<String> ids) => state = state.copyWith(muscleIds: ids);

  void setEquipment(Set<Equipment> eq) => state = state.copyWith(equipment: eq);

  void toggleArchived() =>
      state = state.copyWith(includeArchived: !state.includeArchived);

  void clear() => state = const ExerciseFilter();
}

/// Lista visible: ejercicios filtrados y ordenados.
final filteredExercisesProvider = Provider<AsyncValue<List<Exercise>>>((ref) {
  final filter = ref.watch(exerciseFilterProvider);
  return ref
      .watch(exercisesProvider)
      .whenData((all) => filterExercises(all, filter));
});

final exerciseGuideSourceProvider = Provider<ExerciseGuideSource>(
  (ref) => const AssetExerciseGuideSource(),
);

/// Guías e ilustraciones de técnica (asset empaquetado, sin red).
final exerciseGuidesProvider = FutureProvider<ExerciseGuideCatalog>(
  (ref) => ref.watch(exerciseGuideSourceProvider).load(),
);
