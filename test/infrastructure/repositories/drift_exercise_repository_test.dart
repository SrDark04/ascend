import 'package:ascend/application/usecases/exercise_library.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:ascend/infrastructure/repositories/drift_exercise_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/exercise_seed.dart';
import '../../helpers/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late DriftExerciseRepository repo;
  late ExerciseLibrary library;
  late FixedClock clock;
  final seed = loadRealSeed();
  final chest = seed.muscles.first.id;
  final triceps = seed.muscles.firstWhere((m) => m.name == 'Tríceps').id;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = FixedClock(DateTime(2026, 11, 17, 18));
    repo = DriftExerciseRepository(
      db: db,
      clock: clock,
      ids: UuidV7Generator(clock: clock),
    );
    library = ExerciseLibrary(repository: repo, log: FakeLog());
  });
  tearDown(() => db.close());

  ExerciseDraft draft(String name) => ExerciseDraft(
    name: name,
    equipment: Equipment.dumbbell,
    mechanics: Mechanics.isolation,
    primaryMuscleIds: {triceps},
    secondaryMuscleIds: {chest},
  );

  test('aplica el seed completo con sus músculos', () async {
    final result = await repo.applySeed(seed);
    expect(result.added, seed.exercises.length);
    expect(result.updated, 0);
    final all = await repo.watchExercises().first;
    expect(all, hasLength(seed.exercises.length));
    expect(
      all.every((e) => !e.isCustom && e.primaryMuscleIds.isNotEmpty),
      isTrue,
    );
    final muscles = await repo.watchMuscles().first;
    expect(muscles.map((m) => m.name).first, 'Pecho');
    expect(muscles.map((m) => m.name).last, 'Core');
  });

  test('el seed es idempotente y respeta lo que el usuario ocultó', () async {
    await repo.applySeed(seed);
    final hidden = seed.exercises.first.id;
    await repo.setArchived(hidden, archived: true);

    final again = await repo.applySeed(seed);
    expect((again.added, again.updated), (0, 0), reason: 'segunda carga');
    final all = await repo.watchExercises().first;
    expect(all, hasLength(seed.exercises.length));
    expect(all.firstWhere((e) => e.id == hidden).isArchived, isTrue);
    final links = await db.select(db.exerciseMuscles).get();
    expect(
      links.length,
      seed.exercises.fold<int>(
        0,
        (n, e) => n + e.primaryMuscleIds.length + e.secondaryMuscleIds.length,
      ),
    );
  });

  test(
    'crea un ejercicio propio con UUID v7 y lo devuelve el stream',
    () async {
      await repo.applySeed(seed);
      final result = await library.create(draft('Extensión Tate'));
      final id = (result as ExerciseSaved).id;
      expect(id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      final e = (await repo.findById(id))!;
      expect(e.isCustom, isTrue);
      expect(e.primaryMuscleIds, {triceps});
      expect(e.secondaryMuscleIds, {chest});
      final row = await (db.select(
        db.exercises,
      )..where((t) => t.id.equals(id))).getSingle();
      expect(row.updatedAt, clock.now());
    },
  );

  test('no permite nombres repetidos ni editar ejercicios del seed', () async {
    await repo.applySeed(seed);
    final dup = await library.create(draft('press de banca CON barra'));
    expect(dup, isA<ExerciseInvalid>());
    expect((dup as ExerciseInvalid).errors, {ExerciseDraftError.duplicateName});

    final seedId = seed.exercises.first.id;
    expect(
      await library.update(seedId, draft('Otro')),
      isA<ExerciseNotEditable>(),
    );
  });

  test('edita un ejercicio propio y reemplaza sus músculos', () async {
    await repo.applySeed(seed);
    final id =
        ((await library.create(draft('Extensión Tate'))) as ExerciseSaved).id;
    clock.advance(const Duration(minutes: 5));
    final result = await library.update(
      id,
      ExerciseDraft(
        name: '  Extensión   Tate con mancuernas ',
        equipment: Equipment.dumbbell,
        mechanics: Mechanics.isolation,
        isUnilateral: true,
        primaryMuscleIds: {triceps},
      ),
    );
    expect(result, isA<ExerciseSaved>());
    final e = (await repo.findById(id))!;
    expect(e.name, 'Extensión Tate con mancuernas');
    expect(e.isUnilateral, isTrue);
    expect(e.secondaryMuscleIds, isEmpty);
  });

  test('guarda las notas de técnica limpias; vacías = null', () async {
    await repo.applySeed(seed);
    final id = ((await library.create(
      ExerciseDraft(
        name: 'Remo pecho apoyado',
        equipment: Equipment.dumbbell,
        mechanics: Mechanics.compound,
        primaryMuscleIds: {triceps},
        techniqueNotes: '  Pecho pegado al banco.  ',
      ),
    )) as ExerciseSaved).id;
    expect((await repo.findById(id))!.techniqueNotes, 'Pecho pegado al banco.');

    await library.update(
      id,
      ExerciseDraft(
        name: 'Remo pecho apoyado',
        equipment: Equipment.dumbbell,
        mechanics: Mechanics.compound,
        primaryMuscleIds: {triceps},
        techniqueNotes: '   ',
      ),
    );
    expect((await repo.findById(id))!.techniqueNotes, isNull);
  });

  test('archivar y restaurar conserva el ejercicio', () async {
    await repo.applySeed(seed);
    final id =
        ((await library.create(draft('Extensión Tate'))) as ExerciseSaved).id;
    await library.archive(id);
    expect((await repo.findById(id))!.isArchived, isTrue);
    await library.restore(id);
    expect((await repo.findById(id))!.isArchived, isFalse);
  });

  test('ExerciseLibrary.seed usa la fuente y registra el resultado', () async {
    final log = FakeLog();
    final source = FileExerciseSeedSource();
    final lib = ExerciseLibrary(repository: repo, log: log);
    await lib.seed(source);
    await lib.seed(source);
    expect(source.loads, 2);
    expect(log.entries.where((e) => e.contains('Seed v')), hasLength(1));
  });
}
