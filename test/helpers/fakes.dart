import 'dart:async';

import 'package:ascend/application/ports/app_log.dart';
import 'package:ascend/application/ports/backup_ports.dart';
import 'package:ascend/application/ports/database_diagnostics.dart';
import 'package:ascend/application/ports/file_sharer.dart';
import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/application/ports/settings_repository.dart';
import 'package:ascend/domain/backup/backup_file.dart';
import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/settings/theme_preference.dart';
import 'package:ascend/domain/workout/rest_timer.dart';

class FakeSettingsRepository implements SettingsRepository {
  ThemePreference theme = ThemePreference.system;
  WeightUnit unit = WeightUnit.kg;
  bool restPrompted = false;
  DateTime? lastBackupAt;

  @override
  Future<ThemePreference> loadThemePreference() async => theme;

  @override
  Future<void> saveThemePreference(ThemePreference preference) async =>
      theme = preference;

  @override
  Future<WeightUnit> loadWeightUnit() async => unit;

  @override
  Future<void> saveWeightUnit(WeightUnit unit) async => this.unit = unit;

  @override
  Future<bool> loadRestPermissionPrompted() async => restPrompted;

  @override
  Future<void> saveRestPermissionPrompted({required bool shown}) async =>
      restPrompted = shown;

  @override
  Future<DateTime?> loadLastBackupAt() async => lastBackupAt;

  @override
  Future<void> saveLastBackupAt(DateTime when) async => lastBackupAt = when;
}

/// Registro en memoria.
class FakeLog implements AppLog, LogStore {
  final entries = <String>[];
  String exportPath = '/tmp/ascend-log.txt';
  String? lastHeader;

  @override
  void info(String message) => entries.add('INFO $message');

  @override
  void warning(String message, [Object? error, StackTrace? stackTrace]) =>
      entries.add('WARN $message :: $error');

  @override
  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      entries.add('ERROR $message :: $error');

  @override
  Future<List<String>> recentErrors({int limit = 20}) async =>
      entries.where((e) => e.startsWith('ERROR')).toList();

  @override
  Future<String> exportToFile({required String header}) async {
    lastHeader = header;
    return exportPath;
  }
}

class FakeFileSharer implements FileSharer {
  final shared = <String>[];

  @override
  Future<void> shareFile(String path, {String? subject}) async =>
      shared.add(path);
}

class FakeDatabaseDiagnostics implements DatabaseDiagnostics {
  @override
  Future<DatabaseInfo> describe() async =>
      const DatabaseInfo(schemaVersion: 1, cipherVersion: '4.6.1 community');
}

/// Aviso de descanso falso: registra lo que se programa y se cancela.
class FakeRestNotifier implements RestNotifier {
  RestPermissions current = const RestPermissions(
    notifications: PermissionState.granted,
    exactAlarms: PermissionState.granted,
  );

  /// Lo que concede cada petición (el diálogo del sistema).
  PermissionState notificationsAnswer = PermissionState.granted;
  PermissionState exactAnswer = PermissionState.granted;

  final scheduled = <({DateTime at, String title, String body})>[];
  int cancels = 0;
  int notificationRequests = 0;
  int exactRequests = 0;
  Exception? failSchedule;

  @override
  Future<RestPermissions> permissions() async => current;

  @override
  Future<PermissionState> requestNotifications() async {
    notificationRequests++;
    current = RestPermissions(
      notifications: notificationsAnswer,
      exactAlarms: current.exactAlarms,
    );
    return notificationsAnswer;
  }

  @override
  Future<PermissionState> requestExactAlarms() async {
    exactRequests++;
    current = RestPermissions(
      notifications: current.notifications,
      exactAlarms: exactAnswer,
    );
    return exactAnswer;
  }

  @override
  Future<void> schedule({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    if (failSchedule != null) throw failSchedule!;
    scheduled.add((at: at, title: title, body: body));
  }

  @override
  Future<void> cancel() async => cancels++;
}

class FakeRestAlerts implements RestAlerts {
  int vibrations = 0;

  @override
  Future<void> vibrate() async => vibrations++;
}

class MemoryRestTimerStore implements RestTimerStore {
  RestTimer? saved;
  int clears = 0;

  @override
  Future<RestTimer?> load() async => saved;

  @override
  Future<void> save(RestTimer timer) async => saved = timer;

  @override
  Future<void> clear() async {
    saved = null;
    clears++;
  }
}

/// Origen de datos del respaldo falso: devuelve las tablas que se le den.
class FakeBackupDataSource implements BackupDataSource {
  int version = 5;
  Map<String, List<BackupRow>> tables = {
    'exercise': [
      {'id': 'e1', 'name': 'Press'},
    ],
    'workout_set': [
      {'id': 's1', 'reps': 8},
      {'id': 's2', 'reps': 6},
    ],
  };

  /// Si se asigna, `dumpTables` lanza esto.
  Exception? failure;

  /// Si se asigna, `dumpTables` espera a que se complete (lectura lenta).
  Completer<void>? gate;
  int dumps = 0;

  @override
  Future<int> schemaVersion() async => version;

  @override
  Future<Map<String, List<BackupRow>>> dumpTables() async {
    dumps++;
    await gate?.future;
    if (failure != null) throw failure!;
    return tables;
  }
}

/// Almacén de respaldos en memoria: guarda lo que se escribe.
class MemoryBackupStore implements BackupStore {
  final files = <String, List<int>>{};
  String? lastName;

  @override
  Future<String> write(String fileName, List<int> bytes) async {
    files
      ..clear()
      ..[fileName] = bytes;
    lastName = fileName;
    return '/tmp/backups/$fileName';
  }
}
