import 'dart:async';

import 'package:ascend/domain/backup/backup_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_ascend_app.dart';
import '../../helpers/session_ui.dart';

Future<void> openBackup(
  WidgetTester t, {
  AppFakes? fakes,
  double scale = 1,
}) async {
  phone(t);
  final f = await t.pumpAscendApp(fakes: fakes, textScale: scale);
  await t.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Perfil'),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Respaldo de datos'));
  await t.pumpAndSettle();
  expect(f, isNotNull);
}

void main() {
  testWidgets('Perfil ofrece «Respaldo de datos»', (t) async {
    phone(t);
    await t.pumpAscendApp();
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Perfil'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Respaldo de datos'), findsOneWidget);
    expect(
      find.text('Exporta tus entrenamientos a un archivo'),
      findsOneWidget,
    );
  });

  testWidgets('explica qué es, qué incluye y la privacidad', (t) async {
    await openBackup(t);
    expect(
      find.textContaining('Ascend guarda todo solo en este teléfono'),
      findsOneWidget,
    );
    expect(find.text('QUÉ INCLUYE'), findsOneWidget);
    expect(find.text('PRIVACIDAD'), findsOneWidget);
    expect(find.textContaining('no está cifrado'), findsOneWidget);
    expect(
      find.textContaining('antes de instalar una nueva versión'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Restaurar desde el archivo llegará'),
      findsOneWidget,
    );
    expect(find.text('Exportar respaldo'), findsOneWidget);
    expect(find.text('Aún no has generado ningún respaldo.'), findsOneWidget);
  });

  testWidgets('exportar: genera el archivo, lo comparte y lo anota', (t) async {
    final f = AppFakes();
    await openBackup(t, fakes: f);
    await t.tap(find.text('Exportar respaldo'));
    await t.pumpAndSettle();

    // Archivo real con el contenido de las tablas.
    expect(f.backupStore.lastName, 'ascend-backup-2026-11-10.ascend');
    final file = BackupFile.decode(f.backupStore.files.values.single);
    expect(file.rowCount, 3);
    expect(file.appVersion, startsWith('0.2.0+'));

    // Se abre la hoja de compartir con ese archivo.
    expect(f.sharer.shared, ['/tmp/backups/ascend-backup-2026-11-10.ascend']);

    // Aviso y «último respaldo».
    expect(find.text('Respaldo listo · 3 registros · 1 KB'), findsOneWidget);
    expect(
      find.text('Último respaldo generado: mar, 10 nov · 18:00'),
      findsOneWidget,
    );
    expect(find.text('Aún no has generado ningún respaldo.'), findsNothing);
    expect(f.settings.lastBackupAt, isNotNull);
  });

  testWidgets('muestra el último respaldo ya guardado', (t) async {
    final f = AppFakes()
      ..settings.lastBackupAt = DateTime.utc(2026, 11, 1, 9, 5);
    await openBackup(t, fakes: f);
    expect(
      find.textContaining('Último respaldo generado: dom, 1 nov'),
      findsOneWidget,
    );
  });

  testWidgets('si falla, avisa y no comparte ni anota nada', (t) async {
    final f = AppFakes();
    f.backupSource.failure = Exception('BD ocupada');
    await openBackup(t, fakes: f);
    await t.tap(find.text('Exportar respaldo'));
    await t.pumpAndSettle();

    expect(
      find.text('No se pudo generar el respaldo. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(f.sharer.shared, isEmpty);
    expect(f.backupStore.files, isEmpty);
    expect(f.settings.lastBackupAt, isNull);
    expect(
      f.log.entries.any((e) => e.contains('Exportar respaldo falló')),
      isTrue,
    );
    expect(
      find.text('Exportar respaldo'),
      findsOneWidget,
      reason: 'se puede reintentar',
    );
  });

  testWidgets('mientras genera, el botón está deshabilitado', (t) async {
    final f = AppFakes();
    f.backupSource.gate = Completer<void>();
    await openBackup(t, fakes: f);
    await t.tap(find.text('Exportar respaldo'));
    await t.pump();

    expect(find.text('Generando respaldo…'), findsOneWidget);
    await t.tap(find.text('Generando respaldo…'), warnIfMissed: false);
    await t.pump();
    expect(f.backupSource.dumps, 1, reason: 'no se lanza dos veces');

    f.backupSource.gate!.complete();
    await t.pumpAndSettle();
    expect(find.text('Exportar respaldo'), findsOneWidget);
    expect(f.sharer.shared, hasLength(1));
  });

  testWidgets('dos respaldos seguidos: el segundo sustituye al primero', (
    t,
  ) async {
    final f = AppFakes();
    await openBackup(t, fakes: f);
    await t.tap(find.text('Exportar respaldo'));
    await t.pumpAndSettle();
    f.clock.advance(const Duration(minutes: 5));
    await t.tap(find.text('Exportar respaldo'));
    await t.pumpAndSettle();
    expect(f.backupStore.files, hasLength(1));
    expect(f.sharer.shared, hasLength(2));
    expect(
      find.text('Último respaldo generado: mar, 10 nov · 18:05'),
      findsOneWidget,
    );
  });

  testWidgets('accesible: etiquetas, objetivos táctiles, contraste y 1.3×', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await openBackup(t, scale: 1.3);
    expect(t.takeException(), isNull);
    expect(find.bySemanticsLabel('Exportar respaldo'), findsOneWidget);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
