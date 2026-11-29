import 'package:ascend/application/usecases/export_backup.dart';
import 'package:ascend/domain/backup/backup_file.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/settings/theme_preference.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeBackupDataSource source;
  late MemoryBackupStore store;
  late FakeSettingsRepository settings;
  late FixedClock clock;
  late ExportBackup export;

  setUp(() {
    source = FakeBackupDataSource();
    store = MemoryBackupStore();
    settings = FakeSettingsRepository();
    clock = FixedClock(DateTime(2026, 11, 28, 18, 45));
    export = ExportBackup(
      source: source,
      store: store,
      settings: settings,
      clock: clock,
    );
  });

  test('guarda ascend-backup-FECHA.ascend con todas las tablas', () async {
    final r = await export.execute(appVersion: '0.2.0+2');
    expect(r.fileName, 'ascend-backup-2026-11-28.ascend');
    expect(r.path, '/tmp/backups/ascend-backup-2026-11-28.ascend');
    expect(store.lastName, r.fileName);
    expect(r.rowCount, 3);
    expect(r.sizeBytes, store.files[r.fileName]!.length);

    final file = BackupFile.decode(store.files[r.fileName]!);
    expect(file.tables.keys, ['exercise', 'workout_set']);
    expect(file.rowsOf('workout_set'), 2);
    expect(file.appVersion, '0.2.0+2');
    expect(file.schemaVersion, 5);
  });

  test('anota la versión del esquema de la BD de origen', () async {
    source.version = 7;
    final r = await export.execute(appVersion: '1');
    expect(BackupFile.decode(store.files[r.fileName]!).schemaVersion, 7);
  });

  test('incluye los ajustes del usuario', () async {
    settings
      ..unit = WeightUnit.lb
      ..theme = ThemePreference.dark;
    final r = await export.execute(appVersion: '1');
    expect(BackupFile.decode(store.files[r.fileName]!).preferences, {
      'weight_unit': 'lb',
      'theme_mode': 'dark',
    });
  });

  test('la fecha del respaldo es la del reloj, en UTC', () async {
    final r = await export.execute(appVersion: '1');
    expect(r.createdAt, clock.now().toUtc());
    expect(r.createdAt.isUtc, isTrue);
    expect(
      BackupFile.decode(store.files[r.fileName]!).createdAt,
      clock.now().toUtc(),
    );
  });

  test('anota cuándo se generó el último respaldo', () async {
    expect(settings.lastBackupAt, isNull);
    await export.execute(appVersion: '1');
    expect(settings.lastBackupAt, clock.now().toUtc());
  });

  test('un segundo respaldo del mismo día sustituye al primero', () async {
    await export.execute(appVersion: '1');
    source.tables = {'exercise': const []};
    clock.advance(const Duration(hours: 1));
    final r = await export.execute(appVersion: '1');
    expect(store.files, hasLength(1));
    expect(BackupFile.decode(store.files[r.fileName]!).rowCount, 0);
    expect(settings.lastBackupAt, clock.now().toUtc());
  });

  test('si falla la lectura no hay archivo ni se anota el respaldo', () async {
    source.failure = Exception('BD ocupada');
    await expectLater(export.execute(appVersion: '1'), throwsException);
    expect(store.files, isEmpty);
    expect(settings.lastBackupAt, isNull);
  });

  test('con la BD vacía genera un respaldo válido', () async {
    source.tables = {};
    final r = await export.execute(appVersion: '1');
    expect(r.rowCount, 0);
    expect(BackupFile.decode(store.files[r.fileName]!).tables, isEmpty);
  });
}
