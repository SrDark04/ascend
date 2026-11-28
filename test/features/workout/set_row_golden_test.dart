// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/workout/session_controller.dart';
import 'package:ascend/features/workout/set_row.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/ui/components/stamp_check_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/golden.dart';

/// Sin BD: las filas solo necesitan el estado de edición.
Widget scoped(Widget child) => ProviderScope(
  overrides: [activeSessionProvider.overrideWith((ref) => Stream.value(null))],
  child: child,
);

void main() {
  goldenTest(
    'Botón ✓ de 56 dp en claro y oscuro',
    fileName: 'stamp_check_button',
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios(
          'activo',
          (_) => Align(
            alignment: Alignment.centerLeft,
            child: StampCheckButton(onPressed: () {}, semanticLabel: 'ok'),
          ),
          width: 120,
        ),
        ...themedScenarios(
          'deshabilitado',
          (_) => const Align(
            alignment: Alignment.centerLeft,
            child: StampCheckButton(onPressed: null, semanticLabel: 'ok'),
          ),
          width: 120,
        ),
      ],
    ),
  );

  goldenTest(
    'Series completadas en claro y oscuro',
    fileName: 'completed_set_row',
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios(
          'efectiva con RIR',
          (_) => scoped(
            const CompletedSetRow(
              number: 1,
              type: SetType.working,
              weightKg: 62.5,
              reps: 8,
              rir: 2,
              justLogged: false,
            ),
          ),
          width: 340,
        ),
        ...themedScenarios(
          'al fallo, 5+',
          (_) => scoped(
            const CompletedSetRow(
              number: 3,
              type: SetType.failure,
              weightKg: 100,
              reps: 5,
              rir: 5,
              justLogged: false,
            ),
          ),
          width: 340,
        ),
      ],
    ),
  );

  goldenTest(
    'Editor de serie en claro y oscuro',
    fileName: 'draft_set_row',
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios(
          'pendiente',
          (_) => scoped(
            const DraftSetRow(
              exerciseId: 'e1',
              number: 2,
              draft: SetDraft(
                key: 1,
                type: SetType.working,
                weightKg: 62.5,
                reps: 8,
                rir: 2,
              ),
            ),
          ),
          width: 340,
        ),
        ...themedScenarios(
          'con fantasma',
          (_) => scoped(
            const DraftSetRow(
              exerciseId: 'e1',
              number: 2,
              ghost: LoggedSet(
                id: 'g',
                setIndex: 1,
                type: SetType.working,
                weightKg: 52.5,
                reps: 6,
                rir: 1,
                completedAt: null,
              ),
              draft: SetDraft(
                key: 3,
                type: SetType.working,
                weightKg: 50,
                reps: 8,
              ),
            ),
          ),
          width: 340,
        ),
        ...themedScenarios(
          'corrigiendo',
          (_) => scoped(
            const DraftSetRow(
              exerciseId: 'e1',
              number: 1,
              draft: SetDraft(
                key: 2,
                type: SetType.drop,
                weightKg: 45,
                reps: 10,
                editingSetId: 'set-1',
              ),
            ),
          ),
          width: 340,
        ),
      ],
    ),
  );
}
