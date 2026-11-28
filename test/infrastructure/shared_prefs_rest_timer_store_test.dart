import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/infrastructure/preferences/shared_prefs_rest_timer_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `SharedPreferencesAsync` en memoria: solo lo que usa el almacén.
class _MemoryPrefs implements SharedPreferencesAsync {
  final values = <String, Object>{};

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<int?> getInt(String key) async => values[key] as int?;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  Future<void> setInt(String key, int value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _MemoryPrefs prefs;
  late SharedPrefsRestTimerStore store;

  setUp(() {
    prefs = _MemoryPrefs();
    store = SharedPrefsRestTimerStore(prefs);
  });

  final timer = RestTimer(
    exerciseId: 'e1',
    exerciseName: 'Press de banca',
    startedAt: DateTime(2026, 11, 20, 18),
    endsAt: DateTime(2026, 11, 20, 18, 1, 30),
  );

  test('sin nada guardado devuelve null', () async {
    expect(await store.load(), isNull);
  });

  test('con datos incompletos devuelve null en vez de fallar', () async {
    prefs.values['rest_timer.exercise_id'] = 'e1';
    expect(await store.load(), isNull);
  });

  test('guarda y recupera el descanso entero', () async {
    await store.save(timer);
    final loaded = (await store.load())!;
    expect(loaded.exerciseId, 'e1');
    expect(loaded.exerciseName, 'Press de banca');
    expect(loaded.startedAt, timer.startedAt);
    expect(loaded.endsAt, timer.endsAt);
    expect(loaded.total, const Duration(seconds: 90));
  });

  test('guardar de nuevo sustituye al anterior', () async {
    await store.save(timer);
    await store.save(
      timer.adjusted(const Duration(seconds: 15), timer.startedAt),
    );
    expect((await store.load())!.total, const Duration(seconds: 105));
  });

  test('clear lo borra por completo', () async {
    await store.save(timer);
    await store.clear();
    expect(prefs.values, isEmpty, reason: 'no deja claves sueltas');
    expect(await store.load(), isNull);
    await store.clear(); // idempotente
    expect(await store.load(), isNull);
  });
}
