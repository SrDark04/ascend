import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_ascend_app.dart';
import '../../helpers/session_ui.dart';

/// Sesión anterior con 3 series de press (50×8@2, 52,5×6@1, 55×5@0).
const history = [
  SetInput(type: SetType.working, weightKg: 50, reps: 8, rir: 2),
  SetInput(type: SetType.working, weightKg: 52.5, reps: 6, rir: 1),
  SetInput(type: SetType.working, weightKg: 55, reps: 5, rir: 0),
];

AppFakes withHistory({Map<String, List<SetInput>>? sets}) {
  final f = AppFakes();
  f.workout.seedFinished(
    startedAt: DateTime(2026, 11, 12, 18),
    duration: const Duration(minutes: 50),
    setsPerExercise: {idOf(press): history.length},
    customSets: sets ?? {idOf(press): history},
  );
  return f;
}

void main() {
  group('valores «fantasma»', () {
    testWidgets('la fila muestra en gris lo de la misma serie anterior', (
      t,
    ) async {
      await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);

      expect(find.text('Anterior: 50 kg × 8 · RIR 2'), findsOneWidget);
    });

    testWidgets('un toque acepta carga, repeticiones y RIR', (t) async {
      final f = await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);

      await t.tap(find.text('Anterior: 50 kg × 8 · RIR 2'));
      await t.pump();
      // Los controles ya llevan esos valores…
      expect(find.text('50'), findsOneWidget);
      expect(
        t.widget<AscendChip>(find.widgetWithText(AscendChip, '2')).selected,
        isTrue,
      );
      // …y el fantasma desaparece porque ya está aceptado.
      expect(find.textContaining('Anterior: 50 kg'), findsNothing);

      await tapCheck(t);
      await t.pumpAndSettle();
      final saved = f.workout.setsOf(idOf(press)).single;
      expect((saved.weightKg, saved.reps, saved.rir), (50.0, 8, 2.0));
    });

    testWidgets('cada serie compara con la suya, no con la última', (t) async {
      await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);

      await t.tap(find.text('Anterior: 50 kg × 8 · RIR 2'));
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();
      expect(find.text('Serie 2'), findsOneWidget);
      expect(find.text('Anterior: 52,5 kg × 6 · RIR 1'), findsOneWidget);
    });

    testWidgets('si entonces hubo menos series, no hay fantasma', (t) async {
      final f = await openTrain(
        t,
        fakes: withHistory(
          sets: {
            idOf(press): [history.first],
          },
        ),
      );
      await startEmpty(t);
      await addExercises(t, [press]);
      await t.tap(find.text('Anterior: 50 kg × 8 · RIR 2'));
      await t.pump();
      await tapCheck(t);
      await t.pumpAndSettle();

      expect(f.workout.setsOf(idOf(press)), hasLength(1));
      expect(find.text('Serie 2'), findsOneWidget);
      expect(find.textContaining('Anterior:'), findsNothing);
    });

    testWidgets('sin historial no hay fantasma ni mejor serie', (t) async {
      await openTrain(t);
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(find.textContaining('Anterior:'), findsNothing);
      expect(find.textContaining('Mejor serie anterior'), findsNothing);
      expect(find.textContaining('e1RM'), findsNothing);
    });

    testWidgets('al corregir una serie guardada no se ofrece el fantasma', (
      t,
    ) async {
      await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);
      await tapCheck(t);
      await t.pumpAndSettle();
      await t.tap(find.text('0 kg × 8'));
      await t.pumpAndSettle();
      expect(find.text('Editando la serie 1'), findsOneWidget);
      expect(find.text('Anterior: 50 kg × 8 · RIR 2'), findsNothing);
    });

    testWidgets('es de la sesión terminada más reciente de ese ejercicio', (
      t,
    ) async {
      final f = withHistory();
      // Una sesión más reciente sin press: no debe taparla.
      f.workout.seedFinished(
        startedAt: DateTime(2026, 11, 15, 18),
        duration: const Duration(minutes: 40),
        setsPerExercise: {idOf(row): 3},
      );
      await openTrain(t, fakes: f);
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(find.text('Anterior: 50 kg × 8 · RIR 2'), findsOneWidget);
    });

    testWidgets('con libras muestra el fantasma en lb', (t) async {
      await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);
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
      // 50 kg ≈ 110,2 lb
      expect(find.text('Anterior: 110,2 lb × 8 · RIR 2'), findsOneWidget);
    });

    testWidgets('accesible: etiqueta clara y objetivo de 48 dp', (t) async {
      final handle = t.ensureSemantics();
      await openTrain(t, fakes: withHistory());
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(
        find.bySemanticsLabel(
          'Usar los valores de la sesión anterior: 50 kg × 8 · RIR 2',
        ),
        findsOneWidget,
      );
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('mejor serie anterior y e1RM', () {
    testWidgets('junto al ejercicio: mejor serie y e1RM estimado', (t) async {
      await openTrain(
        t,
        fakes: withHistory(
          sets: {
            idOf(press): [
              const SetInput(
                type: SetType.working,
                weightKg: 100,
                reps: 5,
                rir: 2,
              ),
              const SetInput(
                type: SetType.working,
                weightKg: 60,
                reps: 10,
                rir: null,
              ),
            ],
          },
        ),
      );
      await startEmpty(t);
      await addExercises(t, [press]);

      expect(
        find.text('Mejor serie anterior (12 nov): 100 kg × 5 · RIR 2'),
        findsOneWidget,
      );
      // Ejemplo del documento: 100 kg × 5 a RIR 2 ≈ 121,7 kg.
      expect(find.text('e1RM ≈ 121,7 kg'), findsOneWidget);
    });

    testWidgets('el e1RM se muestra en la unidad elegida', (t) async {
      await openTrain(
        t,
        fakes: withHistory(
          sets: {
            idOf(press): [
              const SetInput(
                type: SetType.working,
                weightKg: 100,
                reps: 5,
                rir: 2,
              ),
            ],
          },
        ),
      );
      await startEmpty(t);
      await addExercises(t, [press]);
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
      // 121,67 kg ≈ 268,2 lb
      expect(find.text('e1RM ≈ 268,2 lb'), findsOneWidget);
    });

    testWidgets('con más de 10 repeticiones no se estima el e1RM', (t) async {
      await openTrain(
        t,
        fakes: withHistory(
          sets: {
            idOf(press): [
              const SetInput(
                type: SetType.working,
                weightKg: 30,
                reps: 15,
                rir: null,
              ),
            ],
          },
        ),
      );
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(
        find.text('Mejor serie anterior (12 nov): 30 kg × 15'),
        findsOneWidget,
      );
      expect(find.textContaining('e1RM'), findsNothing);
    });

    testWidgets('los calentamientos no cuentan como mejor serie', (t) async {
      await openTrain(
        t,
        fakes: withHistory(
          sets: {
            idOf(press): [
              const SetInput(
                type: SetType.warmup,
                weightKg: 140,
                reps: 3,
                rir: null,
              ),
              const SetInput(
                type: SetType.working,
                weightKg: 60,
                reps: 8,
                rir: 2,
              ),
            ],
          },
        ),
      );
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(
        find.text('Mejor serie anterior (12 nov): 60 kg × 8 · RIR 2'),
        findsOneWidget,
      );
    });

    testWidgets('1.3× en 360 dp sin desbordes y accesible', (t) async {
      final handle = t.ensureSemantics();
      await openTrain(t, fakes: withHistory(), textScale: 1.3);
      await startEmpty(t);
      await addExercises(t, [press]);
      expect(t.takeException(), isNull);
      expect(
        find.bySemanticsLabel(RegExp('1RM estimado, aproximadamente')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
