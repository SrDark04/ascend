import 'package:ascend/app/router.dart';
import 'package:ascend/features/workout/repeat_session_sheet.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Empezar una sesión vacía o repetir una anterior. Se usa en Hoy y en
/// Entrenar; al empezar lleva a la pestaña Entrenar.
class StartSessionActions extends ConsumerWidget {
  const new({super.key});

  Future<void> _startEmpty(BuildContext context, WidgetRef ref) async {
    await ref.read(startSessionProvider).execute();
    if (context.mounted) context.go(AppRoutes.train);
  }

  Future<void> _repeat(BuildContext context, WidgetRef ref) async {
    final repeat = ref.read(repeatSessionProvider);
    final sourceId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const RepeatSessionSheet(),
    );
    if (sourceId == null) return;
    await repeat.execute(sourceId);
    if (context.mounted) context.go(AppRoutes.train);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AscendButton(
          label: l10n.sessionStartEmpty,
          icon: Icons.play_arrow,
          expanded: true,
          onPressed: () => _startEmpty(context, ref),
        ),
        const SizedBox(height: AscendSpacing.sm),
        AscendButton(
          label: l10n.sessionRepeatPrevious,
          icon: Icons.replay,
          variant: AscendButtonVariant.secondary,
          expanded: true,
          onPressed: () => _repeat(context, ref),
        ),
      ],
    );
  }
}
