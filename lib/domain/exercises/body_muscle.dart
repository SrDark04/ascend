/// Músculos que la ilustración sabe resaltar. Cada uno corresponde a un
/// músculo del seed (`assets/seeds/exercises.json`); los ejercicios propios
/// usan los mismos músculos, así que el mapeo vale para todos. Dart puro.
enum BodyMuscle {
  chest('chest', '01a1e6cd-a800-7000-8000-000000000001'),
  lats('lats', '01a1e6cd-a800-7000-8000-000000000002'),
  traps('traps', '01a1e6cd-a800-7000-8000-000000000003'),
  frontDelt('front_delt', '01a1e6cd-a800-7000-8000-000000000004'),
  sideDelt('side_delt', '01a1e6cd-a800-7000-8000-000000000005'),
  rearDelt('rear_delt', '01a1e6cd-a800-7000-8000-000000000006'),
  biceps('biceps', '01a1e6cd-a800-7000-8000-000000000007'),
  triceps('triceps', '01a1e6cd-a800-7000-8000-000000000008'),
  forearms('forearms', '01a1e6cd-a800-7000-8000-000000000009'),
  quads('quads', '01a1e6cd-a800-7000-8000-00000000000a'),
  hamstrings('hamstrings', '01a1e6cd-a800-7000-8000-00000000000b'),
  glutes('glutes', '01a1e6cd-a800-7000-8000-00000000000c'),
  adductors('adductors', '01a1e6cd-a800-7000-8000-00000000000d'),
  calves('calves', '01a1e6cd-a800-7000-8000-00000000000e'),
  core('core', '01a1e6cd-a800-7000-8000-00000000000f');

  new(this.code, this.seedId);

  /// Código del seed (`chest`, `front_delt`…).
  final String code;

  /// Id del músculo en la BD.
  final String seedId;

  static final Map<String, BodyMuscle> _byId = {
    for (final m in values) m.seedId: m,
  };

  /// El músculo con ese id de BD, o `null` si no se conoce.
  static BodyMuscle? fromId(String id) => _byId[id];

  /// Los músculos conocidos de [ids] (ignora los demás).
  static Set<BodyMuscle> fromIds(Iterable<String> ids) => {
    for (final id in ids) ?fromId(id),
  };
}
