import 'package:ascend/features/exercises/exercise_library_screen.dart';
import 'package:ascend/ui/components/ascend_chip.dart';
import 'package:ascend/ui/components/stamp_check_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'exercise_seed.dart';
import 'pump_ascend_app.dart';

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
