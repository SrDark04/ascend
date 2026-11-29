// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/features/backup/backup_controller.dart';
import 'package:ascend/features/backup/backup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/golden.dart';

Widget screen({DateTime? last}) => SizedBox(
  height: 760,
  child: ProviderScope(
    overrides: [lastBackupAtProvider.overrideWith((ref) async => last)],
    child: const BackupScreen(),
  ),
);

void main() {
  goldenTest(
    'Respaldo de datos en claro y oscuro',
    fileName: 'backup_screen',
    pumpBeforeTest: (t) async {
      await t.pump();
      await t.pump();
    },
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios('sin respaldo', (_) => screen()),
        ...themedScenarios(
          'con respaldo',
          (_) => screen(last: DateTime(2026, 11, 28, 15, 30)),
        ),
      ],
    ),
  );
}
