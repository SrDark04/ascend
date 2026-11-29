import 'package:ascend/application/usecases/seed_dev_history.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/exercise_seed.dart';
import '../helpers/fake_exercise_repository.dart';
import '../helpers/fake_workout_repository.dart';
import '../helpers/session_ui.dart';

void main() {
  late FakeExerciseRepository exercises;
  late FakeWorkoutRepository workouts;
  late FixedClock clock;
  late SeedDevHistory seed;

  setUp(() async {
    clock = FixedClock(DateTime(2026, 11, 28, 12));
    exercises = FakeExerciseRepository();
    await exercises.applySeed(loadRealSeed());
    workouts = FakeWorkoutRepository({
      for (final e in loadRealSeed().exercises) e.id: e.name,
    });
    seed = SeedDevHistory(
      workouts: workouts,
      exercises: exercises,
      clock: clock,
      ids: UuidV7Generator(clock: clock),
    );
  });

  test('crea 12 sesiones terminadas repartidas en 6 semanas', () async {
    expect(await seed.execute(), 12);
    final sessions = await workouts.watchRecentSessions(limit: null).first;
    expect(sessions, hasLength(12));
    final today = clock.today();
    expect(today.difference(sessions.last.localDate).inDays, 40);
    expect(today.difference(sessions.first.localDate).inDays, 2);
    expect(sessions.every((s) => s.duration! > Duration.zero), isTrue);
    expect(sessions.every((s) => s.sessionRpe != null), isTrue);
    expect(sessions.every((s) => s.volumeKg > 0), isTrue);
  });

  test('alterna dos días de entrenamiento con ejercicios distintos', () async {
    await seed.execute();
    final sessions = await workouts.watchRecentSessions(limit: null).first;
    final oldestFirst = sessions.reversed.toList();
    expect(oldestFirst[0].exerciseNames, contains('Press de banca con barra'));
    expect(oldestFirst[1].exerciseNames, contains('Sentadilla con barra'));
    expect(oldestFirst[2].exerciseNames, contains('Press de banca con barra'));
  });

  test('la carga progresa con el tiempo (e1RM del press sube)', () async {
    await seed.execute();
    final logs = await workouts
        .watchExerciseHistory(idOf('Press de banca con barra'))
        .first;
    expect(logs, hasLength(6));
    final newestFirst = [for (final l in logs) l.bestE1rm!];
    expect(newestFirst.first, greaterThan(newestFirst.last));
  });

  test('cada sesión lleva la marca para poder borrarla', () async {
    await seed.execute();
    final first = (await workouts.watchRecentSessions(limit: null).first).first;
    final detail = (await workouts.watchSession(first.id).first)!;
    expect(detail.notes, devSeedNotes);
  });

  test('clear borra solo las de ejemplo', () async {
    final sid = await workouts.startSession(
      startedAt: DateTime(2026, 11, 27, 18),
      localDate: clock.today().addDays(-1),
      exerciseIds: [idOf('Remo con barra')],
    );
    await workouts.finishSession(
      sessionId: sid,
      endedAt: DateTime(2026, 11, 27, 19),
      notes: 'mía',
    );
    await seed.execute();
    expect(await seed.clear(), 12);
    final left = await workouts.watchRecentSessions(limit: null).first;
    expect(left.map((s) => s.id), [sid]);
    expect(await seed.clear(), 0);
  });

  test('sin ejercicios en la biblioteca no crea nada', () async {
    final empty = SeedDevHistory(
      workouts: workouts,
      exercises: FakeExerciseRepository(),
      clock: clock,
      ids: UuidV7Generator(clock: clock),
    );
    expect(await empty.execute(), 0);
    expect(await workouts.watchRecentSessions(limit: null).first, isEmpty);
  });
}
