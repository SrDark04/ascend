import 'package:ascend/app/router.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/components/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Pestaña Entrenar. La sesión activa llega en 1.2; por ahora da acceso a
/// la biblioteca de ejercicios.
class TrainScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabTrain)),
      body: EmptyState(
        icon: Icons.fitness_center_outlined,
        title: l10n.trainEmptyTitle,
        message: l10n.trainEmptyMessageLibrary,
        action: AscendButton(
          label: l10n.exerciseLibraryOpen,
          icon: Icons.list_alt,
          variant: AscendButtonVariant.secondary,
          onPressed: () => context.go(AppRoutes.exercises),
        ),
      ),
    );
  }
}
