import 'package:ascend/app/providers.dart';
import 'package:ascend/app/router.dart';
import 'package:ascend/features/workout/start_session_actions.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/angled_card.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Pestaña Hoy. La racha llega en la Fase 2; por ahora, empezar o
/// continuar la sesión del día.
class TodayScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final active = ref.watch(activeSessionProvider).value;
    final now =
        ref.watch(sessionTickProvider).value ?? ref.watch(clockProvider).now();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabToday)),
      body: ListView(
        padding: const EdgeInsets.all(AscendSpacing.lg),
        children: [
          AngledCard(
            accent: active != null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    (active != null
                            ? l10n.sessionInProgress
                            : l10n.todayTrainingTitle)
                        .toUpperCase(),
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AscendSpacing.sm),
                if (active != null) ...[
                  Text(
                    [
                      l10n.sessionElapsed(formatStopwatch(active.elapsed(now))),
                      l10n.sessionSetsCount(active.totalSets),
                    ].join(' · '),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AscendSpacing.lg),
                  AscendButton(
                    label: l10n.sessionContinue,
                    icon: Icons.play_arrow,
                    expanded: true,
                    onPressed: () => context.go(AppRoutes.train),
                  ),
                ] else ...[
                  Text(l10n.todayNoSession, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: AscendSpacing.lg),
                  const StartSessionActions(),
                ],
              ],
            ),
          ),
          const SizedBox(height: AscendSpacing.xl),
          Text(
            l10n.todayStreakSoon,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
