import 'package:ascend/application/ports/backup_ports.dart';
import 'package:ascend/application/ports/settings_repository.dart';
import 'package:ascend/domain/backup/backup_file.dart';
import 'package:ascend/domain/common/clock.dart';

/// Lo que se generó al exportar.
final class BackupExportResult {
  const new({
    required this.path,
    required this.fileName,
    required this.rowCount,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String path;
  final String fileName;
  final int rowCount;
  final int sizeBytes;
  final DateTime createdAt;
}

/// Genera el respaldo `.ascend` (RF-18, §5.6): todas las tablas más los
/// ajustes, comprimido. Compartirlo es otro paso (decide el usuario).
class ExportBackup {
  const new({
    required this._source,
    required this._store,
    required this._settings,
    required this._clock,
  });

  final BackupDataSource _source;
  final BackupStore _store;
  final SettingsRepository _settings;
  final Clock _clock;

  Future<BackupExportResult> execute({required String appVersion}) async {
    final now = _clock.now();
    final tables = await _source.dumpTables();
    final backup = BackupFile(
      createdAt: now.toUtc(),
      appVersion: appVersion,
      schemaVersion: await _source.schemaVersion(),
      tables: tables,
      preferences: {
        'weight_unit': (await _settings.loadWeightUnit()).storageKey,
        'theme_mode': (await _settings.loadThemePreference()).storageKey,
      },
    );
    final bytes = backup.encode();
    final fileName = backupFileName(now);
    final path = await _store.write(fileName, bytes);
    // Solo se anota cuando el archivo ya existe.
    await _settings.saveLastBackupAt(now.toUtc());
    return BackupExportResult(
      path: path,
      fileName: fileName,
      rowCount: backup.rowCount,
      sizeBytes: bytes.length,
      createdAt: now.toUtc(),
    );
  }
}
