import 'package:ascend/app/app_version.dart';
import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/backup_ports.dart';
import 'package:ascend/application/usecases/export_backup.dart';
import 'package:ascend/infrastructure/backup/drift_backup_data_source.dart';
import 'package:ascend/infrastructure/backup/file_backup_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backupDataSourceProvider = Provider<BackupDataSource>(
  (ref) => DriftBackupDataSource(ref.watch(appDatabaseProvider)),
);

final backupStoreProvider = Provider<BackupStore>(
  (ref) => const FileBackupStore(),
);

final exportBackupProvider = Provider<ExportBackup>(
  (ref) => ExportBackup(
    source: ref.watch(backupDataSourceProvider),
    store: ref.watch(backupStoreProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Cuándo se generó el último respaldo (UTC); `null` si nunca.
final lastBackupAtProvider = FutureProvider<DateTime?>(
  (ref) => ref.watch(settingsRepositoryProvider).loadLastBackupAt(),
);

enum BackupStatus { idle, working }

/// Resultado de pulsar «Exportar respaldo».
sealed class BackupOutcome {
  const new();
}

final class BackupDone extends BackupOutcome {
  const new(this.result);
  final BackupExportResult result;
}

final class BackupFailed extends BackupOutcome {
  const new();
}

/// Genera el respaldo y abre la hoja de compartir del sistema.
class BackupController extends Notifier<BackupStatus> {
  @override
  BackupStatus build() => BackupStatus.idle;

  Future<BackupOutcome> export({required String subject}) async {
    if (state == BackupStatus.working) return const BackupFailed();
    state = BackupStatus.working;
    try {
      final result = await ref
          .read(exportBackupProvider)
          .execute(appVersion: '$appVersion+$appBuildNumber');
      ref.invalidate(lastBackupAtProvider);
      await ref
          .read(fileSharerProvider)
          .shareFile(result.path, subject: subject);
      return BackupDone(result);
    } on Exception catch (e, s) {
      ref.read(appLogProvider).error('Exportar respaldo falló', e, s);
      return const BackupFailed();
    } finally {
      state = BackupStatus.idle;
    }
  }
}

final backupControllerProvider =
    NotifierProvider<BackupController, BackupStatus>(BackupController.new);
