import 'package:ascend/features/backup/backup_controller.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/components/ascend_button.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Perfil → Respaldo de datos: genera el archivo `.ascend` y lo comparte
/// (RF-18, §5.6). Restaurar llega en la Fase 6.
class BackupScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref
        .read(backupControllerProvider.notifier)
        .export(subject: l10n.backupShareSubject);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (outcome) {
            BackupDone(:final result) => l10n.backupDone(
              result.rowCount,
              _sizeText(l10n, result.sizeBytes),
            ),
            BackupFailed() => l10n.backupFailed,
          }),
        ),
      );
  }

  static String _sizeText(AppLocalizations l10n, int bytes) {
    if (bytes < 1024 * 1024) {
      return l10n.backupSizeKb((bytes / 1024).ceil().toString());
    }
    return l10n.backupSizeMb((bytes / (1024 * 1024)).toStringAsFixed(1));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final material = MaterialLocalizations.of(context);
    final working = ref.watch(backupControllerProvider) == BackupStatus.working;
    final last = ref.watch(lastBackupAtProvider).value;

    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(top: AscendSpacing.lg),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                title.toUpperCase(),
                style: theme.textTheme.labelLarge,
              ),
            ),
            const SizedBox(height: AscendSpacing.xs),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );

    String when(DateTime utc) {
      final local = utc.toLocal();
      final time = material.formatTimeOfDay(
        TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: true,
      );
      return '${material.formatMediumDate(local)} · $time';
    }

    final lastText = last == null
        ? l10n.backupNever
        : l10n.backupLast(when(last));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AscendSpacing.lg),
        children: [
          Text(l10n.backupIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AscendSpacing.lg),
          AscendButton(
            label: working ? l10n.backupWorking : l10n.backupAction,
            icon: Icons.ios_share,
            expanded: true,
            onPressed: working ? null : () => _export(context, ref),
          ),
          const SizedBox(height: AscendSpacing.sm),
          Text(
            lastText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.textMuted,
            ),
          ),
          section(l10n.backupIncludesTitle, l10n.backupIncludes),
          section(l10n.backupPrivacyTitle, l10n.backupPrivacy),
          const SizedBox(height: AscendSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.system_update_alt,
                size: 20,
                color: colors.primaryText,
              ),
              const SizedBox(width: AscendSpacing.sm),
              Expanded(
                child: Text(
                  l10n.backupBeforeUpdate,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AscendSpacing.md),
          Text(
            l10n.backupRestoreNote,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
