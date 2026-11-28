import 'dart:async';
import 'dart:io';

import 'package:ascend/app/app.dart';
import 'package:ascend/app/app_config.dart';
import 'package:ascend/app/app_version.dart';
import 'package:ascend/app/error_handlers.dart';
import 'package:ascend/app/licenses.dart';
import 'package:ascend/app/providers.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/settings/theme_preference.dart';
import 'package:ascend/features/exercises/exercise_providers.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:ascend/infrastructure/db/database_key.dart';
import 'package:ascend/infrastructure/db/open_database.dart';
import 'package:ascend/infrastructure/logging/rotating_file_log.dart';
import 'package:ascend/infrastructure/preferences/shared_prefs_rest_timer_store.dart';
import 'package:ascend/infrastructure/preferences/shared_prefs_settings_repository.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Arranque común a todos los flavors: registro local, captura de errores,
/// BD cifrada, ajustes guardados y `ProviderScope`.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  const clock = SystemClock();
  final supportDir = await getApplicationSupportDirectory();
  final log = RotatingFileLog(
    directory: Directory('${supportDir.path}/logs'),
    clock: clock,
    echoToConsole: kDebugMode,
  );
  installErrorHandlers(log);
  log.info('Arranque ${config.flavor.name} $appVersion+$appBuildNumber');

  // Descanso que seguía en marcha cuando la app se cerró (si ya terminó, el
  // aviso programado ya sonó y se descarta).
  final restStore = SharedPrefsRestTimerStore();
  var restTimer = await restStore.load().catchError((Object _) => null);
  if (restTimer != null && restTimer.hasEnded(clock.now())) {
    await restStore.clear();
    restTimer = null;
  }

  final database = AppDatabase(_lazyEncryptedDatabase(config, supportDir, log));

  final settings = SharedPrefsSettingsRepository();
  var theme = ThemePreference.system;
  var unit = WeightUnit.kg;
  try {
    theme = await settings.loadThemePreference();
    unit = await settings.loadWeightUnit();
  } on Exception catch (e, s) {
    // Si el almacenamiento falla, se arranca con los valores por defecto.
    log.warning('No se pudieron leer los ajustes', e, s);
  }

  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(clock),
      appDatabaseProvider.overrideWithValue(database),
      appLogProvider.overrideWithValue(log),
      logStoreProvider.overrideWithValue(log),
      settingsRepositoryProvider.overrideWithValue(settings),
      initialThemePreferenceProvider.overrideWithValue(theme),
      initialWeightUnitProvider.overrideWithValue(unit),
      initialRestTimerProvider.overrideWithValue(restTimer),
    ],
  );

  // Biblioteca de ejercicios: el seed es idempotente y se aplica en
  // segundo plano; la pantalla de biblioteca espera a que termine.
  unawaited(
    container.read(exerciseSeedProvider.future).catchError((Object _) {}),
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const AscendApp()),
  );
}

/// La BD se abre en la primera consulta, en un isolate de fondo, para no
/// retrasar el primer frame. Archivo distinto por flavor (§5.5.4).
QueryExecutor _lazyEncryptedDatabase(
  AppConfig config,
  Directory supportDir,
  RotatingFileLog log,
) {
  return LazyDatabase(() async {
    final file = File('${supportDir.path}/${config.databaseName}');
    try {
      final key = await obtainDatabaseKey(
        store: SecureStorageDatabaseKeyStore(
          storageKey: 'ascend.db_key.${config.databaseName}',
        ),
        databaseExists: file.existsSync(),
      );
      return openEncryptedDatabase(file, key);
    } on Object catch (e, s) {
      log.error('No se pudo abrir la base de datos', e, s);
      rethrow;
    }
  });
}
