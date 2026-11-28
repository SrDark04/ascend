import 'dart:typed_data';

import 'package:ascend/application/ports/rest_ports.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// [RestNotifier] con `flutter_local_notifications`.
///
/// El aviso se programa con una alarma del sistema (`zonedSchedule`), así
/// que suena aunque la app esté en segundo plano o la pantalla bloqueada.
/// Se usa `tz.UTC`: el instante es absoluto, no hace falta conocer la zona
/// horaria del teléfono.
class LocalNotificationsRestNotifier implements RestNotifier {
  new({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const channelId = 'rest_timer';
  static const notificationId = 4001;
  static const _icon = 'ic_stat_rest';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static final _vibration = Int64List.fromList([0, 400, 200, 400]);

  Future<void> _init() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
    );
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        'Descanso entre series',
        description: 'Avisa cuando termina el descanso entre series.',
        importance: Importance.high,
        vibrationPattern: _vibration,
      ),
    );
    _initialized = true;
  }

  @override
  Future<RestPermissions> permissions() async {
    await _init();
    final android = _android;
    final notifications = await android?.areNotificationsEnabled() ?? false;
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return RestPermissions(
      notifications: notifications
          ? PermissionState.granted
          : PermissionState.denied,
      exactAlarms: exact ? PermissionState.granted : PermissionState.denied,
    );
  }

  @override
  Future<PermissionState> requestNotifications() async {
    await _init();
    await _android?.requestNotificationsPermission();
    return (await permissions()).notifications;
  }

  @override
  Future<PermissionState> requestExactAlarms() async {
    await _init();
    // Abre los ajustes del sistema; el resultado real solo se conoce cuando
    // el usuario vuelve a la app (la pantalla vuelve a consultarlo).
    await _android?.requestExactAlarmsPermission();
    return (await permissions()).exactAlarms;
  }

  @override
  Future<void> schedule({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await _init();
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: notificationId,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(
        tz.UTC,
        at.millisecondsSinceEpoch,
      ),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Descanso entre series',
          channelDescription: 'Avisa cuando termina el descanso entre series.',
          importance: Importance.high,
          priority: Priority.high,
          icon: _icon,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          vibrationPattern: _vibration,
          timeoutAfter: const Duration(minutes: 2).inMilliseconds,
        ),
      ),
      // Sin permiso de alarmas exactas el aviso sigue llegando, pero el
      // sistema puede retrasarlo unos minutos.
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: notificationId);
  }
}

/// Vibración con la app abierta: tres golpes fuertes seguidos.
class HapticRestAlerts implements RestAlerts {
  const new();

  @override
  Future<void> vibrate() async {
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
  }
}
