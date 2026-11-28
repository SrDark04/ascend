import 'package:ascend/application/ports/rest_ports.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_ascend_app.dart';
import '../../helpers/session_ui.dart';

const none = RestPermissions(
  notifications: PermissionState.denied,
  exactAlarms: PermissionState.denied,
);

AppFakes withPermissions(RestPermissions p, {bool prompted = false}) =>
    AppFakes()
      ..settings.restPrompted = prompted
      ..restNotifier.current = p;

/// Empieza una sesión y completa la primera serie (arranca el descanso).
Future<void> completeFirstSet(WidgetTester t, AppFakes f) async {
  await openTrain(t, fakes: f);
  await startEmpty(t);
  await addExercises(t, [press]);
  await tapCheck(t);
  await t.pumpAndSettle();
}

Future<void> openRestAlertsScreen(WidgetTester t, AppFakes f) async {
  phone(t);
  await t.pumpAscendApp(fakes: f);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Perfil'),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Avisos de descanso'));
  await t.pumpAndSettle();
}

void main() {
  group('justificación la primera vez (§9)', () {
    testWidgets('aparece al primer descanso sin permisos y explica el porqué', (
      t,
    ) async {
      final f = withPermissions(none);
      await completeFirstSet(t, f);

      expect(find.text('AVISOS DE DESCANSO'), findsOneWidget);
      expect(find.textContaining('necesita dos permisos'), findsOneWidget);
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.text('Alarmas exactas'), findsOneWidget);
      expect(
        find.textContaining('incluso con la pantalla bloqueada'),
        findsOneWidget,
      );
      expect(
        find.textContaining('puede retrasarse unos minutos'),
        findsOneWidget,
      );
      expect(find.text('Sin permiso'), findsNWidgets(2));
      expect(find.textContaining('no envía nada a internet'), findsOneWidget);
      expect(find.textContaining('Aplicaciones → Ascend'), findsOneWidget);
    });

    testWidgets('se muestra una sola vez', (t) async {
      final f = withPermissions(none);
      await completeFirstSet(t, f);
      expect(f.settings.restPrompted, isTrue);
      await t.tap(find.text('Ahora no'));
      await t.pumpAndSettle();
      expect(find.text('AVISOS DE DESCANSO'), findsNothing);

      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('AVISOS DE DESCANSO'), findsNothing);
    });

    testWidgets('«Ahora no» no impide usar el temporizador', (t) async {
      final f = withPermissions(none);
      await completeFirstSet(t, f);
      await t.tap(find.text('Ahora no'));
      await t.pumpAndSettle();
      expect(find.text('01:30'), findsOneWidget);
      expect(f.restNotifier.notificationRequests, 0);
    });

    testWidgets('con todo concedido no aparece', (t) async {
      final f = withPermissions(
        const RestPermissions(
          notifications: PermissionState.granted,
          exactAlarms: PermissionState.granted,
        ),
      );
      await completeFirstSet(t, f);
      expect(find.text('AVISOS DE DESCANSO'), findsNothing);
      expect(f.settings.restPrompted, isTrue);
    });

    testWidgets('corregir una serie no la vuelve a mostrar', (t) async {
      final f = withPermissions(none, prompted: true);
      await completeFirstSet(t, f);
      await t.tap(find.text('0 kg × 8'));
      await t.pumpAndSettle();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('AVISOS DE DESCANSO'), findsNothing);
    });
  });

  group('panel de permisos', () {
    testWidgets('«Permitir» pide las notificaciones y cambia el estado', (
      t,
    ) async {
      final f = withPermissions(none);
      await openRestAlertsScreen(t, f);

      expect(find.text('Sin permiso'), findsNWidgets(2));
      await t.tap(find.text('Permitir').first);
      await t.pumpAndSettle();
      expect(f.restNotifier.notificationRequests, 1);
      expect(f.restNotifier.exactRequests, 0);
      expect(find.text('Permitido'), findsOneWidget);
      expect(find.text('Sin permiso'), findsOneWidget);
    });

    testWidgets('si el sistema lo deniega, sigue «Sin permiso»', (t) async {
      final f = withPermissions(none)
        ..restNotifier.notificationsAnswer = PermissionState.denied;
      await openRestAlertsScreen(t, f);
      await t.tap(find.text('Permitir').first);
      await t.pumpAndSettle();
      expect(f.restNotifier.notificationRequests, 1);
      expect(find.text('Sin permiso'), findsNWidgets(2));
      expect(find.textContaining('Aplicaciones → Ascend'), findsOneWidget);
    });

    testWidgets('alarmas exactas: abre los ajustes del sistema', (t) async {
      final f = withPermissions(none)
        ..restNotifier.exactAnswer = PermissionState.denied;
      await openRestAlertsScreen(t, f);
      await t.tap(find.text('Permitir').last);
      await t.pumpAndSettle();
      expect(f.restNotifier.exactRequests, 1);
      expect(f.restNotifier.notificationRequests, 0);
    });

    testWidgets('al volver de los ajustes vuelve a consultar el estado', (
      t,
    ) async {
      final f = withPermissions(none);
      await openRestAlertsScreen(t, f);
      expect(find.text('Sin permiso'), findsNWidgets(2));

      // El usuario concede «alarmas exactas» en Ajustes y vuelve a la app.
      f.restNotifier.current = const RestPermissions(
        notifications: PermissionState.denied,
        exactAlarms: PermissionState.granted,
      );
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('Permitido'), findsOneWidget);
      expect(find.text('Sin permiso'), findsOneWidget);
    });

    testWidgets('con todo concedido no ofrece botones ni avisos', (t) async {
      final f = withPermissions(
        const RestPermissions(
          notifications: PermissionState.granted,
          exactAlarms: PermissionState.granted,
        ),
      );
      await openRestAlertsScreen(t, f);
      expect(find.text('Permitido'), findsNWidgets(2));
      expect(find.text('Permitir'), findsNothing);
      expect(find.textContaining('Aplicaciones → Ascend'), findsNothing);
      expect(find.textContaining('no envía nada a internet'), findsOneWidget);
    });
  });

  group('pantalla «Avisos de descanso» (Perfil)', () {
    testWidgets('«Probar el aviso» programa uno a 5 s', (t) async {
      final f = withPermissions(none);
      await openRestAlertsScreen(t, f);
      await t.tap(find.text('Probar el aviso (5 s)'));
      await t.pumpAndSettle();

      final n = f.restNotifier.scheduled.single;
      expect(n.at, f.clock.now().add(const Duration(seconds: 5)));
      expect(n.title, 'Aviso de prueba');
      expect(
        find.text('Aviso programado. Bloquea la pantalla y espera 5 segundos.'),
        findsOneWidget,
      );
    });

    testWidgets('accesible: estado en texto, etiquetas y 1.3×', (t) async {
      final handle = t.ensureSemantics();
      final f = withPermissions(none);
      t.view.physicalSize = const Size(360 * 3, 1000 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpAscendApp(fakes: f, textScale: 1.3);
      await t.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Perfil'),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Avisos de descanso'));
      await t.pumpAndSettle();

      expect(t.takeException(), isNull);
      expect(
        find.bySemanticsLabel('Notificaciones: Sin permiso'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Permitir Notificaciones'), findsOneWidget);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('en Perfil aparece la entrada «Avisos de descanso»', (t) async {
      phone(t);
      await t.pumpAscendApp();
      await t.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Perfil'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Avisos de descanso'), findsOneWidget);
      expect(find.text('Notificaciones y alarmas exactas'), findsOneWidget);
    });
  });
}
