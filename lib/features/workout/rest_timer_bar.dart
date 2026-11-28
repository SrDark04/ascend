import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/domain/workout/rest_timer.dart';
import 'package:ascend/features/workout/rest_permissions.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:ascend/ui/theme/typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Barra del descanso entre series: cuenta atrás, ±15 s, saltar y aviso de
/// «terminado». Se oculta cuando no hay descanso.
class RestTimerBar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(restTimerProvider);
    final timer = state.timer;
    if (timer == null) return const SizedBox.shrink();
    final now =
        ref.watch(sessionTickProvider).value ?? ref.watch(clockProvider).now();
    final controller = ref.read(restTimerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;

    final finished = state.isFinished;
    final remaining = timer.remaining(now);
    // Se muestra el segundo que está corriendo (4,2 s → «0:05»).
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    final time = formatStopwatch(Duration(seconds: seconds));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AscendSpacing.lg,
        AscendSpacing.xs,
        AscendSpacing.lg,
        AscendSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          borderRadius: BorderRadius.circular(AscendShapes.radius),
          border: Border.all(
            color: finished ? colors.primaryText : colors.border,
            width: finished ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AscendSpacing.md),
          child: finished
              ? _Finished(
                  timer: timer,
                  onDismiss: controller.skip,
                  title: l10n.restFinishedTitle,
                  hint: l10n.restFinishedHint(timer.exerciseName),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 20,
                          color: colors.primaryText,
                        ),
                        const SizedBox(width: AscendSpacing.sm),
                        Expanded(
                          child: Text(
                            '${l10n.restTitle} · ${timer.exerciseName}'
                                .toUpperCase(),
                            style: theme.textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AscendSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            label: l10n.restRemainingSemantics(
                              timer.exerciseName,
                              time,
                            ),
                            excludeSemantics: true,
                            child: Text(
                              time,
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontFeatures: AscendFonts.tabular,
                              ),
                            ),
                          ),
                        ),
                        AscendButton(
                          label: l10n.restSkip,
                          variant: AscendButtonVariant.ghost,
                          onPressed: controller.skip,
                        ),
                      ],
                    ),
                    const SizedBox(height: AscendSpacing.xs),
                    LinearProgressIndicator(
                      value: timer.progress(now),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: colors.border,
                      color: colors.primaryText,
                    ),
                    const SizedBox(height: AscendSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            label: l10n.restMinus,
                            excludeSemantics: true,
                            button: true,
                            child: AscendButton(
                              label: '−${RestRules.stepSeconds} s',
                              variant: AscendButtonVariant.secondary,
                              expanded: true,
                              onPressed: () => controller.adjust(
                                const Duration(seconds: -RestRules.stepSeconds),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AscendSpacing.sm),
                        Expanded(
                          child: Semantics(
                            label: l10n.restPlus,
                            excludeSemantics: true,
                            button: true,
                            child: AscendButton(
                              label: '+${RestRules.stepSeconds} s',
                              variant: AscendButtonVariant.secondary,
                              expanded: true,
                              onPressed: () => controller.adjust(
                                const Duration(seconds: RestRules.stepSeconds),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const _NoAlertsWarning(),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Finished extends StatelessWidget {
  const new({
    required this.timer,
    required this.onDismiss,
    required this.title,
    required this.hint,
  });

  final RestTimer timer;
  final VoidCallback onDismiss;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    return Row(
      children: [
        Icon(Icons.check_circle, color: colors.primaryText, size: 32),
        const SizedBox(width: AscendSpacing.md),
        Expanded(
          // El lector de pantalla lo anuncia al aparecer.
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                Text(hint, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        AscendButton(
          label: l10n.restDismiss,
          variant: AscendButtonVariant.ghost,
          onPressed: onDismiss,
        ),
      ],
    );
  }
}

/// Aviso (ícono + texto + acción) cuando el aviso del fin de descanso no
/// podrá sonar con la pantalla apagada por falta de permiso.
class _NoAlertsWarning extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final denied =
        ref.watch(restPermissionsProvider).value?.notifications ==
        PermissionState.denied;
    if (!denied) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = context.ascendColors;
    return Padding(
      padding: const EdgeInsets.only(top: AscendSpacing.sm),
      child: Row(
        children: [
          Icon(Icons.warning_amber, size: 18, color: colors.warning),
          const SizedBox(width: AscendSpacing.sm),
          Expanded(
            child: Text(
              l10n.restWarningNoAlerts,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          AscendButton(
            label: l10n.restWarningAction,
            variant: AscendButtonVariant.ghost,
            onPressed: () async {
              await showRestPermissionsSheet(context);
              ref.invalidate(restPermissionsProvider);
            },
          ),
        ],
      ),
    );
  }
}
