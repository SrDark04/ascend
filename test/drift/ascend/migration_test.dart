// Pruebas de migración (§5.5.5). Al subir schemaVersion:
//   dart run drift_dev make-migrations
// genera el dump nuevo, los pasos y los helpers; añade aquí una prueba
// «vN → vN+1 conserva los datos».
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('el esquema actual coincide con el último dump (v3)', () async {
    final schema = await verifier.schemaAt(3);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    await db.close();
  });

  for (final from in [1, 2]) {
    test('migración v$from → v3 produce exactamente el esquema v3', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(DatabaseConnection(connection));
      await verifier.migrateAndValidate(db, 3);
      await db.close();
    });
  }

  test('v2 → v3 conserva ejercicios ocultos y añade notas vacías', () async {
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

    final check = v3.DatabaseAtV3(schema.newConnection());
    expect(await check.select(check.exercise).get(), hasLength(1));
    await check.close();
  });

  test('v1 → v3 conserva sesiones, series y ejercicios', () async {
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

    // Y el resultado se lee con el esquema v3 generado.
    final check = v3.DatabaseAtV3(schema.newConnection());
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
