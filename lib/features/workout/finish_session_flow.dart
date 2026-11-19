import 'package:ascend/app/providers.dart';
import 'package:ascend/application/usecases/workout_session.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/workout/finish_session_sheet.dart';
import 'package:ascend/features/workout/workout_format.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Terminar la sesión: sRPE (0–10) y notas; o descartarla si está vacía.
Future<void> runFinishFlow(
  BuildContext context,
  WidgetRef ref,
  ActiveSession session,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final finish = ref.read(finishSessionProvider);

  if (session.totalSets == 0) {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.finishNoSetsTitle),
        content: Text(l10n.finishNoSetsMessage),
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
    if (discard ?? false) {
      await finish.discard(session.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.sessionDiscarded)));
    }
    return;
  }

  final now = ref.read(clockProvider).now();
  final form = await showModalBottomSheet<FinishForm>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FinishSessionSheet(duration: session.elapsed(now)),
  );
  if (form == null) return;

  final result = await finish.execute(
    sessionId: session.id,
    sessionRpe: form.sessionRpe,
    notes: form.notes,
  );
  final message = switch (result) {
    SessionFinished(:final duration, :final setCount) => l10n.finishSaved(
      l10n.durationText(duration),
      l10n.sessionSetsCount(setCount),
    ),
    FinishInvalidRpe() || FinishNotActive() => l10n.sessionClosedError,
    FinishNoSets() => l10n.finishNoSetsMessage,
  };
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
