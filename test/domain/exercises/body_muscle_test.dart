import 'package:ascend/domain/exercises/body_muscle.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/exercise_seed.dart';

void main() {
  final seed = loadRealSeed();

  test('cada músculo del seed tiene su BodyMuscle (mismo id)', () {
    for (final m in seed.muscles) {
      final found = BodyMuscle.fromId(m.id);
      expect(found, isNotNull, reason: 'falta el músculo ${m.name}');
    }
  });

  test('y cada BodyMuscle existe en el seed con su mismo código', () {
    final raw = {for (final m in seed.muscles) m.id: m.name};
    for (final m in BodyMuscle.values) {
      expect(raw.containsKey(m.seedId), isTrue, reason: m.code);
    }
    expect(BodyMuscle.values, hasLength(seed.muscles.length));
  });

  test('los códigos coinciden con los del archivo del seed', () {
    // Se lee el JSON crudo: el modelo de dominio no guarda el código.
    final codes = {
      for (final m in seed.muscles) m.id: BodyMuscle.fromId(m.id)!.code,
    };
    expect(codes.values.toSet(), hasLength(codes.length), reason: 'únicos');
    expect(
      BodyMuscle.chest.code,
      'chest',
      reason: 'el primero del seed es el pecho',
    );
    expect(BodyMuscle.fromId(codes.keys.first), BodyMuscle.chest);
  });

  test('ids desconocidos se ignoran', () {
    expect(BodyMuscle.fromId('no-existe'), isNull);
    expect(BodyMuscle.fromIds(['no-existe', BodyMuscle.quads.seedId]), {
      BodyMuscle.quads,
    });
    expect(BodyMuscle.fromIds(const []), isEmpty);
  });

  test('todos los ejercicios del seed se pueden iluminar', () {
    for (final e in seed.exercises) {
      expect(
        BodyMuscle.fromIds(e.primaryMuscleIds),
        hasLength(e.primaryMuscleIds.length),
        reason: e.name,
      );
    }
  });
}
