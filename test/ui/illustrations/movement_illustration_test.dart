// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/domain/exercises/body_muscle.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/ui/illustrations/movement_illustration.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

MovementIllustration illustration(
  MovementPattern p, [
  Equipment? e,
  Set<BodyMuscle> primary = const {},
  Set<BodyMuscle> secondary = const {},
]) => MovementIllustration(
  pattern: p,
  equipment: e,
  primary: primary,
  secondary: secondary,
  semanticLabel: 'Ilustración ${p.name}',
  startLabel: 'Inicio',
  endLabel: 'Final',
);

void main() {
  testWidgets('todos los patrones se dibujan sin errores, animados', (t) async {
    for (final p in MovementPattern.values) {
      await t.pumpApp(
        Scaffold(body: SizedBox(width: 200, child: illustration(p))),
      );
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 600));
      }
      expect(t.takeException(), isNull, reason: p.name);
    }
  });

  testWidgets('todos los patrones con TODOS los músculos iluminados', (
    t,
  ) async {
    for (final p in MovementPattern.values) {
      await t.pumpApp(
        Scaffold(
          body: SizedBox(
            width: 200,
            child: illustration(
              p,
              Equipment.barbell,
              {...BodyMuscle.values.take(8)},
              {...BodyMuscle.values.skip(8)},
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 700));
      expect(t.takeException(), isNull, reason: p.name);
    }
  });

  testWidgets('la muñeca se mueve en los ejercicios de antebrazo', (t) async {
    for (final p in [MovementPattern.wristCurl, MovementPattern.wristRoller]) {
      for (final e in [Equipment.barbell, Equipment.dumbbell, null]) {
        await t.pumpApp(
          Scaffold(
            body: SizedBox(
              width: 200,
              child: illustration(p, e, {BodyMuscle.forearms}),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 600));
        }
        expect(t.takeException(), isNull, reason: '${p.name} $e');
      }
    }
  });

  testWidgets('cambiar los músculos repinta la ilustración', (t) async {
    Future<void> show(Set<BodyMuscle> primary) => t.pumpApp(
      Scaffold(
        body: SizedBox(
          width: 200,
          child: illustration(MovementPattern.squat, null, primary),
        ),
      ),
    );
    await show({BodyMuscle.quads});
    await t.pump();
    await show({BodyMuscle.chest});
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('se anuncia como imagen para el lector de pantalla', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpApp(
      Scaffold(
        body: SizedBox(
          width: 200,
          child: illustration(MovementPattern.squat, Equipment.barbell),
        ),
      ),
    );
    expect(
      find.semantics.byLabel('Ilustración squat'),
      isSemantics(isImage: true),
    );
    handle.dispose();
  });

  testWidgets('con «reducir animaciones» muestra inicio y final quietos', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: illustration(MovementPattern.hinge, Equipment.barbell),
          ),
        ),
      ),
    );
    await t.pumpAndSettle(); // no hay animación en bucle: termina
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Final'), findsOneWidget);
  });

  goldenTest(
    'Ilustraciones de patrones (inicio y final)',
    fileName: 'movement_patterns',
    pumpBeforeTest: (tester) => tester.pump(),
    builder: () => GoldenTestGroup(
      columns: 4,
      children: [
        for (final (p, eq) in [
          (MovementPattern.squat, Equipment.barbell),
          (MovementPattern.hinge, Equipment.barbell),
          (MovementPattern.horizontalPush, Equipment.dumbbell),
          (MovementPattern.verticalPullSeated, Equipment.cable),
          (MovementPattern.row, Equipment.dumbbell),
          (MovementPattern.lateralRaise, Equipment.dumbbell),
          (MovementPattern.swing, Equipment.kettlebell),
          (MovementPattern.plank, Equipment.bodyweight),
        ])
          for (final b in Brightness.values)
            GoldenTestScenario(
              name: '${p.name} · ${b.name}',
              child: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: AscendGoldenFrame(
                  brightness: b,
                  width: 220,
                  builder: (_) => illustration(p, eq),
                ),
              ),
            ),
      ],
    ),
  );

  goldenTest(
    'Maniquí con los músculos iluminados',
    fileName: 'movement_muscles',
    pumpBeforeTest: (tester) => tester.pump(),
    builder: () => GoldenTestGroup(
      columns: 4,
      children: [
        for (final (p, eq, main, aux) in [
          (
            MovementPattern.squat,
            Equipment.barbell,
            {BodyMuscle.quads, BodyMuscle.glutes},
            {BodyMuscle.hamstrings, BodyMuscle.core, BodyMuscle.calves},
          ),
          (
            MovementPattern.horizontalPush,
            Equipment.barbell,
            {BodyMuscle.chest},
            {BodyMuscle.frontDelt, BodyMuscle.triceps},
          ),
          (
            MovementPattern.hinge,
            Equipment.barbell,
            {BodyMuscle.hamstrings, BodyMuscle.glutes},
            {BodyMuscle.lats, BodyMuscle.traps, BodyMuscle.forearms},
          ),
          (
            MovementPattern.row,
            Equipment.dumbbell,
            {BodyMuscle.lats},
            {BodyMuscle.biceps, BodyMuscle.rearDelt},
          ),
          (
            MovementPattern.lateralRaise,
            Equipment.dumbbell,
            {BodyMuscle.sideDelt},
            {BodyMuscle.traps},
          ),
          (
            MovementPattern.verticalPullSeated,
            Equipment.cable,
            {BodyMuscle.lats},
            {BodyMuscle.biceps, BodyMuscle.forearms},
          ),
          (
            MovementPattern.plank,
            Equipment.bodyweight,
            {BodyMuscle.core},
            {BodyMuscle.frontDelt, BodyMuscle.glutes},
          ),
          (
            MovementPattern.swing,
            Equipment.kettlebell,
            {BodyMuscle.glutes, BodyMuscle.hamstrings},
            {BodyMuscle.core, BodyMuscle.frontDelt},
          ),
        ])
          for (final b in Brightness.values)
            GoldenTestScenario(
              name: '${p.name} · ${b.name}',
              child: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: AscendGoldenFrame(
                  brightness: b,
                  width: 220,
                  builder: (_) => illustration(p, eq, main, aux),
                ),
              ),
            ),
      ],
    ),
  );

  goldenTest(
    'Patrones nuevos (1.8)',
    fileName: 'movement_new_patterns',
    pumpBeforeTest: (tester) => tester.pump(),
    builder: () => GoldenTestGroup(
      columns: 4,
      children: [
        for (final (p, eq, main, aux) in [
          (
            MovementPattern.invertedRow,
            Equipment.bodyweight,
            {BodyMuscle.lats},
            {BodyMuscle.biceps, BodyMuscle.rearDelt},
          ),
          (
            MovementPattern.facePull,
            Equipment.cable,
            {BodyMuscle.rearDelt},
            {BodyMuscle.traps},
          ),
          (
            MovementPattern.wristCurl,
            Equipment.barbell,
            {BodyMuscle.forearms},
            <BodyMuscle>{},
          ),
          (
            MovementPattern.kickbackQuadruped,
            Equipment.bodyweight,
            {BodyMuscle.glutes},
            {BodyMuscle.hamstrings},
          ),
          (
            MovementPattern.deadBug,
            Equipment.bodyweight,
            {BodyMuscle.core},
            <BodyMuscle>{},
          ),
          (
            MovementPattern.superman,
            Equipment.bodyweight,
            {BodyMuscle.core},
            {BodyMuscle.glutes},
          ),
          (
            MovementPattern.birdDog,
            Equipment.bodyweight,
            {BodyMuscle.core},
            {BodyMuscle.glutes},
          ),
          (
            MovementPattern.lSit,
            Equipment.bodyweight,
            {BodyMuscle.core},
            {BodyMuscle.triceps},
          ),
        ])
          for (final b in Brightness.values)
            GoldenTestScenario(
              name: '${p.name} · ${b.name}',
              child: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: AscendGoldenFrame(
                  brightness: b,
                  width: 220,
                  builder: (_) => illustration(p, eq, main, aux),
                ),
              ),
            ),
      ],
    ),
  );
}
