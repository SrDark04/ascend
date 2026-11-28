import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/infrastructure/notifications/local_notifications_rest_notifier.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// Prueba el adaptador REAL con el plugin simulando solo el canal nativo de
/// Android: se comprueba qué le pide Ascend al sistema (modo exacto o no,
/// hora absoluta, canal, cancelación).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  late List<MethodCall> calls;
  late bool notificationsEnabled;
  late bool canScheduleExact;
  late LocalNotificationsRestNotifier notifier;

  Iterable<MethodCall> called(String method) =>
      calls.where((c) => c.method == method);

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    notificationsEnabled = true;
    canScheduleExact = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'initialize':
              return true;
            case 'areNotificationsEnabled':
              return notificationsEnabled;
            case 'canScheduleExactNotifications':
              return canScheduleExact;
            case 'requestNotificationsPermission':
              notificationsEnabled = true;
              return true;
            case 'requestExactAlarmsPermission':
              return canScheduleExact;
            default:
              return null;
          }
        });
    notifier = LocalNotificationsRestNotifier();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('permisos', () {
    test('refleja notificaciones y alarmas exactas', () async {
      notificationsEnabled = false;
      canScheduleExact = true;
      final p = await notifier.permissions();
      expect(p.notifications, PermissionState.denied);
      expect(p.exactAlarms, PermissionState.granted);
      expect(p.allGranted, isFalse);

      notificationsEnabled = true;
      canScheduleExact = false;
      final q = await notifier.permissions();
      expect(q.notifications, PermissionState.granted);
      expect(q.exactAlarms, PermissionState.denied);
    });

    test('todo concedido', () async {
      expect((await notifier.permissions()).allGranted, isTrue);
    });

    test('inicializa el plugin y crea el canal una sola vez', () async {
      await notifier.permissions();
      await notifier.permissions();
      await notifier.cancel();
      expect(called('initialize'), hasLength(1));
      final channels = called('createNotificationChannel').toList();
      expect(channels, hasLength(1));
      final args = (channels.single.arguments as Map).cast<String, Object?>();
      expect(args['id'], 'rest_timer');
      expect(args['name'], 'Descanso entre series');
      expect(args['importance'], Importance.high.value);
    });

    test(
      'pedir notificaciones llama al sistema y devuelve el estado',
      () async {
        notificationsEnabled = false;
        final state = await notifier.requestNotifications();
        expect(called('requestNotificationsPermission'), hasLength(1));
        expect(state, PermissionState.granted);
      },
    );

    test('pedir alarmas exactas abre los ajustes del sistema', () async {
      canScheduleExact = false;
      final state = await notifier.requestExactAlarms();
      expect(called('requestExactAlarmsPermission'), hasLength(1));
      // El resultado real se conoce al volver de Ajustes.
      expect(state, PermissionState.denied);
    });
  });

  group('programar el aviso', () {
    // El plugin rechaza avisos en el pasado: hora futura REAL, con
    // milisegundos a cero para poder comparar el texto ISO.
    final at = DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 5))
        .copyWith(millisecond: 0, microsecond: 0);

    Map<String, Object?> scheduledArgs() =>
        (called('zonedSchedule').single.arguments as Map)
            .cast<String, Object?>();

    test('con permiso de alarmas exactas usa el modo exacto', () async {
      await notifier.schedule(
        at: at,
        title: 'Descanso terminado',
        body: 'Toca la siguiente serie.',
      );
      final args = scheduledArgs();
      expect(args['id'], LocalNotificationsRestNotifier.notificationId);
      expect(args['title'], 'Descanso terminado');
      expect(args['body'], 'Toca la siguiente serie.');
      final specifics = (args['platformSpecifics']! as Map)
          .cast<String, Object?>();
      expect(specifics['scheduleMode'], 'exactAllowWhileIdle');
    });

    test(
      'sin permiso exacto degrada a inexacto (llega, quizá tarde)',
      () async {
        canScheduleExact = false;
        await notifier.schedule(at: at, title: 't', body: 'b');
        final specifics = (scheduledArgs()['platformSpecifics']! as Map)
            .cast<String, Object?>();
        expect(specifics['scheduleMode'], 'inexactAllowWhileIdle');
      },
    );

    test(
      'la hora es un instante absoluto (UTC), sin depender de la zona',
      () async {
        await notifier.schedule(at: at, title: 't', body: 'b');
        final args = scheduledArgs();
        expect(args['timeZoneName'], 'Etc/UTC');
        expect(args['scheduledDateTimeISO8601'], at.toIso8601String());
      },
    );

    test(
      'usa el canal de descanso con vibración, ícono propio y alta prioridad',
      () async {
        await notifier.schedule(at: at, title: 't', body: 'b');
        final specifics = (scheduledArgs()['platformSpecifics']! as Map)
            .cast<String, Object?>();
        expect(specifics['channelId'], 'rest_timer');
        expect(specifics['icon'], 'ic_stat_rest');
        expect(specifics['importance'], Importance.high.value);
        expect(specifics['priority'], Priority.high.value);
        expect(specifics['enableVibration'], isTrue);
        expect(specifics['category'], 'alarm');
        expect(
          specifics['timeoutAfter'],
          const Duration(minutes: 2).inMilliseconds,
        );
      },
    );

    test('reprogramar usa el mismo id: solo hay un aviso a la vez', () async {
      await notifier.schedule(at: at, title: 'a', body: 'a');
      await notifier.schedule(
        at: at.add(const Duration(seconds: 15)),
        title: 'b',
        body: 'b',
      );
      final ids = [
        for (final c in called('zonedSchedule')) (c.arguments as Map)['id'],
      ];
      expect(ids, [4001, 4001]);
    });

    test(
      'un aviso en el pasado lo rechaza el plugin (no se programa)',
      () async {
        await expectLater(
          notifier.schedule(
            at: DateTime.now().subtract(const Duration(minutes: 1)),
            title: 't',
            body: 'b',
          ),
          throwsA(anything),
        );
        expect(called('zonedSchedule'), isEmpty);
      },
    );

    test('cancelar quita el aviso con su id', () async {
      await notifier.cancel();
      final cancel = called('cancel').single.arguments as Map;
      expect(cancel['id'], LocalNotificationsRestNotifier.notificationId);
    });
  });
}
