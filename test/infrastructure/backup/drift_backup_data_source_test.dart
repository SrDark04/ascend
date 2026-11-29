import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/domain/backup/backup_file.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/infrastructure/backup/backup_value_serializer.dart';
import 'package:ascend/infrastructure/backup/drift_backup_data_source.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:ascend/infrastructure/repositories/drift_workout_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _serializer = BackupValueSerializer();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FixedClock clock;
  late DriftWorkoutRepository repo;
  late DriftBackupDataSource source;

  setUp(() async {
    clock = FixedClock(DateTime(2026, 11, 28, 18));
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftWorkoutRepository(
      db: db,
      clock: clock,
      ids: UuidV7Generator(clock: clock),
    );
    source = DriftBackupDataSource(db);

    final t = DateTime.utc(2026, 11);
    await db
        .into(db.muscleGroups)
        .insert(
          MuscleGroupsCompanion.insert(id: 'm1', name: 'Pecho', updatedAt: t),
        );
    for (final (id, name) in [
      ('e1', 'Press de banca'),
      ('e2', 'Remo con barra'),
    ]) {
      await db
          .into(db.exercises)
          .insert(ExercisesCompanion.insert(id: id, name: name, updatedAt: t));
    }
    await db
        .into(db.exerciseMuscles)
        .insert(
          ExerciseMusclesCompanion.insert(
            exerciseId: 'e1',
            muscleId: 'm1',
            role: 'primary',
            updatedAt: t,
          ),
        );
    await repo.setExerciseRest('e1', 150);

    Future<String> trained(String exerciseId, double kg) async {
      final sid = await repo.startSession(
        startedAt: clock.now(),
        localDate: clock.today(),
        exerciseIds: [exerciseId],
      );
      await repo.logSet(
        LogSetCommand(
          id: 'set-$sid',
          sessionId: sid,
          exerciseId: exerciseId,
          input: SetInput(type: SetType.working, weightKg: kg, reps: 8, rir: 2),
          completedAt: clock.now(),
        ),
      );
      clock.advance(const Duration(minutes: 40));
      await repo.finishSession(
        sessionId: sid,
        endedAt: clock.now(),
        sessionRpe: 7.5,
        notes: 'Ñandú — «bien» 💪',
      );
      clock.advance(const Duration(days: 1));
      return sid;
    }

    await trained('e1', 62.5);
    final dropped = await trained('e2', 50);
    await repo.discardSession(dropped);
  });
  tearDown(() => db.close());

  test('incluye TODAS las tablas de la BD, vacías o no', () async {
    final tables = await source.dumpTables();
    expect(
      tables.keys.toSet(),
      db.allTables.map((t) => t.actualTableName).toSet(),
      reason: 'si se añade una tabla debe entrar sola en el respaldo',
    );
    expect(
      tables.keys,
      containsAll([
        'user_profile',
        'muscle_group',
        'exercise',
        'exercise_muscle',
        'workout_session',
        'session_exercise',
        'workout_set',
      ]),
    );
  });

  test('cuenta las filas reales de cada tabla', () async {
    final t = await source.dumpTables();
    expect(t['muscle_group'], hasLength(1));
    expect(t['exercise'], hasLength(2));
    expect(t['exercise_muscle'], hasLength(1));
    expect(t['user_profile'], hasLength(1));
    expect(t['workout_session'], hasLength(2));
    expect(t['session_exercise'], hasLength(2));
    expect(t['workout_set'], hasLength(2));
  });

  test(
    'incluye las filas borradas lógicamente (para fusionar después)',
    () async {
      final t = await source.dumpTables();
      final deleted = t['workout_session']!.where(
        (r) => r['deletedAt'] != null,
      );
      expect(deleted, hasLength(1));
      expect(
        t['workout_set']!.where((r) => r['deletedAt'] != null),
        hasLength(1),
      );
    },
  );

  test('versión del esquema = la de la BD', () async {
    expect(await source.schemaVersion(), db.schemaVersion);
    expect(await source.schemaVersion(), 5);
  });

  test('las fechas van como texto ISO 8601', () async {
    final session = (await source.dumpTables())['workout_session']!.first;
    expect(session['startedAt'], isA<String>());
    expect(DateTime.tryParse(session['startedAt']! as String), isNotNull);
    expect(session['localDate'], '2026-11-28');
  });

  test(
    'ida y vuelta por el archivo: cada fila se reconstruye idéntica',
    () async {
      final file = BackupFile(
        createdAt: clock.now().toUtc(),
        appVersion: 'test',
        schemaVersion: 5,
        tables: await source.dumpTables(),
      );
      final back = BackupFile.decode(file.encode());

      List<T> rebuilt<T>(String table, T Function(Map<String, dynamic>) from) =>
          [for (final r in back.tables[table]!) from(r)];

      expect(
        rebuilt(
          'user_profile',
          (j) => UserProfileRow.fromJson(j, serializer: _serializer),
        ),
        await db.select(db.userProfiles).get(),
      );
      expect(
        rebuilt(
          'muscle_group',
          (j) => MuscleGroupRow.fromJson(j, serializer: _serializer),
        ),
        await db.select(db.muscleGroups).get(),
      );
      final exercises = await db.select(db.exercises).get();
      expect(
        rebuilt(
          'exercise',
          (j) => ExerciseRow.fromJson(j, serializer: _serializer),
        ),
        exercises,
      );
      expect(
        exercises.firstWhere((e) => e.id == 'e1').defaultRestS,
        150,
        reason: 'el descanso por ejercicio viaja en el respaldo',
      );
      expect(
        rebuilt(
          'exercise_muscle',
          (j) => ExerciseMuscleRow.fromJson(j, serializer: _serializer),
        ),
        await db.select(db.exerciseMuscles).get(),
      );
      final sessions = await db.select(db.workoutSessions).get();
      expect(
        rebuilt(
          'workout_session',
          (j) => WorkoutSessionRow.fromJson(j, serializer: _serializer),
        ),
        sessions,
      );
      expect(sessions.first.notes, 'Ñandú — «bien» 💪');
      expect(
        rebuilt(
          'session_exercise',
          (j) => SessionExerciseRow.fromJson(j, serializer: _serializer),
        ),
        await db.select(db.sessionExercises).get(),
      );
      final sets = await db.select(db.workoutSets).get();
      expect(
        rebuilt(
          'workout_set',
          (j) => WorkoutSetRow.fromJson(j, serializer: _serializer),
        ),
        sets,
      );
      expect(sets.first.weightKg, 62.5);
    },
  );

  test('con la BD vacía devuelve todas las tablas sin filas', () async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    final t = await DriftBackupDataSource(empty).dumpTables();
    expect(t.keys.toSet(), db.allTables.map((x) => x.actualTableName).toSet());
    expect(t.values.every((rows) => rows.isEmpty), isTrue);
  });
}
