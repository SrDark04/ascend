import 'package:ascend/domain/workout/rest_timer.dart';

/// Estado de un permiso de Android.
enum PermissionState { granted, denied }

/// Permisos que usa el aviso del temporizador de descanso (§9).
final class RestPermissions {
  const new({required this.notifications, required this.exactAlarms});

  /// `POST_NOTIFICATIONS` (Android 13+): mostrar el aviso.
  final PermissionState notifications;

  /// `SCHEDULE_EXACT_ALARM` (Android 12+): que suene en el segundo exacto
  /// con la pantalla bloqueada.
  final PermissionState exactAlarms;

  bool get allGranted =>
      notifications == PermissionState.granted &&
      exactAlarms == PermissionState.granted;
}

/// Aviso local de fin de descanso: funciona con la app en segundo plano y
/// con la pantalla bloqueada porque lo programa el sistema, no la app.
abstract interface class RestNotifier {
  Future<RestPermissions> permissions();

  /// Muestra el diálogo del sistema para las notificaciones.
  Future<PermissionState> requestNotifications();

  /// Abre la pantalla de ajustes de «alarmas y recordatorios».
  Future<PermissionState> requestExactAlarms();

  /// Programa (o reprograma) el aviso para [at]. Solo hay uno a la vez.
  Future<void> schedule({
    required DateTime at,
    required String title,
    required String body,
  });

  Future<void> cancel();
}

/// Vibración con la app en primer plano al terminar el descanso.
abstract interface class RestAlerts {
  Future<void> vibrate();
}

/// Guarda el descanso en marcha para recuperarlo si la app se cierra.
abstract interface class RestTimerStore {
  Future<RestTimer?> load();
  Future<void> save(RestTimer timer);
  Future<void> clear();
}
