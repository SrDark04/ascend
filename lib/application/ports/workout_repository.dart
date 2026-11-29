import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/previous_performance.dart';
import 'package:ascend/domain/workout/workout.dart';

/// Datos para registrar una serie.
final class LogSetCommand {
  const new({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.input,
    required this.completedAt,
  });

  /// Se genera antes de guardar (UUID v7) para poder mostrar la serie al
  /// instante (UI optimista) y reconocerla cuando llegue de la BD.
  final String id;
  final String sessionId;
  final String exerciseId;
  final SetInput input;
  final DateTime completedAt;
}

/// Puerto de sesiones de entrenamiento. Las lecturas son `Stream` para que
/// la UI se actualice sola; cada escritura es una transacción.
abstract interface class WorkoutRepository {
  /// La sesión en curso (sin `ended_at`), con sus ejercicios y series; o
  /// `null`. Sobrevive a un cierre forzado de la app (RNF-05).
  Stream<ActiveSession?> watchActiveSession();

  /// Sesiones terminadas, de la más reciente a la más antigua. `limit` nulo
  /// devuelve todas (historial); sin descartadas.
  Stream<List<SessionSummary>> watchRecentSessions({int? limit = 20});

  /// Una sesión terminada con todo su contenido; `null` si no existe, sigue
  /// en curso o fue descartada (la pantalla de detalle se cierra sola).
  Stream<SessionDetail?> watchSession(String sessionId);

  /// Ejercicios con al menos una serie en una sesión terminada, el último
  /// entrenado primero.
  Stream<List<ExerciseHistoryItem>> watchExercisesWithHistory();

  /// Lo hecho con [exerciseId] en cada sesión terminada, la más reciente
  /// primero. Ignora series y sesiones descartadas.
  Stream<List<ExerciseSessionLog>> watchExerciseHistory(String exerciseId);

  /// Para cada ejercicio de [exerciseIds], sus series de la sesión
  /// TERMINADA más reciente que lo incluyó (valores «fantasma»). Ignora la
  /// sesión en curso, las descartadas y las series borradas; los ejercicios
  /// sin historial no aparecen en el resultado.
  Future<Map<String, PreviousPerformance>> previousPerformance(
    List<String> exerciseIds,
  );

  /// Fija el descanso entre series de un ejercicio, en segundos (15–600), o
  /// `null` para volver al predeterminado. Vale también para ejercicios del
  /// seed: es un ajuste del usuario, no un dato del ejercicio.
  Future<void> setExerciseRest(String exerciseId, int? seconds);

  /// Ids de los ejercicios de una sesión, en su orden.
  Future<List<String>> exerciseIdsOf(String sessionId);

  Future<String> startSession({
    required DateTime startedAt,
    required LocalDate localDate,
    List<String> exerciseIds = const [],
  });

  /// Añade al final los ejercicios que aún no estén en la sesión.
  Future<void> addExercises(String sessionId, List<String> exerciseIds);

  /// Quita el ejercicio de la sesión y descarta sus series (borrado lógico).
  Future<void> removeExercise(String entryId);

  /// Fija el orden: `orderedEntryIds[i]` pasa a la posición `i`.
  Future<void> reorderExercises(String sessionId, List<String> orderedEntryIds);

  /// Registra la serie. `false` si la sesión ya no está en curso.
  Future<bool> logSet(LogSetCommand command);

  /// Cambia una serie existente. `false` si la sesión ya no está en curso.
  Future<bool> updateSet(String setId, SetInput input);

  Future<void> deleteSet(String setId);

  /// Cierra la sesión. `false` si no estaba en curso.
  Future<bool> finishSession({
    required String sessionId,
    required DateTime endedAt,
    double? sessionRpe,
    String? notes,
  });

  /// Descarta la sesión con todo lo que contiene (borrado lógico).
  Future<void> discardSession(String sessionId);

  /// Descarta todas las sesiones cuyas notas valgan exactamente [notes]
  /// (marca de los datos de ejemplo de desarrollo). Devuelve cuántas.
  Future<int> discardSessionsWithNotes(String notes);
}
