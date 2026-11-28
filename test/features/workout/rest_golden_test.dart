// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/domain/common/clock.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/features/workout/rest_permissions.dart';
import 'package:ascend/features/workout/rest_timer_bar.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/golden.dart';

/// Estado fijo del descanso para el golden (sin escuchar relojes).
class _FixedRest extends RestTimerController {
  new(this._state);

  final RestTimerState _state;

  @override
  RestTimerState build() => _state;
}

final _now = DateTime(2026, 11, 20, 18);
final _timer = RestTimer(
  exerciseId: 'e1',
  exerciseName: 'Press de banca con barra',
  startedAt: _now.subtract(const Duration(seconds: 18)),
  endsAt: _now.add(const Duration(seconds: 72)),
);

Widget scoped(
  Widget child, {
  required RestTimerState rest,
  PermissionState notifications = PermissionState.granted,
  PermissionState exact = PermissionState.granted,
}) => ProviderScope(
  overrides: [
    clockProvider.overrideWithValue(FixedClock(_now)),
    sessionTickProvider.overrideWith((ref) => Stream.value(_now)),
    restTimerProvider.overrideWith(() => _FixedRest(rest)),
    restPermissionsProvider.overrideWith(
      (ref) async =>
          RestPermissions(notifications: notifications, exactAlarms: exact),
    ),
  ],
  child: child,
);

void main() {
  goldenTest(
    'Barra del descanso en claro y oscuro',
    fileName: 'rest_timer_bar',
    pumpBeforeTest: (t) => t.pump(),
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios(
          'en marcha',
          (_) =>
              scoped(const RestTimerBar(), rest: RestTimerState(timer: _timer)),
        ),
        ...themedScenarios(
          'terminado',
          (_) => scoped(
            const RestTimerBar(),
            rest: RestTimerState(timer: _timer, phase: RestPhase.finished),
          ),
        ),
      ],
    ),
  );

  goldenTest(
    'Panel de permisos en claro y oscuro',
    fileName: 'rest_permissions_panel',
    pumpBeforeTest: (t) async {
      await t.pump();
      await t.pump();
    },
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        ...themedScenarios(
          'sin permisos',
          (_) => scoped(
            const RestPermissionsPanel(),
            rest: const RestTimerState(),
            notifications: PermissionState.denied,
            exact: PermissionState.denied,
          ),
        ),
        ...themedScenarios(
          'todo concedido',
          (_) => scoped(
            const RestPermissionsPanel(),
            rest: const RestTimerState(),
          ),
        ),
      ],
    ),
  );
}
