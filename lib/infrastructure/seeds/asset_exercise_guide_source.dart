import 'dart:convert';

import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:flutter/services.dart';

/// Lee `assets/guides/exercise_guides_es.json` empaquetado en la app.
class AssetExerciseGuideSource implements ExerciseGuideSource {
  const new({this._bundle});

  static const assetPath = 'assets/guides/exercise_guides_es.json';

  final AssetBundle? _bundle;

  @override
  Future<ExerciseGuideCatalog> load() async {
    final text = await (_bundle ?? rootBundle).loadString(assetPath);
    return ExerciseGuideCatalog.fromJson(
      jsonDecode(text) as Map<String, Object?>,
    );
  }
}
