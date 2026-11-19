import 'package:ascend/app/router.dart';
import 'package:ascend/features/workout/active_session_view.dart';
import 'package:ascend/features/workout/start_session_actions.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Pestaña Entrenar: la sesión activa, o las opciones para empezar una.
/// Si la app se cerró a la fuerza con una sesión a medias, aquí vuelve.
class TrainScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _discard(BuildContext context, WidgetRef ref, String id) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final finish = ref.read(finishSessionProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sessionDiscardTitle),
        content: Text(l10n.sessionDiscardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.sessionDiscardConfirm),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await finish.discard(id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.sessionDiscarded)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(activeSessionProvider);
    final active = session.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabTrain),
        actions: [
          IconButton(
            tooltip: l10n.exerciseLibraryOpen,
            icon: const Icon(Icons.list_alt),
            onPressed: () => context.go(AppRoutes.exercises),
          ),
          if (active != null)
            PopupMenuButton<void>(
              itemBuilder: (context) => [
                PopupMenuItem<void>(
                  onTap: () => _discard(context, ref, active.id),
                  child: Text(l10n.sessionDiscard),
                ),
              ],
            ),
        ],
      ),
      body: switch (session) {
        AsyncData(value: final s?) => ActiveSessionView(session: s),
        AsyncData() => EmptyState(
          icon: Icons.fitness_center_outlined,
          title: l10n.sessionStartTitle,
          message: l10n.sessionStartMessage,
          action: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: const StartSessionActions(),
          ),
        ),
        AsyncError() => EmptyState(
          icon: Icons.error_outline,
          title: l10n.sessionStartTitle,
          message: l10n.sessionSaveFailed,
          action: AscendButton(
            label: l10n.exerciseLibraryOpen,
            variant: AscendButtonVariant.secondary,
            onPressed: () => context.go(AppRoutes.exercises),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
