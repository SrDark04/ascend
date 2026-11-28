import 'dart:async';

import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/infrastructure/notifications/local_notifications_rest_notifier.dart';
import 'package:ascend/infrastructure/preferences/shared_prefs_rest_timer_store.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final restNotifierProvider = Provider<RestNotifier>(
  (ref) => LocalNotificationsRestNotifier(),
);

final restAlertsProvider = Provider<RestAlerts>(
  (ref) => const HapticRestAlerts(),
);

final restTimerStoreProvider = Provider<RestTimerStore>(
  (ref) => SharedPrefsRestTimerStore(),
);

/// Descanso recuperado al arrancar (si la app se cerró en pleno descanso y
/// todavía no ha terminado). Se lee en `bootstrap()`.
final initialRestTimerProvider = Provider<RestTimer?>((ref) => null);

/// Permisos del aviso, con su estado actual. Se vuelve a pedir con
/// `ref.invalidate` (p. ej. al volver de los ajustes del sistema).
final FutureProvider<RestPermissions> restPermissionsProvider =
    FutureProvider.autoDispose<RestPermissions>(
      (ref) => ref.watch(restNotifierProvider).permissions(),
    );

enum RestPhase { running, finished }

@immutable
class RestTimerState {
  const new({this.timer, this.phase = RestPhase.running});

  /// El descanso actual; `null` si no hay ninguno.
  final RestTimer? timer;
  final RestPhase phase;

  bool get isIdle => timer == null;
  bool get isRunning => timer != null && phase == RestPhase.running;
  bool get isFinished => timer != null && phase == RestPhase.finished;
}

final restTimerProvider = NotifierProvider<RestTimerController, RestTimerState>(
  RestTimerController.new,
);

/// Controla el descanso entre series (RF-04): arranca al completar una
/// serie, se ajusta con ±15 s, se puede saltar y avisa al terminar.
///
/// - Con la app abierta, la cuenta se actualiza con el reloj de la sesión y
///   al terminar vibra.
/// - Con la app en segundo plano o la pantalla bloqueada, avisa la
///   notificación programada con una alarma del sistema.
class RestTimerController extends Notifier<RestTimerState> {
  /// Si al detectar el fin ya pasó más que esto (la app estaba en segundo
  /// plano), no se vibra: ya avisó la notificación.
  static const freshWindow = Duration(seconds: 3);

  @override
  RestTimerState build() {
    ref
      ..listen(sessionTickProvider, (_, next) {
        final now = next.value;
        if (now != null) _onTick(now);
      })
      // Al terminar o descartar la sesión no tiene sentido seguir
      // descansando.
      ..listen(activeSessionProvider, (_, next) {
        if (next.hasValue && next.value == null && !state.isIdle) {
          unawaited(_clear());
        }
      });

    final recovered = ref.read(initialRestTimerProvider);
    if (recovered == null) return const RestTimerState();
    final now = ref.read(clockProvider).now();
    return RestTimerState(
      timer: recovered,
      phase: recovered.hasEnded(now) ? RestPhase.finished : RestPhase.running,
    );
  }

  DateTime get _now => ref.read(clockProvider).now();
  AppLocalizations get _l10n => lookupAppLocalizations(const Locale('es'));

  /// Empieza un descanso de [seconds] (el del ejercicio o 90 s).
  Future<void> start({
    required String exerciseId,
    required String exerciseName,
    int? seconds,
  }) async {
    final timer = RestTimer.start(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      now: _now,
      seconds: seconds ?? RestRules.defaultSeconds,
    );
    state = RestTimerState(timer: timer);
    await _persistAndSchedule(timer);
  }

  /// Suma o resta tiempo (±15 s). Restar más de lo que queda lo termina.
  Future<void> adjust(Duration delta) async {
    final current = state.timer;
    if (current == null || !state.isRunning) return;
    final now = _now;
    final adjusted = current.adjusted(delta, now);
    if (adjusted.hasEnded(now)) {
      // Lo terminó el propio usuario restando tiempo: no hay que avisarle,
      // y la notificación ya programada sonaría a destiempo.
      try {
        await ref.read(restNotifierProvider).cancel();
      } on Object catch (e, s) {
        ref.read(appLogProvider).warning('No se pudo cancelar el aviso', e, s);
      }
      await _finish(adjusted, vibrate: false);
      return;
    }
    state = RestTimerState(timer: adjusted);
    await _persistAndSchedule(adjusted);
  }

  /// Saltar el descanso (o cerrar el aviso de «terminado»).
  Future<void> skip() => _clear();

  Future<void> _persistAndSchedule(RestTimer timer) async {
    final l10n = _l10n;
    try {
      await ref.read(restTimerStoreProvider).save(timer);
      await ref
          .read(restNotifierProvider)
          .schedule(
            at: timer.endsAt,
            title: l10n.restNotificationTitle,
            body: l10n.restNotificationBody(timer.exerciseName),
          );
    } on Object catch (e, s) {
      // Un fallo del aviso nunca debe romper el registro de la serie.
      ref.read(appLogProvider).warning('No se pudo programar el aviso', e, s);
    }
  }

  Future<void> _clear() async {
    state = const RestTimerState();
    try {
      await ref.read(restNotifierProvider).cancel();
      await ref.read(restTimerStoreProvider).clear();
    } on Object catch (e, s) {
      ref.read(appLogProvider).warning('No se pudo cancelar el aviso', e, s);
    }
  }

  void _onTick(DateTime now) {
    final timer = state.timer;
    if (timer == null || !state.isRunning || !timer.hasEnded(now)) return;
    final fresh = now.difference(timer.endsAt) < freshWindow;
    unawaited(_finish(timer, vibrate: fresh));
  }

  Future<void> _finish(RestTimer timer, {required bool vibrate}) async {
    state = RestTimerState(timer: timer, phase: RestPhase.finished);
    try {
      // El descanso ya no está «en marcha»: no hay nada que recuperar.
      await ref.read(restTimerStoreProvider).clear();
      if (vibrate) await ref.read(restAlertsProvider).vibrate();
    } on Object catch (e, s) {
      ref.read(appLogProvider).warning('No se pudo avisar del fin', e, s);
    }
  }
}
