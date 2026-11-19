import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/application/usecases/workout_session.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/infrastructure/repositories/drift_workout_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => DriftWorkoutRepository(
    db: ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final startSessionProvider = Provider<StartSession>(
  (ref) => StartSession(
    repository: ref.watch(workoutRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

final repeatSessionProvider = Provider<RepeatSession>(
  (ref) => RepeatSession(
    repository: ref.watch(workoutRepositoryProvider),
    start: ref.watch(startSessionProvider),
  ),
);

final logSetProvider = Provider<LogSet>(
  (ref) => LogSet(
    repository: ref.watch(workoutRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

final finishSessionProvider = Provider<FinishSession>(
  (ref) => FinishSession(
    repository: ref.watch(workoutRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// La sesión en curso, con sus ejercicios y series. Al abrir la app tras un
/// cierre forzado, devuelve la que quedó a medias (RNF-05).
final activeSessionProvider = StreamProvider<ActiveSession?>(
  (ref) => ref.watch(workoutRepositoryProvider).watchActiveSession(),
);

/// Últimas sesiones terminadas (para «repetir una anterior»).
final recentSessionsProvider = StreamProvider<List<SessionSummary>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchRecentSessions(),
);

/// «Ahora» cada segundo, para el cronómetro de la sesión. Es un provider
/// aparte para poder sustituirlo en pruebas (un temporizador periódico
/// impide que `pumpAndSettle` termine).
final sessionTickProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  return Stream.periodic(const Duration(seconds: 1), (_) => clock.now());
});
