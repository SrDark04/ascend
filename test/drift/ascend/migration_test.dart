// Pruebas de migración (§5.5.5). Al subir schemaVersion:
//   dart run drift_dev make-migrations
// genera el dump nuevo, los pasos y los helpers; añade aquí una prueba
// «vN → vN+1 conserva los datos».
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('el esquema actual coincide con el último dump (v5)', () async {
    final schema = await verifier.schemaAt(5);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 5);
    await db.close();
  });

  for (final from in [1, 2, 3, 4]) {
    test('migración v$from → v5 produce exactamente el esquema v5', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(DatabaseConnection(connection));
      await verifier.migrateAndValidate(db, 5);
      await db.close();
    });
  }

  test('v4 → v5 conserva todo y el descanso queda sin configurar', () async {
    final schema = await verifier.schemaAt(4);
    final old = v4.DatabaseAtV4(schema.newConnection());
    const t = '2026-11-20T18:00:00.000Z';
    const insertUser =
        'INSERT INTO user_profile (id, created_at, updated_at) '
        "VALUES ('u1', '$t', '$t')";
    const insertExercise =
        'INSERT INTO exercise (id, name, mechanics, updated_at) '
        "VALUES ('e1', 'Remo', 'compound', '$t')";
    const insertSession =
        'INSERT INTO workout_session '
        '(id, user_id, started_at, local_date, session_rpe, updated_at) '
        "VALUES ('s1', 'u1', '$t', '2026-11-20', 7, '$t')";
    const insertEntry =
        'INSERT INTO session_exercise '
        '(id, session_id, exercise_id, position, updated_at) '
        "VALUES ('x1', 's1', 'e1', 0, '$t')";
    const insertSet =
        'INSERT INTO workout_set '
        '(id, session_id, exercise_id, set_index, weight_kg, reps, rir, '
        'updated_at) '
        "VALUES ('w1', 's1', 'e1', 0, 62.5, 8, 2, '$t')";
    for (final sql in [
      insertUser,
      insertExercise,
      insertSession,
      insertEntry,
      insertSet,
    ]) {
      await old.customStatement(sql);
    }
    await old.close();

    final db = AppDatabase(schema.newConnection());
    final exercise = await db.select(db.exercises).getSingle();
    expect(exercise.name, 'Remo');
    expect(exercise.defaultRestS, isNull, reason: 'usa el predeterminado');
    final set = await db.select(db.workoutSets).getSingle();
    expect((set.weightKg, set.reps, set.rir), (62.5, 8, 2.0));
    expect((await db.select(db.workoutSessions).getSingle()).sessionRpe, 7);
    expect(await db.select(db.sessionExercises).get(), hasLength(1));

    // La columna nueva acepta 15–600 s y rechaza lo demás.
    await (db.update(db.exercises)..where((e) => e.id.equals('e1'))).write(
      const ExercisesCompanion(defaultRestS: Value(120)),
    );
    expect((await db.select(db.exercises).getSingle()).defaultRestS, 120);
    await expectLater(
      (db.update(db.exercises)..where((e) => e.id.equals('e1'))).write(
        const ExercisesCompanion(defaultRestS: Value(5)),
      ),
      throwsA(isA<SqliteException>()),
    );
    await db.close();
  });

  test('v3 → v5 conserva sesiones y series y permite el orden', () async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    const t = '2026-11-17T18:00:00.000Z';
    const insertUser =
        'INSERT INTO user_profile (id, created_at, updated_at) '
        "VALUES ('u1', '$t', '$t')";
    const insertExercise =
        'INSERT INTO exercise (id, name, mechanics, updated_at) '
        "VALUES ('e1', 'Remo', 'compound', '$t')";
    const insertSession =
        'INSERT INTO workout_session '
        '(id, user_id, started_at, local_date, updated_at) '
        "VALUES ('s1', 'u1', '$t', '2026-11-17', '$t')";
    const insertSet =
        'INSERT INTO workout_set '
        '(id, session_id, exercise_id, set_index, weight_kg, reps, updated_at) '
        "VALUES ('w1', 's1', 'e1', 0, 60, 8, '$t')";
    for (final sql in [insertUser, insertExercise, insertSession, insertSet]) {
      await old.customStatement(sql);
    }
    await old.close();

    final db = AppDatabase(schema.newConnection());
    final set = await db.select(db.workoutSets).getSingle();
    expect((set.weightKg, set.reps), (60.0, 8));
    expect(await db.select(db.workoutSessions).get(), hasLength(1));
    expect(await db.select(db.sessionExercises).get(), isEmpty);
    await db
        .into(db.sessionExercises)
        .insert(
          SessionExercisesCompanion.insert(
            id: 'x1',
            sessionId: 's1',
            exerciseId: 'e1',
            position: 0,
            updatedAt: DateTime.utc(2026, 11, 17),
          ),
        );
    expect(await db.select(db.sessionExercises).get(), hasLength(1));
    await db.close();

    final check = v5.DatabaseAtV5(schema.newConnection());
    expect(await check.select(check.workoutSet).get(), hasLength(1));
    await check.close();
  });

  test('v2 → v5 conserva ejercicios ocultos y añade notas vacías', () async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    const t = '2026-11-17T18:00:00.000Z';
    await old.customStatement(
      'INSERT INTO exercise (id, name, mechanics, is_custom, archived_at, '
      'updated_at) '
      "VALUES ('e1', 'Mi remo', 'compound', 1, '$t', '$t')",
    );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    final e = await db.select(db.exercises).getSingle();
    expect(e.name, 'Mi remo');
    expect(e.archivedAt, isNotNull, reason: 'sigue archivado');
    expect(e.techniqueNotes, isNull, reason: 'columna nueva vacía');
    await db.close();

    final check = v5.DatabaseAtV5(schema.newConnection());
    expect(await check.select(check.exercise).get(), hasLength(1));
    await check.close();
  });

  test('v1 → v5 conserva sesiones, series y ejercicios', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    const t = '2026-11-10T18:00:00.000Z';
    const insertUser =
        'INSERT INTO user_profile (id, created_at, updated_at) '
        "VALUES ('u1', '$t', '$t')";
    const insertMuscle =
        'INSERT INTO muscle_group (id, name, updated_at) '
        "VALUES ('m1', 'Pecho', '$t')";
    const insertExercise =
        'INSERT INTO exercise (id, name, mechanics, is_custom, updated_at) '
        "VALUES ('e1', 'Mi press', 'compound', 1, '$t')";
    const insertLink =
        'INSERT INTO exercise_muscle '
        '(exercise_id, muscle_id, role, updated_at) '
        "VALUES ('e1', 'm1', 'primary', '$t')";
    const insertSession =
        'INSERT INTO workout_session (id, user_id, started_at, local_date, '
        'session_rpe, updated_at) '
        "VALUES ('s1', 'u1', '$t', '2026-11-10', 7, '$t')";
    const insertSet =
        'INSERT INTO workout_set (id, session_id, exercise_id, set_index, '
        'weight_kg, reps, rir, updated_at) '
        "VALUES ('w1', 's1', 'e1', 0, 62.5, 8, 2, '$t')";
    for (final sql in [
      insertUser,
      insertMuscle,
      insertExercise,
      insertLink,
      insertSession,
      insertSet,
    ]) {
      await old.customStatement(sql);
    }
    await old.close();

    final db = AppDatabase(schema.newConnection());
    final exercise = await db.select(db.exercises).getSingle();
    expect(exercise.name, 'Mi press');
    expect(exercise.isCustom, isTrue);
    expect(exercise.archivedAt, isNull, reason: 'columna nueva vacía');
    expect(exercise.techniqueNotes, isNull, reason: 'columna nueva vacía');
    final muscle = await db.select(db.muscleGroups).getSingle();
    expect(muscle.sortOrder, 0, reason: 'valor por defecto');
    final set = await db.select(db.workoutSets).getSingle();
    expect((set.weightKg, set.reps, set.rir), (62.5, 8, 2.0));
    final session = await db.select(db.workoutSessions).getSingle();
    expect(session.sessionRpe, 7);
    expect(await db.select(db.exerciseMuscles).get(), hasLength(1));
    await db.close();

    // Y el resultado se lee con el esquema v4 generado.
    final check = v5.DatabaseAtV5(schema.newConnection());
    expect(await check.select(check.exercise).get(), hasLength(1));
    await check.close();
  });

  test('los datos de una BD v1 se leen con la versión actual', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    final now = DateTime.utc(2026, 11, 10).toIso8601String();
    await old.customStatement(
      'INSERT INTO exercise (id, name, mechanics, updated_at) '
      "VALUES ('e1', 'Press de banca', 'compound', '$now')",
    );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    final rows = await db.select(db.exercises).get();
    expect(rows.single.name, 'Press de banca');
    expect(rows.single.isCustom, isFalse);
    await db.close();
  });
}
