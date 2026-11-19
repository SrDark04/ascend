import 'dart:async';

import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/features/exercises/exercise_library_screen.dart';
import 'package:ascend/features/workout/finish_session_sheet.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:ascend/ui/components/stamp_check_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/exercise_seed.dart';
import '../../helpers/fake_workout_repository.dart';
import '../../helpers/pump_ascend_app.dart';

const press = 'Press de banca con barra';
const row = 'Remo con barra';

String idOf(String name) =>
    loadRealSeed().exercises.firstWhere((e) => e.name == name).id;

/// Pantalla de teléfono alta (360 dp de ancho): las filas de serie son
/// grandes y en una pantalla corta habría que desplazarse en cada toque.
void phone(WidgetTester t, {double height = 1400}) {
  t.view.physicalSize = Size(360 * 3, height * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

Future<AppFakes> openTrain(
  WidgetTester t, {
  AppFakes? fakes,
  double textScale = 1,
  bool disableAnimations = true,
}) async {
  phone(t);
  final f = await t.pumpAscendApp(
    fakes: fakes,
    textScale: textScale,
    disableAnimations: disableAnimations,
  );
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Entrenar'),
    ),
  );
  await t.pumpAndSettle();
  return f;
}

Future<void> startEmpty(WidgetTester t) async {
  await t.tap(find.text('Empezar sesión vacía'));
  await t.pumpAndSettle();
}

/// Abre el selector y añade [names] a la sesión.
Future<void> addExercises(WidgetTester t, List<String> names) async {
  await t.tap(find.text('Añadir ejercicio'));
  await t.pumpAndSettle();
  expect(find.byType(ExerciseLibraryScreen), findsOneWidget);
  for (final name in names) {
    await t.enterText(find.byType(TextField), name);
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(of: find.byType(ListView), matching: find.text(name)),
    );
    await t.pumpAndSettle();
  }
  await t.tap(find.textContaining('Añadir ').last);
  await t.pumpAndSettle();
}

Future<void> tapCheck(WidgetTester t, {int index = 0}) async {
  await t.tap(find.byType(StampCheckButton).at(index));
  await t.pump();
}

Future<void> tapRir(WidgetTester t, String label, {int index = 0}) =>
    t.tap(find.widgetWithText(AscendChip, label).at(index));

void main() {
  testWidgets('sin sesión: se puede empezar vacía o repetir una anterior', (
    t,
  ) async {
    await openTrain(t);
    expect(find.text('Sin sesión en curso'.toUpperCase()), findsOneWidget);
    expect(find.text('Empezar sesión vacía'), findsOneWidget);
    expect(find.text('Repetir una anterior'), findsOneWidget);
  });

  testWidgets('empezar vacía: sesión en curso con cronómetro y acciones', (
    t,
  ) async {
    final f = await openTrain(t);
    await startEmpty(t);

    expect(find.text('SESIÓN VACÍA'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('Sin series'), findsOneWidget);
    expect(find.text('Añadir ejercicio'), findsOneWidget);
    expect(find.text('Terminar sesión'), findsOneWidget);
    expect(await f.workout.watchActiveSession().first, isNotNull);
  });

  testWidgets('añadir ejercicios con selección múltiple, en orden', (t) async {
    await openTrain(t);
    await startEmpty(t);
    await addExercises(t, [row, press]);

    expect(find.text(row), findsOneWidget);
    expect(find.text(press), findsOneWidget);
    expect(
      t.getTopLeft(find.text(row)).dy,
      lessThan(t.getTopLeft(find.text(press)).dy),
      reason: 'respeta el orden en que se eligieron',
    );
    // Cada ejercicio estrena su fila de serie pendiente.
    expect(find.text('Serie 1'), findsNWidgets(2));
  });

  testWidgets('el selector solo añade lo elegido y avisa cuántos', (t) async {
    await openTrain(t);
    await startEmpty(t);
    await t.tap(find.text('Añadir ejercicio'));
    await t.pumpAndSettle();
    expect(find.text('AÑADIR EJERCICIOS'), findsNothing); // título del AppBar
    expect(find.text('Elige ejercicios'), findsOneWidget);
    await t.enterText(find.byType(TextField), press);
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(of: find.byType(ListView), matching: find.text(press)),
    );
    await t.pumpAndSettle();
    expect(find.text('Añadir 1 ejercicio'), findsOneWidget);
    await t.tap(find.byTooltip('Atrás'));
    await t.pumpAndSettle();
    expect(find.text(press), findsNothing, reason: 'atrás no añade nada');
  });

  group('registrar series (✓)', () {
    testWidgets('guarda en kg, aparece completada y estrena fila nueva', (
      t,
    ) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);

      await t.tap(find.byTooltip('Aumentar Carga'));
      await t.pump();
      await tapRir(t, '2');
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();

      final saved = f.workout.setsOf(idOf(press)).single;
      expect(saved.weightKg, 2.5);
      expect(saved.reps, 8);
      expect(saved.rir, 2);
      expect(find.text('2,5 kg × 8'), findsOneWidget);
      expect(find.text('RIR 2'), findsOneWidget);
      expect(find.text('Serie 2'), findsOneWidget, reason: 'fila siguiente');
      // La siguiente serie copia la anterior para repetir sin reescribir.
      expect(find.text('2,5'), findsOneWidget);
      expect(find.text('1 serie'), findsOneWidget);
    });

    testWidgets('UI optimista: se ve completada antes de terminar de guardar', (
      t,
    ) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      f.workout.logGate = Completer<void>();

      await tapCheck(t);
      await t.pump();
      expect(f.workout.logSetCalls, 1);
      expect(
        f.workout.setsOf(idOf(press)),
        isEmpty,
        reason: 'la escritura aún no terminó',
      );
      expect(find.text('0 kg × 8'), findsOneWidget, reason: 'ya se ve hecha');

      f.workout.logGate!.complete();
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)), hasLength(1));
      expect(find.text('0 kg × 8'), findsOneWidget, reason: 'sin duplicados');
    });

    testWidgets('si la escritura falla, la fila vuelve y se avisa', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      f.workout.failNextLogSet = true;

      await tapCheck(t);
      await t.pumpAndSettle();

      expect(
        find.text('No se pudo guardar la serie. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(f.workout.setsOf(idOf(press)), isEmpty);
      expect(find.text('0 kg × 8'), findsNothing);
      expect(find.text('Serie 1'), findsOneWidget);
      expect(find.text('Serie 2'), findsNothing, reason: 'sin filas de más');
      expect(
        f.log.entries.any((e) => e.contains('No se pudo guardar una serie')),
        isTrue,
      );

      // Y se puede reintentar.
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)), hasLength(1));
    });

    testWidgets('elegir el mismo RIR otra vez lo quita', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapRir(t, '3');
      await t.pump();
      await tapRir(t, '3');
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)).single.rir, isNull);
    });

    testWidgets('«5+» se guarda como 5', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapRir(t, '5+');
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)).single.rir, 5);
      expect(find.text('RIR 5+'), findsOneWidget);
    });

    testWidgets('cambia el tipo de serie desde la hoja de opciones', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await t.tap(find.widgetWithText(AscendChip, 'Efectiva'));
      await t.pumpAndSettle();
      for (final name in [
        'Calentamiento',
        'Drop set',
        'Al fallo',
        'Back-off',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      await t.tap(find.text('Al fallo'));
      await t.pumpAndSettle();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)).single.type.code, 'failure');
      expect(
        find.text('Al fallo'),
        findsWidgets,
        reason: 'etiqueta en la fila',
      );
    });

    testWidgets('las repeticiones nunca bajan de 1', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      for (var i = 0; i < 12; i++) {
        await t.tap(find.byTooltip('Disminuir Repeticiones'));
        await t.pump();
      }
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)).single.reps, 1);
    });

    testWidgets('vibra al completar la serie', (t) async {
      final haptics = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments);
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      haptics.clear();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(haptics, contains('HapticFeedbackType.mediumImpact'));
    });

    testWidgets('el sello rojo se anima y termina', (t) async {
      await openTrain(t, disableAnimations: false);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(Animate), findsOneWidget);
      await t.pumpAndSettle(); // la animación es finita
      expect(find.text('0 kg × 8'), findsOneWidget);
    });

    testWidgets('con «reducir animaciones» no hay sello animado', (t) async {
      await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.byType(Animate), findsNothing);
    });
  });

  group('corregir series', () {
    Future<AppFakes> withOneSet(WidgetTester t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await t.tap(find.byTooltip('Aumentar Carga'));
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();
      return f;
    }

    testWidgets('tocar la serie la abre; ✓ guarda los cambios', (t) async {
      final f = await withOneSet(t);
      final id = f.workout.setsOf(idOf(press)).single.id;

      await t.tap(find.text('2,5 kg × 8'));
      await t.pumpAndSettle();
      expect(find.text('Editando la serie 1'), findsOneWidget);
      // Hasta tocar ✓, la BD no cambia.
      await t.tap(find.byTooltip('Aumentar Repeticiones').first);
      await t.pump();
      expect(f.workout.setsOf(idOf(press)).single.reps, 8);

      await tapCheck(t);
      await t.pumpAndSettle();
      final after = f.workout.setsOf(idOf(press)).single;
      expect(after.reps, 9);
      expect(after.id, id, reason: 'misma serie, misma posición');
      expect(find.text('2,5 kg × 9'), findsOneWidget);
      expect(find.text('Editando la serie 1'), findsNothing);
    });

    testWidgets('descartar cambios deja la serie como estaba', (t) async {
      final f = await withOneSet(t);
      await t.tap(find.text('2,5 kg × 8'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Aumentar Repeticiones').first);
      await t.pump();
      await t.tap(find.byTooltip('Descartar cambios'));
      await t.pumpAndSettle();
      expect(find.text('2,5 kg × 8'), findsOneWidget);
      expect(f.workout.setsOf(idOf(press)).single.reps, 8);
    });

    testWidgets('eliminar quita la serie', (t) async {
      final f = await withOneSet(t);
      await t.tap(find.text('2,5 kg × 8'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Eliminar serie'));
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)), isEmpty);
      expect(find.text('2,5 kg × 8'), findsNothing);
      expect(find.text('Sin series'), findsOneWidget);
    });
  });

  testWidgets('con libras: pasos de 5 lb y se guarda siempre en kg', (t) async {
    final f = await openTrain(t);
    await startEmpty(t);
    await addExercises(t, [press]);
    // Cambiar la unidad en Perfil y volver a la sesión.
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Perfil'),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Libras'));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Entrenar'),
      ),
    );
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('Aumentar Carga'));
    await t.pump();
    expect(find.text('lb'), findsWidgets);
    expect(find.text('5'), findsOneWidget);
    await tapCheck(t);
    await t.pumpAndSettle();

    final kg = f.workout.setsOf(idOf(press)).single.weightKg!;
    expect(kg, closeTo(5 * 0.45359237, 0.01), reason: '5 lb ≈ 2,27 kg');
    expect(find.text('5 lb × 8'), findsOneWidget);
  });

  group('ejercicios de la sesión', () {
    testWidgets('«Bajar» y «Subir» reordenan desde el menú', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press, row]);
      Future<List<String>> order() async => [
        for (final e in (await f.workout.watchActiveSession().first)!.entries)
          e.exerciseName,
      ];
      expect(await order(), [press, row]);

      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
      expect(find.text('Subir'), findsNothing, reason: 'ya es el primero');
      await t.tap(find.text('Bajar'));
      await t.pumpAndSettle();
      expect(await order(), [row, press]);

      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
      await t.tap(find.text('Subir'));
      await t.pumpAndSettle();
      expect(await order(), [press, row]);
    });

    testWidgets('quitar un ejercicio con series pide confirmación', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pumpAndSettle();

      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
      await t.tap(find.text('Quitar de la sesión'));
      await t.pumpAndSettle();
      expect(find.text('Se descartará 1 serie registrada.'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.text(press), findsOneWidget);

      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
      await t.tap(find.text('Quitar de la sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Quitar'));
      await t.pumpAndSettle();
      expect(find.text(press), findsNothing);
      expect(f.workout.setsOf(idOf(press)), isEmpty);
    });

    testWidgets('quitar un ejercicio sin series no pregunta', (t) async {
      await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await t.tap(find.byTooltip('Opciones de $press'));
      await t.pumpAndSettle();
      await t.tap(find.text('Quitar de la sesión'));
      await t.pumpAndSettle();
      expect(find.text(press), findsNothing);
      expect(find.text('¿Quitar el ejercicio?'), findsNothing);
    });
  });

  group('terminar la sesión', () {
    Future<AppFakes> withSet(WidgetTester t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pumpAndSettle();
      return f;
    }

    testWidgets('muestra la duración y pide sRPE 0–10 y notas', (t) async {
      final f = await withSet(t);
      f.clock.advance(const Duration(minutes: 52));
      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();

      expect(find.text('Duración: 52 min'), findsOneWidget);
      expect(find.byType(FinishSessionSheet), findsOneWidget);
      for (var i = 0; i <= 10; i++) {
        expect(
          find.descendant(
            of: find.byType(FinishSessionSheet),
            matching: find.widgetWithText(AscendChip, '$i'),
          ),
          findsOneWidget,
          reason: 'sRPE $i',
        );
      }
      // Sin elegir esfuerzo no se puede «Guardar sesión».
      final save = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Guardar sesión'),
      );
      expect(save.onPressed, isNull);

      await t.tap(
        find.descendant(
          of: find.byType(FinishSessionSheet),
          matching: find.widgetWithText(AscendChip, '7'),
        ),
      );
      await t.pump();
      await t.enterText(
        find.descendant(
          of: find.byType(FinishSessionSheet),
          matching: find.byType(TextField),
        ),
        '  Buen día  ',
      );
      await t.tap(find.text('Guardar sesión'));
      await t.pumpAndSettle();

      final saved = f.workout.last!;
      expect(saved.rpe, 7);
      expect(saved.notes, 'Buen día');
      expect(saved.endedAt, f.clock.now());
      expect(find.text('Sesión guardada · 52 min · 1 serie'), findsOneWidget);
      expect(find.text('Empezar sesión vacía'), findsOneWidget);
    });

    testWidgets('se puede guardar sin valorar el esfuerzo', (t) async {
      final f = await withSet(t);
      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar sin valorar el esfuerzo'));
      await t.pumpAndSettle();
      expect(f.workout.last!.rpe, isNull);
      expect(f.workout.last!.endedAt, isNotNull);
    });

    testWidgets('cerrar la hoja no termina la sesión', (t) async {
      final f = await withSet(t);
      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(f.workout.last!.endedAt, isNull);
      expect(find.text('Terminar sesión'), findsOneWidget);
    });

    testWidgets('sin ninguna serie ofrece descartar la sesión', (t) async {
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();
      expect(find.text('Sin series registradas'), findsOneWidget);
      await t.tap(find.text('Descartar'));
      await t.pumpAndSettle();
      expect(f.workout.last!.deleted, isTrue);
      expect(find.text('Empezar sesión vacía'), findsOneWidget);
    });

    testWidgets('«Descartar sesión» del menú pide confirmación', (t) async {
      final f = await withSet(t);
      await t.tap(find.byType(PopupMenuButton<void>));
      await t.pumpAndSettle();
      await t.tap(find.text('Descartar sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(f.workout.last!.deleted, isFalse);

      await t.tap(find.byType(PopupMenuButton<void>));
      await t.pumpAndSettle();
      await t.tap(find.text('Descartar sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Descartar'));
      await t.pumpAndSettle();
      expect(f.workout.last!.deleted, isTrue);
    });
  });

  group('recuperación y repetición', () {
    testWidgets('una sesión a medias reaparece en Hoy y en Entrenar (RNF-05)', (
      t,
    ) async {
      // «Antes del cierre forzado»: sesión con 2 series ya guardadas.
      final f = AppFakes();
      final sid = await f.workout.startSession(
        startedAt: f.clock.now().subtract(const Duration(minutes: 35)),
        localDate: f.clock.today(),
        exerciseIds: [idOf(press)],
      );
      for (final reps in [8, 6]) {
        await f.workout.logSet(
          LogSetCommandFor.of(sid, idOf(press), reps, f.clock.now()),
        );
      }

      // «Segunda ejecución»: la app abre en Hoy.
      phone(t);
      await t.pumpAscendApp(fakes: f);
      expect(find.text('SESIÓN EN CURSO'), findsOneWidget);
      expect(find.text('Tiempo 35:00 · 2 series'), findsOneWidget);

      await t.tap(find.text('Continuar sesión'));
      await t.pumpAndSettle();
      expect(find.text(press), findsOneWidget);
      expect(find.text('0 kg × 8'), findsOneWidget);
      expect(find.text('0 kg × 6'), findsOneWidget);
      expect(find.text('35:00'), findsOneWidget);
      expect(find.text('Serie 3'), findsOneWidget, reason: 'sigue donde iba');
    });

    testWidgets('Hoy empieza una sesión y lleva a Entrenar', (t) async {
      phone(t);
      final f = await t.pumpAscendApp();
      expect(
        find.text('Todavía no has empezado ninguna sesión.'),
        findsOneWidget,
      );
      await t.tap(find.text('Empezar sesión vacía'));
      await t.pumpAndSettle();
      expect(find.text('SESIÓN VACÍA'), findsOneWidget);
      expect(await f.workout.watchActiveSession().first, isNotNull);
    });

    testWidgets('repetir una anterior trae los mismos ejercicios', (t) async {
      final f = AppFakes();
      f.workout.seedFinished(
        startedAt: DateTime(2026, 11, 12, 18),
        duration: const Duration(minutes: 55),
        setsPerExercise: {idOf(row): 4, idOf(press): 3},
      );
      phone(t);
      await t.pumpAscendApp(fakes: f);

      await t.tap(find.text('Repetir una anterior'));
      await t.pumpAndSettle();
      expect(find.text('REPETIR UNA SESIÓN'), findsOneWidget);
      expect(find.textContaining('2 ejercicios · 7 series'), findsOneWidget);
      await t.tap(find.textContaining('2 ejercicios · 7 series'));
      await t.pumpAndSettle();

      expect(find.text(row), findsOneWidget);
      expect(find.text(press), findsOneWidget);
      expect(find.text('Sin series'), findsOneWidget, reason: 'series vacías');
      expect(
        t.getTopLeft(find.text(row)).dy,
        lessThan(t.getTopLeft(find.text(press)).dy),
      );
    });

    testWidgets('sin sesiones anteriores lo explica', (t) async {
      phone(t);
      await t.pumpAscendApp();
      await t.tap(find.text('Repetir una anterior'));
      await t.pumpAndSettle();
      expect(
        find.text('Todavía no tienes sesiones terminadas para repetir.'),
        findsOneWidget,
      );
    });
  });

  group('accesibilidad', () {
    testWidgets('objetivos táctiles, etiquetas y contraste', (t) async {
      final handle = t.ensureSemantics();
      final f = await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press, row]);
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(f.workout.setsOf(idOf(press)), hasLength(1));

      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      expect(find.bySemanticsLabel(RegExp('Completar la serie')), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp('Serie 1, Efectiva: 0 kg por 8')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('el botón ✓ mide 56 dp', (t) async {
      await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(
        t.getSize(find.byType(StampCheckButton).first),
        const Size(56, 56),
      );
    });

    testWidgets('sin desbordes con letra 1.3× en 360 dp', (t) async {
      final f = AppFakes();
      final sid = await f.workout.startSession(
        startedAt: f.clock.now(),
        localDate: f.clock.today(),
        exerciseIds: [idOf(press), idOf(row)],
      );
      await f.workout.logSet(
        LogSetCommandFor.of(sid, idOf(press), 8, f.clock.now()),
      );
      await openTrain(t, fakes: f, textScale: 1.3);
      expect(t.takeException(), isNull);
      await t.tap(find.text('Terminar sesión'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
