import 'dart:convert';

import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';
import 'package:flutter/services.dart';

/// Lee `assets/seeds/exercises.json` empaquetado en la app.
class AssetExerciseSeedSource implements ExerciseSeedSource {
  const new({this._bundle, this.path = assetPath});

  static const assetPath = 'assets/seeds/exercises.json';

  final AssetBundle? _bundle;
  final String path;

  @override
  Future<ExerciseSeed> load() async {
    final text = await (_bundle ?? rootBundle).loadString(path);
    return ExerciseSeed.fromJson(jsonDecode(text) as Map<String, Object?>);
  }
}
