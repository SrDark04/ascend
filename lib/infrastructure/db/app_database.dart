import 'package:ascend/application/ports/database_diagnostics.dart';
import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/infrastructure/db/app_database.steps.dart';
import 'package:ascend/infrastructure/db/converters.dart';
import 'package:ascend/infrastructure/db/tables/exercise.dart';
import 'package:ascend/infrastructure/db/tables/user_profile.dart';
import 'package:ascend/infrastructure/db/tables/workout.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Base de datos local de Ascend (Drift sobre SQLCipher, §5.1 y §9).
///
/// ⚠ Los datos reales del usuario viven aquí. Cada cambio de esquema:
/// 1. sube [schemaVersion];
/// 2. `dart run drift_dev make-migrations` (dump + pasos + pruebas);
/// 3. añade el paso en [migration] y una prueba con datos de la versión
///    anterior. Ninguna migración puede perder datos.
@DriftDatabase(
  tables: [
    UserProfiles,
    MuscleGroups,
    Exercises,
    ExerciseMuscles,
    WorkoutSessions,
    SessionExercises,
    WorkoutSets,
  ],
)
class AppDatabase extends _$AppDatabase implements DatabaseDiagnostics {
  new(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // v2 (1.1): ocultar/archivar ejercicios y orden de músculos. Solo
      // añade columnas con valor por defecto: no toca datos existentes.
      from1To2: (m, schema) async {
        await m.addColumn(schema.exercise, schema.exercise.archivedAt);
        await m.addColumn(schema.muscleGroup, schema.muscleGroup.sortOrder);
      },
      // v3 (1.1b): notas de técnica de los ejercicios propios. Columna
      // nueva y vacía: no toca datos existentes.
      from2To3: (m, schema) async {
        await m.addColumn(schema.exercise, schema.exercise.techniqueNotes);
      },
      // v4 (1.2): orden de los ejercicios de una sesión. Tabla nueva: no
      // toca datos existentes. (En v3 la app no podía crear sesiones, así
      // que no hay filas antiguas que rellenar.)
      from3To4: (m, schema) async {
        await m.createTable(schema.sessionExercise);
        await m.createIndex(schema.idxSessionExerciseOrder);
      },
      // v5 (1.4): descanso configurable por ejercicio. Columna nueva y
      // vacía (= predeterminado): no toca datos existentes.
      from4To5: (m, schema) async {
        await m.addColumn(schema.exercise, schema.exercise.defaultRestS);
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  @override
  Future<DatabaseInfo> describe() async {
    final version = await customSelect('PRAGMA user_version').getSingle();
    final cipher = await customSelect('PRAGMA cipher_version').get();
    return DatabaseInfo(
      schemaVersion: version.data.values.first as int,
      cipherVersion: cipher.isEmpty
          ? null
          : cipher.first.data.values.first as String?,
    );
  }
}
