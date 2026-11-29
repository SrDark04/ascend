import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/application/usecases/seed_dev_history.dart';
import 'package:ascend/application/usecases/workout_session.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/exercises/exercise_providers.dart';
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

/// Lo que se hizo la última vez con cada ejercicio de la sesión en curso
/// (valores «fantasma» y mejor serie). Se pide una vez por sesión; vale
/// `{}` si no hay sesión o ningún ejercicio tiene historial.
final previousPerformanceProvider =
    FutureProvider<Map<String, PreviousPerformance>>((ref) {
      // La clave incluye el id de la sesión: así se vuelve a pedir en cada
      // sesión nueva aunque los ejercicios sean los mismos.
      final key = ref.watch(
        activeSessionProvider.select((s) {
          final session = s.value;
          if (session == null) return '';
          final ids = session.entries.map((e) => e.exerciseId).join(',');
          return '${session.id}|$ids';
        }),
      );
      if (key.isEmpty) return const {};
      final ids = key.split('|').last;
      if (ids.isEmpty) return const {};
      return ref
          .watch(workoutRepositoryProvider)
          .previousPerformance(ids.split(','));
    });

/// El historial completo de sesiones terminadas (RF-05), de la más reciente
/// a la más antigua.
final historySessionsProvider = StreamProvider<List<SessionSummary>>(
  (ref) =>
      ref.watch(workoutRepositoryProvider).watchRecentSessions(limit: null),
);

/// Una sesión terminada; `null` cuando se elimina.
// ignore: specify_nonobvious_property_types
final sessionDetailProvider = StreamProvider.autoDispose
    .family<SessionDetail?, String>(
      (ref, id) => ref.watch(workoutRepositoryProvider).watchSession(id),
    );

/// Ejercicios con historial, el último entrenado primero.
final exercisesWithHistoryProvider = StreamProvider<List<ExerciseHistoryItem>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchExercisesWithHistory(),
);

/// Lo hecho con un ejercicio en cada sesión terminada.
// ignore: specify_nonobvious_property_types
final exerciseHistoryProvider = StreamProvider.autoDispose
    .family<List<ExerciseSessionLog>, String>(
      (ref, id) =>
          ref.watch(workoutRepositoryProvider).watchExerciseHistory(id),
    );

/// Datos de ejemplo para probar el historial (solo se usa en dev).
final seedDevHistoryProvider = Provider<SeedDevHistory>(
  (ref) => SeedDevHistory(
    workouts: ref.watch(workoutRepositoryProvider),
    exercises: ref.watch(exerciseRepositoryProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);
