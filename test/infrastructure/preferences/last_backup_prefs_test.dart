import 'package:ascend/infrastructure/preferences/shared_prefs_settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryPrefs implements SharedPreferencesAsync {
  final values = <String, Object>{};

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _MemoryPrefs prefs;
  late SharedPrefsSettingsRepository repo;

  setUp(() {
    prefs = _MemoryPrefs();
    repo = SharedPrefsSettingsRepository(prefs);
  });

  test('sin respaldo previo devuelve null', () async {
    expect(await repo.loadLastBackupAt(), isNull);
  });

  test('guarda y recupera el instante en UTC', () async {
    final when = DateTime.utc(2026, 11, 28, 15, 30, 12);
    await repo.saveLastBackupAt(when);
    expect(await repo.loadLastBackupAt(), when);
    expect(
      prefs.values[SharedPrefsSettingsRepository.lastBackupKey],
      '2026-11-28T15:30:12.000Z',
    );
  });

  test('una hora local se guarda como el mismo instante en UTC', () async {
    final local = DateTime(2026, 11, 28, 18);
    await repo.saveLastBackupAt(local);
    expect((await repo.loadLastBackupAt())!.isAtSameMomentAs(local), isTrue);
  });

  test('un valor corrupto se ignora en vez de fallar', () async {
    prefs.values[SharedPrefsSettingsRepository.lastBackupKey] = 'ayer';
    expect(await repo.loadLastBackupAt(), isNull);
  });
}
