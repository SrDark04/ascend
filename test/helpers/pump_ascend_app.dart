import 'package:ascend/app/app.dart';
import 'package:ascend/app/app_config.dart';
import 'package:ascend/app/providers.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/features/exercises/exercise_providers.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'exercise_seed.dart';
import 'fake_exercise_repository.dart';
import 'fake_workout_repository.dart';
import 'fakes.dart';

/// Dependencias falsas de la app completa, accesibles desde la prueba.
class AppFakes {
  final settings = FakeSettingsRepository();
  final log = FakeLog();
  final sharer = FakeFileSharer();
  final clock = FixedClock(DateTime(2026, 11, 10, 18));
  final database = FakeDatabaseDiagnostics();
  final seedSource = FileExerciseSeedSource();
  final guideSource = FileExerciseGuideSource();

  final exercises = FakeExerciseRepository();

  /// Sesiones en memoria; los nombres salen del seed real.
  final workout = FakeWorkoutRepository({
    for (final e in loadRealSeed().exercises) e.id: e.name,
  });
}

extension PumpAscendApp on WidgetTester {
  /// Monta la app completa (router, tema, l10n) con dependencias falsas.
  Future<AppFakes> pumpAscendApp({
    AppConfig config = AppConfig.dev,
    AppFakes? fakes,
    double textScale = 1,
    bool disableAnimations = true,
  }) async {
    final f = fakes ?? AppFakes();
    // Las ilustraciones animan en bucle: sin esto, pumpAndSettle no acaba.
    if (disableAnimations) {
      platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    // La escala de texto va por la plataforma: `MaterialApp` crea su propio
    // MediaQuery, así que un MediaQuery envolvente se ignoraría.
    platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
    await pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          clockProvider.overrideWithValue(f.clock),
          appLogProvider.overrideWithValue(f.log),
          logStoreProvider.overrideWithValue(f.log),
          fileSharerProvider.overrideWithValue(f.sharer),
          databaseDiagnosticsProvider.overrideWithValue(f.database),
          exerciseRepositoryProvider.overrideWithValue(f.exercises),
          workoutRepositoryProvider.overrideWithValue(f.workout),
          // Sin temporizador periódico: impediría que pumpAndSettle acabe.
          sessionTickProvider.overrideWith(
            (ref) => Stream.value(f.clock.now()),
          ),
          exerciseSeedSourceProvider.overrideWithValue(f.seedSource),
          exerciseGuideSourceProvider.overrideWithValue(f.guideSource),
          settingsRepositoryProvider.overrideWithValue(f.settings),
        ],
        child: const AscendApp(),
      ),
    );
    await pumpAndSettle();
    return f;
  }
}
