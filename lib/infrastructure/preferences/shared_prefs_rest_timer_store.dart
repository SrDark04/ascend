import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [RestTimerStore] sobre `SharedPreferencesAsync`: guarda el descanso en
/// marcha para recuperarlo si la app se cierra a medias.
class SharedPrefsRestTimerStore implements RestTimerStore {
  new([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const _exerciseId = 'rest_timer.exercise_id';
  static const _exerciseName = 'rest_timer.exercise_name';
  static const _startedMs = 'rest_timer.started_ms';
  static const _endsMs = 'rest_timer.ends_ms';

  final SharedPreferencesAsync _prefs;

  @override
  Future<RestTimer?> load() async {
    final id = await _prefs.getString(_exerciseId);
    final name = await _prefs.getString(_exerciseName);
    final started = await _prefs.getInt(_startedMs);
    final ends = await _prefs.getInt(_endsMs);
    if (id == null || name == null || started == null || ends == null) {
      return null;
    }
    return RestTimer(
      exerciseId: id,
      exerciseName: name,
      startedAt: DateTime.fromMillisecondsSinceEpoch(started),
      endsAt: DateTime.fromMillisecondsSinceEpoch(ends),
    );
  }

  @override
  Future<void> save(RestTimer timer) async {
    await _prefs.setString(_exerciseId, timer.exerciseId);
    await _prefs.setString(_exerciseName, timer.exerciseName);
    await _prefs.setInt(_startedMs, timer.startedAt.millisecondsSinceEpoch);
    await _prefs.setInt(_endsMs, timer.endsAt.millisecondsSinceEpoch);
  }

  @override
  Future<void> clear() async {
    for (final key in [_exerciseId, _exerciseName, _startedMs, _endsMs]) {
      await _prefs.remove(key);
    }
  }
}
