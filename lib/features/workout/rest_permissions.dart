import 'package:ascend/app/providers.dart';
import 'package:ascend/application/ports/rest_ports.dart';
import 'package:ascend/features/workout/rest_timer_controller.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Explica y gestiona los permisos del aviso de descanso (§9): qué
/// necesita Ascend, para qué, en qué estado está cada uno y cómo
/// concederlo. El estado se vuelve a consultar al volver de los ajustes del
/// sistema.
class RestPermissionsPanel extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RestPermissionsPanel> createState() =>
      _RestPermissionsPanelState();
}

class _RestPermissionsPanelState extends ConsumerState<RestPermissionsPanel>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al volver de «Alarmas y recordatorios» se consulta de nuevo.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(restPermissionsProvider);
    }
  }

  Future<void> _request(
    Future<PermissionState> Function(RestNotifier) ask,
  ) async {
    await ask(ref.read(restNotifierProvider));
    ref.invalidate(restPermissionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final perms = ref.watch(restPermissionsProvider);

    return switch (perms) {
      AsyncData(value: final p) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PermissionRow(
            title: l10n.restPermNotificationsTitle,
            why: l10n.restPermNotificationsWhy,
            granted: p.notifications == PermissionState.granted,
            onAllow: () => _request((n) => n.requestNotifications()),
          ),
          const SizedBox(height: AscendSpacing.md),
          _PermissionRow(
            title: l10n.restPermExactTitle,
            why: l10n.restPermExactWhy,
            how: l10n.restPermExactHow,
            granted: p.exactAlarms == PermissionState.granted,
            onAllow: () => _request((n) => n.requestExactAlarms()),
          ),
          const SizedBox(height: AscendSpacing.md),
          if (!p.allGranted) ...[
            Text(l10n.restPermNote, style: theme.textTheme.bodySmall),
            const SizedBox(height: AscendSpacing.sm),
            Text(l10n.restPermWithout, style: theme.textTheme.bodySmall),
            const SizedBox(height: AscendSpacing.sm),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, size: 18, color: colors.textMuted),
              const SizedBox(width: AscendSpacing.sm),
              Expanded(
                child: Text(
                  l10n.restPermPrivacy,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
      AsyncError() => Text(l10n.sessionSaveFailed),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _PermissionRow extends StatelessWidget {
  const new({
    required this.title,
    required this.why,
    required this.granted,
    required this.onAllow,
    this.how,
  });

  final String title;
  final String why;

  /// Cómo concederlo; solo se muestra si falta el permiso.
  final String? how;
  final bool granted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final status = granted ? l10n.restPermGranted : l10n.restPermDenied;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(AscendShapes.radius),
        border: Border(
          left: BorderSide(
            color: granted ? colors.success : colors.warning,
            width: 4,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AscendSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Semantics(
                label: l10n.restPermStatusSemantics(title, status),
                excludeSemantics: true,
                child: Row(
                  children: [
                    Icon(
                      granted ? Icons.check_circle : Icons.warning_amber,
                      color: granted ? colors.success : colors.warning,
                    ),
                    const SizedBox(width: AscendSpacing.sm),
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleSmall),
                    ),
                    // El estado va en texto además de en color e ícono.
                    Text(status, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AscendSpacing.xs),
            Text(
              granted || how == null ? why : '$why $how',
              style: theme.textTheme.bodyMedium,
            ),
            if (!granted) ...[
              const SizedBox(height: AscendSpacing.sm),
              Semantics(
                label: l10n.restPermAllowSemantics(title),
                excludeSemantics: true,
                button: true,
                child: AscendButton(
                  label: l10n.restPermAllow,
                  variant: AscendButtonVariant.secondary,
                  onPressed: onAllow,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hoja con la explicación y la gestión de permisos.
Future<void> showRestPermissionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      final theme = Theme.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AscendSpacing.lg,
            0,
            AscendSpacing.lg,
            AscendSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.restAlertsTitle.toUpperCase(),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AscendSpacing.sm),
              Text(l10n.restPermSheetIntro, style: theme.textTheme.bodyLarge),
              const SizedBox(height: AscendSpacing.lg),
              const RestPermissionsPanel(),
              const SizedBox(height: AscendSpacing.md),
              AscendButton(
                label: l10n.restPermLater,
                variant: AscendButtonVariant.ghost,
                expanded: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// La primera vez que arranca un descanso sin todos los permisos, explica
/// para qué sirven (una sola vez; después se ofrece desde Perfil y desde la
/// propia barra del temporizador).
Future<void> maybePromptRestPermissions(
  BuildContext context,
  WidgetRef ref,
) async {
  final settings = ref.read(settingsRepositoryProvider);
  if (await settings.loadRestPermissionPrompted()) return;
  final perms = await ref.read(restNotifierProvider).permissions();
  await settings.saveRestPermissionPrompted(shown: true);
  if (perms.allGranted || !context.mounted) return;
  await showRestPermissionsSheet(context);
}

/// Pantalla «Avisos de descanso» (Perfil): permisos y prueba del aviso.
class RestAlertsScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _test(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final now = ref.read(clockProvider).now();
    await ref
        .read(restNotifierProvider)
        .schedule(
          at: now.add(const Duration(seconds: 5)),
          title: l10n.restTestTitle,
          body: l10n.restTestBody,
        );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.restTestScheduled)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.restAlertsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AscendSpacing.lg),
        children: [
          Text(
            l10n.restPermSheetIntro,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AscendSpacing.lg),
          const RestPermissionsPanel(),
          const SizedBox(height: AscendSpacing.xl),
          AscendButton(
            label: l10n.restTestButton,
            icon: Icons.notifications_active_outlined,
            variant: AscendButtonVariant.secondary,
            expanded: true,
            onPressed: () => _test(context, ref),
          ),
        ],
      ),
    );
  }
}
