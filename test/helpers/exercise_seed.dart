import 'dart:convert';
import 'dart:io';

import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';

/// Lee el seed real del repositorio (síncrono: funciona en testWidgets).
ExerciseSeed loadRealSeed() => ExerciseSeed.fromJson(
  jsonDecode(File('assets/seeds/exercises.json').readAsStringSync())
      as Map<String, Object?>,
);

class FileExerciseSeedSource implements ExerciseSeedSource {
  int loads = 0;

  @override
  Future<ExerciseSeed> load() async {
    loads++;
    return loadRealSeed();
  }
}

/// Lee las guías reales del repositorio (síncrono).
ExerciseGuideCatalog loadRealGuides() => ExerciseGuideCatalog.fromJson(
  jsonDecode(File('assets/guides/exercise_guides_es.json').readAsStringSync())
      as Map<String, Object?>,
);

class FileExerciseGuideSource implements ExerciseGuideSource {
  @override
  Future<ExerciseGuideCatalog> load() async => loadRealGuides();
}
