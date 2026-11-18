import 'package:ascend/domain/exercises/exercise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const chest = 'm-chest';
  const triceps = 'm-triceps';
  const lats = 'm-lats';

  Exercise ex(
    String id,
    String name, {
    Set<String> primary = const {chest},
    Equipment equipment = Equipment.barbell,
    bool archived = false,
  }) => Exercise(
    id: id,
    name: name,
    equipment: equipment,
    mechanics: Mechanics.compound,
    primaryMuscleIds: primary,
    isArchived: archived,
  );

  final all = [
    ex('1', 'Press de banca con barra', primary: {chest}),
    ex(
      '2',
      'Press francés con barra Z',
      primary: {triceps},
      equipment: Equipment.ezBar,
    ),
    ex('3', 'Remo con barra', primary: {lats}),
    ex('4', 'Aperturas con mancuernas', equipment: Equipment.dumbbell),
    ex('5', 'Press de banca inclinado', archived: true),
  ];

  group('normalizeForSearch', () {
    test('ignora mayúsculas, tildes, ñ y espacios repetidos', () {
      expect(normalizeForSearch('  Press  FRANCÉS '), 'press frances');
      expect(normalizeForSearch('Peña'), 'pena');
      expect(normalizeForSearch('Bíceps'), normalizeForSearch('biceps'));
    });
  });

  group('filterExercises', () {
    List<String> ids(ExerciseFilter f) =>
        filterExercises(all, f).map((e) => e.id).toList();

    test('sin filtro: oculta archivados y ordena alfabéticamente', () {
      expect(ids(const ExerciseFilter()), ['4', '1', '2', '3']);
    });

    test('búsqueda por palabras sin tildes ni orden', () {
      expect(ids(const ExerciseFilter(query: 'frances')), ['2']);
      expect(ids(const ExerciseFilter(query: 'barra press')), ['1', '2']);
      expect(ids(const ExerciseFilter(query: 'xyz')), isEmpty);
    });

    test('por músculo principal', () {
      expect(ids(const ExerciseFilter(muscleIds: {triceps, lats})), ['2', '3']);
    });

    test('por equipo', () {
      expect(
        ids(
          const ExerciseFilter(
            equipment: {Equipment.dumbbell, Equipment.ezBar},
          ),
        ),
        ['4', '2'],
      );
    });

    test('incluye archivados si se pide', () {
      expect(ids(const ExerciseFilter(query: 'banca', includeArchived: true)), [
        '1',
        '5',
      ]);
    });

    test('filtros combinados', () {
      expect(
        ids(
          const ExerciseFilter(
            query: 'press',
            muscleIds: {chest},
            equipment: {Equipment.barbell},
          ),
        ),
        ['1'],
      );
    });
  });

  group('validateExerciseDraft', () {
    ExerciseDraft draft({
      String name = 'Press Larsen',
      Equipment? equipment = Equipment.barbell,
      Mechanics? mechanics = Mechanics.compound,
      Set<String> primary = const {chest},
      Set<String> secondary = const {},
    }) => ExerciseDraft(
      name: name,
      equipment: equipment,
      mechanics: mechanics,
      primaryMuscleIds: primary,
      secondaryMuscleIds: secondary,
    );

    test('un borrador completo es válido', () {
      expect(validateExerciseDraft(draft(), existing: all), isEmpty);
    });

    test('nombre corto, largo o vacío', () {
      expect(validateExerciseDraft(draft(name: ' a ')), {
        ExerciseDraftError.nameTooShort,
      });
      expect(validateExerciseDraft(draft(name: 'x' * 61)), {
        ExerciseDraftError.nameTooLong,
      });
    });

    test('nombre repetido sin distinguir tildes ni mayúsculas', () {
      expect(
        validateExerciseDraft(draft(name: 'remo CON  barra'), existing: all),
        {ExerciseDraftError.duplicateName},
      );
    });

    test('al editar, su propio nombre no cuenta como repetido', () {
      expect(
        validateExerciseDraft(
          draft(name: 'Remo con barra'),
          existing: all,
          editingId: '3',
        ),
        isEmpty,
      );
    });

    test('un archivado no bloquea el nombre', () {
      expect(
        validateExerciseDraft(
          draft(name: 'Press de banca inclinado'),
          existing: all,
        ),
        isEmpty,
      );
    });

    test('faltan equipo, tipo y músculo principal', () {
      expect(
        validateExerciseDraft(
          draft(equipment: null, mechanics: null, primary: const {}),
        ),
        {
          ExerciseDraftError.missingEquipment,
          ExerciseDraftError.missingMechanics,
          ExerciseDraftError.missingPrimaryMuscle,
        },
      );
    });

    test('notas de técnica: máximo 1000 caracteres', () {
      final long = ExerciseDraft(
        name: 'Press Larsen',
        equipment: Equipment.barbell,
        mechanics: Mechanics.compound,
        primaryMuscleIds: const {chest},
        techniqueNotes: 'x' * 1001,
      );
      expect(validateExerciseDraft(long), {ExerciseDraftError.notesTooLong});
      expect(
        const ExerciseDraft(name: 'a', primaryMuscleIds: {}).cleanNotes,
        isNull,
      );
    });

    test('un músculo no puede ser principal y secundario', () {
      expect(validateExerciseDraft(draft(secondary: const {chest})), {
        ExerciseDraftError.muscleBothPrimaryAndSecondary,
      });
    });
  });
}
