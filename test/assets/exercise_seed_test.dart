import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_seed.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/exercise_seed.dart';

/// El seed real de la app (assets/seeds/exercises.json) es coherente.
void main() {
  final seed = loadRealSeed();
  final uuidV7 = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  test('biblioteca amplia y los 15 grupos musculares pedidos', () {
    expect(seed.version, 2);
    expect(seed.exercises.length, greaterThanOrEqualTo(250));
    expect(seed.muscles.map((m) => m.name), [
      'Pecho',
      'Espalda dorsal',
      'Trapecio',
      'Deltoide anterior',
      'Deltoide lateral',
      'Deltoide posterior',
      'Bíceps',
      'Tríceps',
      'Antebrazo',
      'Cuádriceps',
      'Isquiotibiales',
      'Glúteos',
      'Aductores',
      'Gemelos',
      'Core',
    ]);
  });

  test('todos los id son UUID v7 únicos', () {
    final ids = [
      ...seed.muscles.map((m) => m.id),
      ...seed.exercises.map((e) => e.id),
    ];
    expect(ids.every(uuidV7.hasMatch), isTrue);
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('nombres únicos (sin tildes ni mayúsculas)', () {
    final names = seed.exercises.map((e) => normalizeForSearch(e.name));
    expect(names.toSet(), hasLength(seed.exercises.length));
  });

  test('se usan todos los equipos, incluidos Smith y barra de dominadas', () {
    expect(
      seed.exercises.map((e) => e.equipment).toSet(),
      Equipment.values.toSet(),
    );
  });

  test('los 136 ejercicios de v1 conservan su id', () {
    final ids = seed.exercises.map((e) => e.id).toSet();
    for (var i = 1; i <= 136; i++) {
      final suffix = i.toRadixString(16).padLeft(12, '0');
      expect(ids, contains('01a1e6cd-a800-7001-8000-$suffix'));
    }
  });

  test('cada grupo muscular es principal en al menos un ejercicio', () {
    final used = {for (final e in seed.exercises) ...e.primaryMuscleIds};
    expect(used, containsAll(seed.muscles.map((m) => m.id)));
  });

  test('cada ejercicio tiene equipo, tipo y músculos válidos', () {
    for (final e in seed.exercises) {
      final draft = ExerciseDraft(
        name: e.name,
        equipment: e.equipment,
        mechanics: e.mechanics,
        primaryMuscleIds: e.primaryMuscleIds,
        secondaryMuscleIds: e.secondaryMuscleIds,
      );
      expect(validateExerciseDraft(draft), isEmpty, reason: e.name);
    }
  });

  group('rechaza un seed incoherente', () {
    Map<String, Object?> json(Map<String, Object?> exercise) => {
      'version': 1,
      'muscles': [
        {'id': 'm1', 'code': 'chest', 'name': 'Pecho'},
      ],
      'exercises': [
        {
          'id': 'e1',
          'name': 'X',
          'equipment': 'barbell',
          'mechanics': 'compound',
          'primary': ['chest'],
          ...exercise,
        },
      ],
    };

    test('músculo desconocido', () {
      expect(
        () => ExerciseSeed.fromJson(
          json({
            'primary': ['nope'],
          }),
        ),
        throwsFormatException,
      );
    });

    test('equipo desconocido', () {
      expect(
        () => ExerciseSeed.fromJson(json({'equipment': 'piedra'})),
        throwsFormatException,
      );
    });

    test('id repetido', () {
      expect(
        () => ExerciseSeed.fromJson(json({'id': 'm1'})),
        throwsFormatException,
      );
    });

    test('sin músculo principal', () {
      expect(
        () => ExerciseSeed.fromJson(json({'primary': <String>[]})),
        throwsFormatException,
      );
    });

    test('el seed mínimo válido sí se acepta', () {
      expect(ExerciseSeed.fromJson(json({})).exercises, hasLength(1));
    });
  });
}
