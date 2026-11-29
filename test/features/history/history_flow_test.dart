import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/history/exercise_history_screen.dart';
import 'package:ascend/features/history/session_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_ascend_app.dart';
import '../../helpers/session_ui.dart';

const heavy = SetInput(type: SetType.working, weightKg: 100, reps: 5, rir: 2);
const warm = SetInput(type: SetType.warmup, weightKg: 40, reps: 10, rir: null);

/// Dos sesiones de noviembre y una de octubre. Devuelve los ids
/// (más reciente primero).
({String nov10, String nov3, String oct27}) seed(AppFakes f) {
  final oct27 = f.workout.seedFinished(
    startedAt: DateTime(2026, 10, 27, 18),
    duration: const Duration(minutes: 40),
    setsPerExercise: {idOf(row): 2},
  );
  final nov3 = f.workout.seedFinished(
    startedAt: DateTime(2026, 11, 3, 18),
    duration: const Duration(minutes: 52),
    setsPerExercise: {idOf(press): 3, idOf(row): 2},
    sessionRpe: 7,
    notes: 'Buen día',
  );
  final nov10 = f.workout.seedFinished(
    startedAt: DateTime(2026, 11, 9, 18),
    duration: const Duration(hours: 1, minutes: 5),
    setsPerExercise: {idOf(press): 3},
    customSets: {
      idOf(press): [warm, heavy, heavy],
    },
    sessionRpe: 8.5,
  );
  return (nov10: nov10, nov3: nov3, oct27: oct27);
}

Future<void> openHistory(WidgetTester t, AppFakes f, {double scale = 1}) async {
  phone(t);
  await t.pumpAscendApp(fakes: f, textScale: scale);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Historial'),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> openSession(WidgetTester t, String dateText) async {
  await t.tap(find.text(dateText));
  await t.pumpAndSettle();
  expect(find.byType(SessionDetailScreen), findsOneWidget);
}

void main() {
  group('lista de sesiones', () {
    testWidgets('sin sesiones muestra el estado vacío', (t) async {
      await openHistory(t, AppFakes());
      expect(find.text('SIN SESIONES'), findsOneWidget);
      expect(
        find.text('Tus entrenamientos terminados aparecerán aquí.'),
        findsOneWidget,
      );
    });

    testWidgets('agrupa por mes, la más reciente primero', (t) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);

      expect(find.text('NOVIEMBRE DE 2026'), findsOneWidget);
      expect(find.text('OCTUBRE DE 2026'), findsOneWidget);
      final nov9 = t.getTopLeft(find.text('lun, 9 nov')).dy;
      final nov3 = t.getTopLeft(find.text('mar, 3 nov')).dy;
      final oct27 = t.getTopLeft(find.text('mar, 27 oct')).dy;
      final novHeader = t.getTopLeft(find.text('NOVIEMBRE DE 2026')).dy;
      final octHeader = t.getTopLeft(find.text('OCTUBRE DE 2026')).dy;
      expect(novHeader, lessThan(nov9));
      expect(nov9, lessThan(nov3));
      expect(nov3, lessThan(octHeader));
      expect(octHeader, lessThan(oct27));
    });

    testWidgets(
      'cada tarjeta resume duración, ejercicios, series, volumen y esfuerzo',
      (t) async {
        final f = AppFakes();
        seed(f);
        await openHistory(t, f);

        expect(find.text('1 h 5 min'), findsOneWidget);
        expect(find.text('52 min'), findsOneWidget);
        expect(find.text('$press · $row'), findsOneWidget);
        // 3 series de 50 kg × 8 = 1.200 kg → «5 series · volumen · esfuerzo»
        expect(find.text('1 ejercicio · 3 series'), findsWidgets);
        expect(find.text('2 ejercicios · 5 series'), findsOneWidget);
        expect(find.text('Esfuerzo 7/10'), findsOneWidget);
        expect(find.text('Esfuerzo 8,5/10'), findsOneWidget);
        // Sin sRPE no hay etiqueta de esfuerzo.
        expect(find.textContaining('Esfuerzo'), findsNWidgets(2));
        // 100 × 5 × 2 = 1.000 (el calentamiento no cuenta)
        expect(find.text('Volumen 1.000 kg'), findsOneWidget);
        expect(find.text('Volumen 2.000 kg'), findsOneWidget);
      },
    );

    testWidgets('el volumen sigue la unidad elegida (lb)', (t) async {
      final f = AppFakes()..initialUnit = WeightUnit.lb;
      seed(f);
      await openHistory(t, f);
      expect(find.text('Volumen 2.204,6 lb'), findsOneWidget);
    });

    testWidgets('una sesión descartada desaparece de la lista', (t) async {
      final f = AppFakes();
      final ids = seed(f);
      await openHistory(t, f);
      expect(find.text('lun, 9 nov'), findsOneWidget);
      await f.workout.discardSession(ids.nov10);
      await t.pumpAndSettle();
      expect(find.text('lun, 9 nov'), findsNothing);
      expect(find.text('mar, 3 nov'), findsOneWidget);
    });
  });

  group('detalle de una sesión', () {
    testWidgets('totales, notas y series con tipo y mejor serie', (t) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'lun, 9 nov');

      expect(find.text('1 h 5 min'), findsOneWidget);
      expect(find.text('3'), findsNWidgets(2), reason: 'tile y n.º de serie');
      expect(find.text('8,5/10'), findsOneWidget);
      expect(find.text(press), findsOneWidget);
      expect(find.text('40 kg × 10'), findsOneWidget);
      expect(find.text('Calentamiento'), findsOneWidget);
      expect(find.text('100 kg × 5 · RIR 2'), findsNWidgets(2));
      expect(find.text('Mejor serie'), findsOneWidget);
      expect(find.textContaining('e1RM ≈'), findsOneWidget);
    });

    testWidgets('muestra las notas y «sin valorar» cuando falta el esfuerzo', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'mar, 3 nov');
      expect(find.text('Buen día'), findsOneWidget);
      expect(find.text('7/10'), findsOneWidget);

      await t.tap(find.byTooltip('Atrás'));
      await t.pumpAndSettle();
      await openSession(t, 'mar, 27 oct');
      expect(find.text('Sin valorar'), findsOneWidget);
      expect(find.text('NOTAS'), findsNothing);
    });

    testWidgets('el volumen se muestra en la unidad elegida', (t) async {
      final f = AppFakes()..initialUnit = WeightUnit.lb;
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'lun, 9 nov');
      expect(find.text('2.204,6 lb'), findsOneWidget);
      expect(
        find.text('88,2 lb × 10'),
        findsOneWidget,
        reason: 'calentamiento',
      );
    });

    testWidgets('«Repetir esta sesión» empieza una igual en Entrenar', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'mar, 3 nov');
      await t.scrollUntilVisible(
        find.text('Repetir esta sesión'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Repetir esta sesión'));
      await t.pumpAndSettle();

      final active = (await f.workout.watchActiveSession().first)!;
      expect(active.entries.map((e) => e.exerciseName), [press, row]);
      expect(find.text('Terminar sesión'), findsOneWidget);
    });

    testWidgets('no repite si ya hay una sesión en curso', (t) async {
      final f = AppFakes();
      seed(f);
      await f.workout.startSession(
        startedAt: f.clock.now(),
        localDate: LocalDate(2026, 11, 10),
      );
      await openHistory(t, f);
      await openSession(t, 'mar, 3 nov');
      await t.scrollUntilVisible(
        find.text('Repetir esta sesión'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Repetir esta sesión'));
      await t.pumpAndSettle();
      expect(
        find.text(
          'Ya tienes una sesión en curso. Termínala antes de repetir otra.',
        ),
        findsOneWidget,
      );
      expect(find.byType(SessionDetailScreen), findsOneWidget);
      expect((await f.workout.watchActiveSession().first)!.entries, isEmpty);
    });

    testWidgets('eliminar pide confirmación y la quita del historial', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'lun, 9 nov');

      await t.tap(find.byType(PopupMenuButton<void>));
      await t.pumpAndSettle();
      await t.tap(find.text('Eliminar sesión'));
      await t.pumpAndSettle();
      expect(find.text('¿Eliminar esta sesión?'), findsOneWidget);
      expect(
        find.textContaining('Se eliminará la sesión con sus 3 series.'),
        findsOneWidget,
      );
      await t.tap(find.text('Eliminar'));
      await t.pumpAndSettle();

      expect(find.byType(SessionDetailScreen), findsNothing);
      expect(find.text('Sesión eliminada'), findsOneWidget);
      expect(find.text('lun, 9 nov'), findsNothing);
      expect(find.text('mar, 3 nov'), findsOneWidget);
    });

    testWidgets('cancelar no elimina nada', (t) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'lun, 9 nov');
      await t.tap(find.byType(PopupMenuButton<void>));
      await t.pumpAndSettle();
      await t.tap(find.text('Eliminar sesión'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.byType(SessionDetailScreen), findsOneWidget);
      expect(
        await f.workout.watchRecentSessions(limit: null).first,
        hasLength(3),
      );
    });
  });

  group('por ejercicio', () {
    Future<void> openExercises(WidgetTester t) async {
      await t.tap(find.text('Ejercicios'));
      await t.pumpAndSettle();
    }

    testWidgets('lista los ejercicios entrenados con sesiones y última fecha', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openExercises(t);

      expect(find.text(press), findsOneWidget);
      expect(find.text(row), findsOneWidget);
      expect(find.text('2 sesiones · Último: lun, 9 nov'), findsOneWidget);
      expect(find.text('2 sesiones · Último: mar, 3 nov'), findsOneWidget);
    });

    testWidgets('sin historial, estado vacío', (t) async {
      await openHistory(t, AppFakes());
      await openExercises(t);
      expect(find.text('SIN EJERCICIOS ENTRENADOS'), findsOneWidget);
    });

    testWidgets('buscar sin importar tildes ni mayúsculas', (t) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openExercises(t);

      await t.enterText(find.byType(TextField), 'PRESS');
      await t.pumpAndSettle();
      expect(find.text(press), findsOneWidget);
      expect(find.text(row), findsNothing);

      await t.enterText(find.byType(TextField), 'zzz');
      await t.pumpAndSettle();
      expect(
        find.text('Ningún ejercicio coincide con la búsqueda.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'el historial del ejercicio muestra su mejor e1RM y cada sesión',
      (t) async {
        final f = AppFakes();
        seed(f);
        await openHistory(t, f);
        await openExercises(t);
        await t.tap(find.text(press));
        await t.pumpAndSettle();

        expect(find.byType(ExerciseHistoryScreen), findsOneWidget);
        expect(find.text('MEJOR E1RM'), findsOneWidget);
        expect(find.textContaining('121,7'), findsWidgets);
        expect(find.text('lun, 9 nov'), findsOneWidget);
        expect(find.text('mar, 3 nov'), findsOneWidget);
        expect(find.text('1.  40 kg × 10 · Calentamiento'), findsOneWidget);
        expect(find.text('2.  100 kg × 5 · RIR 2'), findsOneWidget);
      },
    );

    testWidgets('desde el historial del ejercicio se abre la sesión', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openExercises(t);
      await t.tap(find.text(press));
      await t.pumpAndSettle();
      await t.tap(find.text('mar, 3 nov'));
      await t.pumpAndSettle();
      expect(find.byType(SessionDetailScreen), findsOneWidget);
      expect(find.text('Buen día'), findsOneWidget);
    });

    testWidgets('desde el detalle de la sesión se llega al ejercicio', (
      t,
    ) async {
      final f = AppFakes();
      seed(f);
      await openHistory(t, f);
      await openSession(t, 'lun, 9 nov');
      await t.tap(find.text(press));
      await t.pumpAndSettle();
      expect(find.byType(ExerciseHistoryScreen), findsOneWidget);
      expect(find.text('2 sesiones'), findsNothing);
      expect(find.text('SESIONES'), findsWidgets);
    });

    testWidgets('sin e1RM posible muestra «Sin estimar»', (t) async {
      final f = AppFakes();
      f.workout.seedFinished(
        startedAt: DateTime(2026, 11, 3, 18),
        duration: const Duration(minutes: 30),
        setsPerExercise: {idOf(row): 1},
        customSets: {
          idOf(row): [
            const SetInput(
              type: SetType.working,
              weightKg: 20,
              reps: 15,
              rir: 0,
            ),
          ],
        },
      );
      await openHistory(t, f);
      await openExercises(t);
      await t.tap(find.text(row));
      await t.pumpAndSettle();
      expect(find.text('Sin estimar'), findsOneWidget);
    });
  });

  group('accesibilidad', () {
    testWidgets('lista: etiquetas, objetivos táctiles, contraste y 1.3×', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      final f = AppFakes();
      seed(f);
      await openHistory(t, f, scale: 1.3);
      expect(t.takeException(), isNull);

      expect(
        find.bySemanticsLabel(
          RegExp(r'Sesión del mar, 3 nov\. 2 ejercicios · 5 series\. '),
        ),
        findsOneWidget,
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));

      await t.tap(find.text('Ejercicios'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('detalle: etiquetas, objetivos táctiles, contraste y 1.3×', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      final f = AppFakes();
      seed(f);
      await openHistory(t, f, scale: 1.3);
      await openSession(t, 'mar, 3 nov');
      expect(t.takeException(), isNull);

      expect(
        find.bySemanticsLabel(RegExp('^Ver historial de $press')),
        findsOneWidget,
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
