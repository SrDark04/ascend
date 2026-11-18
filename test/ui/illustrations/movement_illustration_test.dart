// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/ui/illustrations/movement_illustration.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/golden.dart';
import '../../helpers/pump_app.dart';

MovementIllustration illustration(MovementPattern p, [Equipment? e]) =>
    MovementIllustration(
      pattern: p,
      equipment: e,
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
}
