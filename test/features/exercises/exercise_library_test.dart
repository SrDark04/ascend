import 'package:ascend/domain/exercises/body_muscle.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/features/exercises/exercise_form_screen.dart';
import 'package:ascend/features/exercises/exercise_library_screen.dart';
import 'package:ascend/ui/illustrations/movement_illustration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/exercise_seed.dart';
import '../../helpers/pump_ascend_app.dart';

final int seedCount = loadRealSeed().exercises.length;

Future<AppFakes> openLibrary(WidgetTester t, {double textScale = 1}) async {
  final f = await t.pumpAscendApp(textScale: textScale);
  await t.tap(find.text('Entrenar'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Biblioteca de ejercicios'));
  await t.pumpAndSettle();
  expect(find.byType(ExerciseLibraryScreen), findsOneWidget);
  return f;
}

/// Lista desplazable del formulario (la biblioteca sigue debajo en la pila).
final Finder formScroll = find
    .descendant(
      of: find.byType(ExerciseFormScreen),
      matching: find.byType(Scrollable),
    )
    .first;

/// Desplaza hasta [target] y lo deja entero en pantalla: si solo asoma por
/// el borde, el toque caería sobre la barra de navegación.
Future<void> scrollTo(
  WidgetTester t,
  Finder target, {
  double delta = 300,
}) async {
  await t.scrollUntilVisible(target, delta, scrollable: formScroll);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
}

/// Opción dentro de la hoja de filtros abierta (la lista también muestra
/// etiquetas con los mismos textos).
Finder sheetOption(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

/// Toca «Listo» en la hoja de filtros (puede quedar bajo el borde).
Future<void> applySheet(WidgetTester t) async {
  await t.ensureVisible(find.text('Listo'));
  await t.pumpAndSettle();
  await t.tap(find.text('Listo'));
  await t.pumpAndSettle();
}

Future<void> search(WidgetTester t, String text) async {
  await t.enterText(find.byType(TextField), text);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('carga el seed y muestra todos los ejercicios', (t) async {
    await openLibrary(t);
    expect(find.text('$seedCount ejercicios'), findsOneWidget);
  });

  testWidgets('busca sin tildes ni mayúsculas', (t) async {
    await openLibrary(t);
    await search(t, 'PRESS frances barra z');
    expect(find.text('1 ejercicio'), findsOneWidget);
    expect(find.text('Press francés con barra Z'), findsOneWidget);

    await search(t, 'zzzz');
    expect(find.text('SIN RESULTADOS'), findsOneWidget);
  });

  testWidgets('filtra por músculo principal y por equipo', (t) async {
    final seed = loadRealSeed();
    final calves = seed.muscles.firstWhere((m) => m.name == 'Gemelos').id;
    final expected = seed.exercises
        .where((e) => e.primaryMuscleIds.contains(calves))
        .length;

    await openLibrary(t);
    await t.tap(find.text('Músculo'));
    await t.pumpAndSettle();
    await t.tap(sheetOption('Gemelos'));
    await applySheet(t);
    expect(find.text('Músculo (1)'), findsOneWidget);
    expect(find.text('$expected ejercicios'), findsOneWidget);

    await t.tap(find.text('Equipo'));
    await t.pumpAndSettle();
    await t.tap(sheetOption('Mancuernas'));
    await applySheet(t);
    final withDumbbell = seed.exercises
        .where(
          (e) =>
              e.primaryMuscleIds.contains(calves) &&
              e.equipment == Equipment.dumbbell,
        )
        .length;
    expect(withDumbbell, greaterThan(0));
    expect(
      find.text(withDumbbell == 1 ? '1 ejercicio' : '$withDumbbell ejercicios'),
      findsOneWidget,
    );

    await t.ensureVisible(find.text('Limpiar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Limpiar'));
    await t.pumpAndSettle();
    expect(find.text('$seedCount ejercicios'), findsOneWidget);
  });

  testWidgets('crea un ejercicio propio con validación', (t) async {
    await openLibrary(t);
    await t.tap(find.byTooltip('Nuevo ejercicio'));
    await t.pumpAndSettle();
    expect(find.byType(ExerciseFormScreen), findsOneWidget);

    // Guardar vacío muestra los errores, sin crear nada.
    await scrollTo(t, find.text('Guardar'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    await scrollTo(
      t,
      find.text('Escribe un nombre de al menos 2 caracteres.'),
      delta: -300,
    );
    expect(find.text('Elige al menos un músculo principal.'), findsOneWidget);

    await t.enterText(
      find.widgetWithText(TextField, 'Nombre'),
      'Extensión Tate',
    );
    await t.tap(find.text('Tríceps').first);
    await scrollTo(t, find.text('Mancuernas'));
    await t.tap(find.text('Mancuernas'));
    await scrollTo(t, find.text('Aislamiento'));
    await t.tap(find.text('Aislamiento'));
    await scrollTo(t, find.text('Guardar'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    expect(find.byType(ExerciseLibraryScreen), findsOneWidget);
    expect(find.text('${seedCount + 1} ejercicios'), findsOneWidget);
    await search(t, 'tate');
    expect(find.text('Extensión Tate'), findsOneWidget);
    expect(find.textContaining('Propio'), findsOneWidget);
  });

  testWidgets('no permite repetir el nombre de un ejercicio', (t) async {
    await openLibrary(t);
    await t.tap(find.byTooltip('Nuevo ejercicio'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Nombre'),
      'remo con BARRA',
    );
    await t.tap(find.text('Espalda dorsal').first);
    await scrollTo(t, find.text('Barra Z'));
    await t.tap(find.text('Barra').first);
    await scrollTo(t, find.text('Compuesto'));
    await t.tap(find.text('Compuesto'));
    await scrollTo(t, find.text('Guardar'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.byType(ExerciseFormScreen), findsOneWidget);
    await scrollTo(
      t,
      find.text('Ya existe un ejercicio con ese nombre.'),
      delta: -300,
    );
  });

  testWidgets('un ejercicio del seed se oculta y se puede recuperar', (
    t,
  ) async {
    await openLibrary(t);
    await search(t, 'press de banca con barra');
    await t.tap(find.text('Press de banca con barra'));
    await t.pumpAndSettle();
    await scrollTo(t, find.textContaining('no se puede editar'));

    await scrollTo(t, find.text('Ocultar de la biblioteca'));
    await t.tap(find.text('Ocultar de la biblioteca'));
    await t.pumpAndSettle();
    expect(find.byType(ExerciseLibraryScreen), findsOneWidget);
    expect(find.text('Press de banca con barra'), findsNothing);

    await t.tap(find.text('Ocultos'));
    await t.pumpAndSettle();
    expect(find.text('Press de banca con barra'), findsOneWidget);
    expect(find.textContaining('Oculto'), findsWidgets);
  });

  testWidgets('cambiar de pestaña con la hoja de filtros abierta no falla', (
    t,
  ) async {
    // Regresión: la hoja leía `ref` en su builder y fallaba al
    // reconstruirse con la biblioteca ya desactivada.
    await openLibrary(t);
    await t.tap(find.text('Músculo'));
    await t.pumpAndSettle();
    await t.tap(sheetOption('Pecho'));
    await t.pump();
    // Cerrar la hoja sin aplicar y cambiar de pestaña.
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await t.tap(find.text('Perfil'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.text('Entrenar'));
    await t.pumpAndSettle();
    expect(find.text('Músculo'), findsOneWidget, reason: 'sin filtro aplicado');
  });

  testWidgets('la ficha muestra ilustración y guía de técnica', (t) async {
    await openLibrary(t);
    await search(t, 'press de banca con barra');
    await t.tap(find.text('Press de banca con barra'));
    await t.pumpAndSettle();

    expect(find.byType(MovementIllustration), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget, reason: 'animación reducida');
    expect(find.text('CÓMO HACERLO'), findsOneWidget);
    for (final section in ['Preparación', 'Ejecución', 'Claves']) {
      await scrollTo(t, find.text(section));
    }
    await scrollTo(t, find.text('Errores comunes'));
    await scrollTo(t, find.textContaining('Orientativo'));
    expect(find.text('Guía en preparación'), findsNothing);
  });

  testWidgets('la ilustración ilumina los músculos y los describe', (t) async {
    final handle = t.ensureSemantics();
    await openLibrary(t);
    await search(t, 'press de banca con barra');
    await t.tap(find.text('Press de banca con barra'));
    await t.pumpAndSettle();

    final illustration = t.widget<MovementIllustration>(
      find.byType(MovementIllustration),
    );
    expect(illustration.primary, {BodyMuscle.chest});
    expect(illustration.secondary, {BodyMuscle.frontDelt, BodyMuscle.triceps});
    // Leyenda visible (no depende solo del color) y descripción completa.
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Secundario'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'Ilustración del movimiento.*Músculos principales: Pecho\. '
          'Secundarios: .*Deltoide anterior.*',
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('sin guía escrita muestra «Guía en preparación»', (t) async {
    final guides = loadRealGuides();
    final seed = loadRealSeed();
    final withoutGuide = seed.exercises.firstWhere(
      (e) => guides.guideFor(e.id) == null,
    );
    await openLibrary(t);
    await search(t, withoutGuide.name);
    // El nombre también está en el buscador: se toca la fila de la lista.
    await t.tap(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text(withoutGuide.name),
      ),
    );
    await t.pumpAndSettle();
    await scrollTo(t, find.text('Guía en preparación'));
    await scrollTo(t, find.textContaining('Orientativo'));
  });

  testWidgets('las notas de técnica de un ejercicio propio se guardan', (
    t,
  ) async {
    await openLibrary(t);
    await t.tap(find.byTooltip('Nuevo ejercicio'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Nombre'), 'Mi remo');
    await t.tap(find.text('Espalda dorsal').first);
    await scrollTo(t, find.text('Mancuernas'));
    await t.tap(find.text('Mancuernas'));
    await scrollTo(t, find.text('Compuesto'));
    await t.tap(find.text('Compuesto'));
    await scrollTo(t, find.text('Notas de técnica (opcional)'));
    await t.enterText(
      find.widgetWithText(TextField, 'Notas de técnica (opcional)'),
      'Pecho apoyado, codos a 45°.',
    );
    await scrollTo(t, find.text('Guardar'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    await search(t, 'mi remo');
    await t.tap(find.text('Mi remo'));
    await t.pumpAndSettle();
    await scrollTo(t, find.text('Pecho apoyado, codos a 45°.'));
  });

  testWidgets('accesible y sin desbordes a 1.3×', (t) async {
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final handle = t.ensureSemantics();
    await openLibrary(t, textScale: 1.3);
    expect(t.takeException(), isNull);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));

    await t.tap(find.byTooltip('Nuevo ejercicio'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    handle.dispose();
  });
}
