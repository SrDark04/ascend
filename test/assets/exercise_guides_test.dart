import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/exercise_seed.dart';

/// Las guías reales (assets/guides/exercise_guides_es.json) son coherentes
/// con el seed.
void main() {
  final seed = loadRealSeed();
  final guides = loadRealGuides();
  final seedIds = {for (final e in seed.exercises) e.id};
  final byId = {for (final e in seed.exercises) e.id: e};

  test('solo hay guías e ilustraciones de ejercicios que existen', () {
    expect(seedIds, containsAll(guides.guides.keys));
    expect(seedIds, containsAll(guides.patterns.keys));
  });

  test('fase 1: al menos 50 guías de texto', () {
    expect(guides.guides.length, greaterThanOrEqualTo(50));
  });

  test('TODOS los ejercicios del seed tienen ilustración', () {
    final without = [
      for (final e in seed.exercises)
        if (guides.patternFor(e.id) == null) e.name,
    ];
    expect(without, isEmpty, reason: 'sin ilustración: $without');
  });

  test('cada patrón de movimiento lo usa al menos un ejercicio', () {
    final used = guides.patterns.values.toSet();
    final unused = MovementPattern.values.where((p) => !used.contains(p));
    expect(unused, isEmpty, reason: 'patrones sin ejercicio: $unused');
  });

  test('las ilustraciones aproximadas existen y son pocas', () {
    expect(seedIds, containsAll(guides.approximate));
    expect(guides.approximate, isNotEmpty);
    expect(guides.approximate.length, lessThan(10));
    for (final id in guides.approximate) {
      expect(guides.patternFor(id), isNotNull, reason: byId[id]!.name);
      expect(guides.isApproximate(id), isTrue);
    }
    final press = seed.exercises.firstWhere(
      (e) => e.name == 'Press de banca con barra',
    );
    expect(guides.isApproximate(press.id), isFalse);
  });

  test('los básicos tienen guía e ilustración', () {
    for (final name in [
      'Sentadilla con barra',
      'Peso muerto convencional',
      'Press de banca con barra',
      'Press militar con barra',
      'Dominadas',
      'Remo con barra',
    ]) {
      final id = seed.exercises.firstWhere((e) => e.name == name).id;
      expect(guides.guideFor(id), isNotNull, reason: name);
      expect(guides.patternFor(id), isNotNull, reason: name);
    }
  });

  test('cada guía tiene pasos suficientes y texto no vacío', () {
    for (final MapEntry(:key, value: g) in guides.guides.entries) {
      final all = [...g.preparation, ...g.steps, ...g.cues, ...g.commonErrors];
      expect(g.steps.length, greaterThanOrEqualTo(2), reason: byId[key]!.name);
      expect(all.every((t) => t.trim().length > 5), isTrue);
    }
  });

  test('patrones coherentes con el nombre (muestras)', () {
    MovementPattern? p(String name) =>
        guides.patternFor(seed.exercises.firstWhere((e) => e.name == name).id);
    expect(p('Sentadilla con barra'), MovementPattern.squat);
    expect(p('Peso muerto rumano con barra'), MovementPattern.hinge);
    expect(p('Curl femoral tumbado'), MovementPattern.legCurl);
    expect(p('Elevación de talones sentado'), MovementPattern.calfRaise);
    expect(p('Jalón al pecho'), MovementPattern.verticalPullSeated);
    expect(p('Face pull en polea'), MovementPattern.facePull);
    expect(p('Face pull con banda elástica'), MovementPattern.facePull);
    expect(p('Remo invertido'), MovementPattern.invertedRow);
    expect(p('Curl de muñeca con barra'), MovementPattern.wristCurl);
    expect(p('Curl de muñeca inverso con barra'), MovementPattern.wristCurl);
    expect(p('Rodillo de muñeca'), MovementPattern.wristRoller);
    expect(p('Pinza con discos'), MovementPattern.pinchHold);
    expect(p('Patada de glúteo en polea'), MovementPattern.kickbackStanding);
    expect(
      p('Patada de glúteo en cuadrupedia'),
      MovementPattern.kickbackQuadruped,
    );
    expect(p('Dead bug'), MovementPattern.deadBug);
    expect(p('Superman'), MovementPattern.superman);
    expect(p('Pájaro-perro'), MovementPattern.birdDog);
    expect(p('Posición hueca'), MovementPattern.hollowHold);
    expect(p('L-sit en paralelas'), MovementPattern.lSit);
    expect(p('Elevación de piernas tumbado'), MovementPattern.lyingLegRaise);
    expect(
      p('Levantamiento turco con kettlebell'),
      MovementPattern.turkishGetUp,
    );
  });

  test('lee y valida la lista de aproximadas', () {
    final ok = ExerciseGuideCatalog.fromJson({
      'version': 1,
      'patterns': {'a': 'squat'},
      'guides': <String, Object?>{},
      'approximate': ['a'],
    });
    expect(ok.isApproximate('a'), isTrue);
    expect(ok.isApproximate('b'), isFalse);
    expect(
      ExerciseGuideCatalog.fromJson({
        'version': 1,
        'patterns': <String, Object?>{},
        'guides': <String, Object?>{},
      }).approximate,
      isEmpty,
      reason: 'es opcional (catálogos antiguos)',
    );
    expect(
      () => ExerciseGuideCatalog.fromJson({
        'version': 1,
        'patterns': <String, Object?>{},
        'guides': <String, Object?>{},
        'approximate': [1],
      }),
      throwsFormatException,
    );
  });

  test('rechaza un catálogo incoherente', () {
    expect(
      () => ExerciseGuideCatalog.fromJson({
        'version': 1,
        'patterns': {'x': 'teletransporte'},
        'guides': <String, Object?>{},
      }),
      throwsFormatException,
    );
    expect(
      () => ExerciseGuideCatalog.fromJson({
        'version': 1,
        'patterns': <String, Object?>{},
        'guides': {
          'x': {
            'prep': ['a'],
            'steps': ['solo uno'],
            'cues': ['c'],
            'errors': ['e'],
          },
        },
      }),
      throwsFormatException,
    );
  });
}
