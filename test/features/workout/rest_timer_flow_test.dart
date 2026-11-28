import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_ascend_app.dart';
import '../../helpers/session_ui.dart';

/// Sesión con un ejercicio y la primera serie lista para completar.
Future<AppFakes> sessionWithOneExercise(
  WidgetTester t, {
  AppFakes? fakes,
}) async {
  final f = fakes ?? AppFakes()
    // Sin la hoja de justificación de permisos (tiene sus propias pruebas).
    ..settings.restPrompted = true;
  await openTrain(t, fakes: f);
  await startEmpty(t);
  await addExercises(t, [press]);
  return f;
}

/// Avanza el reloj de la sesión y asienta la pantalla (el tick llega al
/// proveedor en un fotograma y se refleja en el siguiente).
Future<void> tick(WidgetTester t, AppFakes f, Duration d) async {
  f.advanceAndTick(d);
  await t.pumpAndSettle();
}

void main() {
  group('arranca solo al completar una serie', () {
    testWidgets('90 s por defecto, con barra y botones', (t) async {
      final f = await sessionWithOneExercise(t);
      expect(find.text('Saltar'), findsNothing, reason: 'aún no hay descanso');

      await tapCheck(t);
      await t.pumpAndSettle();

      expect(find.text('01:30'), findsOneWidget);
      expect(find.text('DESCANSO · PRESS DE BANCA CON BARRA'), findsOneWidget);
      expect(find.text('−15 s'), findsOneWidget);
      expect(find.text('+15 s'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);
      // Y se programó el aviso para el segundo exacto.
      expect(f.restNotifier.scheduled, hasLength(1));
      expect(
        f.restNotifier.scheduled.single.at,
        f.clock.now().add(const Duration(seconds: 90)),
      );
      expect(f.restStore.saved, isNotNull);
    });

    testWidgets('la cuenta atrás avanza con el reloj', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();

      await tick(t, f, const Duration(seconds: 10));
      expect(find.text('01:20'), findsOneWidget);
      await tick(t, f, const Duration(seconds: 65));
      expect(find.text('00:15'), findsOneWidget);
    });

    testWidgets('una serie nueva reinicia el descanso', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await tick(t, f, const Duration(seconds: 40));
      expect(find.text('00:50'), findsOneWidget);

      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('01:30'), findsOneWidget);
      expect(f.restNotifier.scheduled, hasLength(2));
    });

    testWidgets('corregir una serie guardada no lo reinicia', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await tick(t, f, const Duration(seconds: 30));
      await t.tap(find.text('0 kg × 8'));
      await t.pumpAndSettle();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('01:00'), findsOneWidget);
    });
  });

  group('+15 s / −15 s / saltar', () {
    testWidgets('+15 s alarga y reprograma el aviso', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await t.tap(find.text('+15 s'));
      await t.pumpAndSettle();
      expect(find.text('01:45'), findsOneWidget);
      expect(f.restNotifier.scheduled, hasLength(2));
      expect(
        f.restNotifier.scheduled.last.at,
        f.clock.now().add(const Duration(seconds: 105)),
      );
    });

    testWidgets('−15 s acorta y reprograma el aviso', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await t.tap(find.text('−15 s'));
      await t.pumpAndSettle();
      expect(find.text('01:15'), findsOneWidget);
      expect(
        f.restNotifier.scheduled.last.at,
        f.clock.now().add(const Duration(seconds: 75)),
      );
    });

    testWidgets('restar más de lo que queda lo termina', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await tick(t, f, const Duration(seconds: 80)); // quedan 10 s
      await t.tap(find.text('−15 s'));
      await t.pumpAndSettle();
      expect(find.text('¡Descanso terminado!'), findsOneWidget);
      expect(f.restAlerts.vibrations, 0, reason: 'lo terminó el usuario');
      expect(f.restNotifier.cancels, 1);
    });

    testWidgets('«Saltar» oculta la barra y cancela el aviso', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await t.tap(find.text('Saltar'));
      await t.pumpAndSettle();
      expect(find.text('01:30'), findsNothing);
      expect(find.text('Saltar'), findsNothing);
      expect(f.restNotifier.cancels, 1);
      expect(f.restStore.saved, isNull);
    });
  });

  group('al terminar', () {
    testWidgets('avisa, vibra y se cierra con «Cerrar»', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();

      await tick(t, f, const Duration(seconds: 90));
      await t.pump();

      expect(find.text('¡Descanso terminado!'), findsOneWidget);
      expect(
        find.text('Toca la siguiente serie de Press de banca con barra.'),
        findsOneWidget,
      );
      expect(f.restAlerts.vibrations, 1);
      expect(find.text('−15 s'), findsNothing, reason: 'ya no se ajusta');

      await t.tap(find.text('Cerrar'));
      await t.pumpAndSettle();
      expect(find.text('¡Descanso terminado!'), findsNothing);
    });

    testWidgets('si la app estaba en segundo plano no vuelve a vibrar', (
      t,
    ) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      await tick(t, f, const Duration(minutes: 4)); // despierta tarde
      expect(find.text('¡Descanso terminado!'), findsOneWidget);
      expect(f.restAlerts.vibrations, 0);
    });

    testWidgets('terminar la sesión cierra el descanso', (t) async {
      final f = await sessionWithOneExercise(t);
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('01:30'), findsOneWidget);

      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar sin valorar el esfuerzo'));
      await t.pumpAndSettle();
      expect(find.text('01:30'), findsNothing);
      expect(f.restNotifier.cancels, greaterThan(0));
    });
  });

  group('descanso por ejercicio', () {
    Future<void> openRestMenu(WidgetTester t) async {
      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
    }

    testWidgets('el menú muestra el descanso actual (90 s por defecto)', (
      t,
    ) async {
      await sessionWithOneExercise(t);
      await openRestMenu(t);
      expect(find.text('Descanso: 1:30 min'), findsOneWidget);
    });

    testWidgets('se configura y la siguiente serie lo usa', (t) async {
      final f = await sessionWithOneExercise(t);
      await openRestMenu(t);
      await t.tap(find.text('Descanso: 1:30 min'));
      await t.pumpAndSettle();
      expect(find.text('DESCANSO DE PRESS DE BANCA CON BARRA'), findsOneWidget);

      // 90 s → 120 s (dos pasos de 15 s)
      await t.tap(find.byTooltip('Aumentar Segundos'));
      await t.pump();
      await t.tap(find.byTooltip('Aumentar Segundos'));
      await t.pump();
      expect(find.text('2 min'), findsOneWidget);
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();

      await openRestMenu(t);
      expect(find.text('Descanso: 2 min'), findsOneWidget);
      await t.tapAt(const Offset(5, 5)); // cierra el menú
      await t.pumpAndSettle();

      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('02:00'), findsOneWidget);
      expect(
        f.restNotifier.scheduled.single.at,
        f.clock.now().add(const Duration(minutes: 2)),
      );
    });

    testWidgets('«volver al predeterminado» restablece 90 s', (t) async {
      await sessionWithOneExercise(t);
      await openRestMenu(t);
      await t.tap(find.text('Descanso: 1:30 min'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Aumentar Segundos'));
      await t.pump();
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      await openRestMenu(t);
      expect(find.text('Descanso: 1:45 min'), findsOneWidget);
      await t.tap(find.text('Descanso: 1:45 min'));
      await t.pumpAndSettle();
      await t.tap(find.text('Volver al predeterminado (1:30 min)'));
      await t.pumpAndSettle();
      await openRestMenu(t);
      expect(find.text('Descanso: 1:30 min'), findsOneWidget);
    });

    testWidgets('el rango del selector va de 15 a 600 s', (t) async {
      await sessionWithOneExercise(t);
      await openRestMenu(t);
      await t.tap(find.text('Descanso: 1:30 min'));
      await t.pumpAndSettle();
      for (var i = 0; i < 40; i++) {
        await t.tap(find.byTooltip('Disminuir Segundos'));
        await t.pump();
      }
      expect(find.text('15 s'), findsWidgets);
      for (var i = 0; i < 60; i++) {
        await t.tap(find.byTooltip('Aumentar Segundos'));
        await t.pump();
      }
      expect(find.text('10 min'), findsOneWidget);
    });
  });

  group('recuperación', () {
    testWidgets('un descanso en marcha reaparece al reabrir la app', (t) async {
      final f = AppFakes()..settings.restPrompted = true;
      await f.workout.startSession(
        startedAt: f.clock.now().subtract(const Duration(minutes: 10)),
        localDate: f.clock.today(),
        exerciseIds: [idOf(press)],
      );
      f.initialRest = RestTimer.start(
        exerciseId: idOf(press),
        exerciseName: press,
        now: f.clock.now().subtract(const Duration(seconds: 30)),
      );
      await openTrain(t, fakes: f);
      expect(find.text('01:00'), findsOneWidget);
      expect(find.text('DESCANSO · PRESS DE BANCA CON BARRA'), findsOneWidget);
    });
  });

  group('sin permiso de avisos', () {
    testWidgets('lo avisa con ícono y texto, y se puede arreglar', (t) async {
      final f = AppFakes()
        ..settings.restPrompted = true
        ..restNotifier.current = const RestPermissions(
          notifications: PermissionState.denied,
          exactAlarms: PermissionState.granted,
        );
      await sessionWithOneExercise(t, fakes: f);
      await tapCheck(t);
      await t.pumpAndSettle();

      expect(
        find.text('Sin permiso de avisos: no sonará con la pantalla apagada.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber), findsWidgets);
      // El descanso funciona igualmente.
      expect(find.text('01:30'), findsOneWidget);

      await t.tap(find.text('Permitir'));
      await t.pumpAndSettle();
      expect(find.text('AVISOS DE DESCANSO'), findsOneWidget);
      await t.tap(find.text('Permitir').last);
      await t.pumpAndSettle();
      expect(f.restNotifier.notificationRequests, 1);
      await t.tap(find.text('Ahora no'));
      await t.pumpAndSettle();
      expect(
        find.text('Sin permiso de avisos: no sonará con la pantalla apagada.'),
        findsNothing,
        reason: 'ya está concedido',
      );
    });
  });

  group('accesibilidad', () {
    testWidgets('etiquetas, objetivos táctiles, contraste y 1.3×', (t) async {
      final handle = t.ensureSemantics();
      final f = AppFakes()..settings.restPrompted = true;
      await openTrain(t, fakes: f, textScale: 1.3);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      expect(
        find.bySemanticsLabel('Descanso de $press: quedan 01:30'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Sumar 15 segundos'), findsOneWidget);
      expect(find.bySemanticsLabel('Restar 15 segundos'), findsOneWidget);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));

      await tick(t, f, const Duration(seconds: 90));
      expect(t.takeException(), isNull);
      handle.dispose();
    });
  });
}
