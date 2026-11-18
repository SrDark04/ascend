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

  test('al menos el 85 % de los ejercicios tiene ilustración', () {
    expect(guides.patterns.length / seed.exercises.length, greaterThan(0.85));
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
    expect(p('Face pull en polea'), isNull, reason: 'mejor sin ilustración');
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
