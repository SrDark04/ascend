import 'package:ascend/application/ports/exercise_repository.dart';
import 'package:ascend/application/ports/workout_repository.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/common/uuid_v7.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Marca (en las notas) de las sesiones de ejemplo, para poder borrarlas.
const devSeedNotes = 'Datos de ejemplo (dev)';

/// Crea sesiones de ejemplo con progresión de carga para probar el
/// historial en el celular. Solo se ofrece en dev; usa los mismos casos de
/// escritura que la app (sesión → series → terminar).
class SeedDevHistory {
  const new({
    required this._workouts,
    required this._exercises,
    required this._clock,
    required this._ids,
  });

  final WorkoutRepository _workouts;
  final ExerciseRepository _exercises;
  final Clock _clock;
  final UuidV7Generator _ids;

  /// (ejercicio, carga inicial en kg). Carga 0 = peso corporal.
  static const _dayA = [
    ('Press de banca con barra', 60.0),
    ('Press militar con barra', 40.0),
    ('Dominadas', 0.0),
  ];
  static const _dayB = [
    ('Sentadilla con barra', 80.0),
    ('Peso muerto rumano con barra', 70.0),
    ('Remo con barra', 60.0),
  ];

  /// Hace cuántos días ocurrió cada sesión (de la más antigua a la última).
  static const _daysAgo = [40, 37, 33, 30, 26, 23, 19, 16, 12, 9, 5, 2];

  /// Crea las sesiones y devuelve cuántas; 0 si faltan ejercicios.
  Future<int> execute() async {
    final all = await _exercises.watchExercises().first;
    final byName = {for (final e in all) e.name: e.id};
    var created = 0;
    for (final (i, ago) in _daysAgo.indexed) {
      final plan = i.isEven ? _dayA : _dayB;
      final exercises = [
        for (final (name, base) in plan)
          if (byName[name] != null) (byName[name]!, base),
      ];
      if (exercises.length < 2) return 0;

      final date = _clock.today().addDays(-ago);
      final start = _at(date, 18);
      final id = await _workouts.startSession(
        startedAt: start,
        localDate: date,
        exerciseIds: [for (final (exerciseId, _) in exercises) exerciseId],
      );
      var minute = 0;
      for (final (exerciseId, base) in exercises) {
        // Sube 2,5 kg cada dos sesiones del mismo día.
        final load = base == 0 ? 0.0 : base + (i ~/ 2) * 2.5;
        final sets = <SetInput>[
          if (load > 0)
            SetInput(
              type: SetType.warmup,
              weightKg: (load * 0.5 / 2.5).round() * 2.5,
              reps: 10,
              rir: null,
            ),
          for (final (reps, rir) in [(8, 3.0), (8, 2.0), (7, 1.0)])
            SetInput(
              type: SetType.working,
              weightKg: load,
              reps: base == 0 ? reps - 2 + (i ~/ 4) : reps,
              rir: rir,
            ),
        ];
        for (final input in sets) {
          minute += 3;
          await _workouts.logSet(
            LogSetCommand(
              id: _ids.next(),
              sessionId: id,
              exerciseId: exerciseId,
              input: input,
              completedAt: start.add(Duration(minutes: minute)),
            ),
          );
        }
      }
      await _workouts.finishSession(
        sessionId: id,
        endedAt: start.add(Duration(minutes: minute + 5)),
        sessionRpe: 6.0 + (i % 3),
        notes: devSeedNotes,
      );
      created++;
    }
    return created;
  }

  /// Borra solo las sesiones creadas por [execute].
  Future<int> clear() => _workouts.discardSessionsWithNotes(devSeedNotes);

  static DateTime _at(LocalDate d, int hour) =>
      DateTime(d.year, d.month, d.day, hour);
}
