import 'package:ascend/features/workout/workout_providers.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hoja con las últimas sesiones terminadas; devuelve el id de la elegida.
class RepeatSessionSheet extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final sessions = ref.watch(recentSessionsProvider);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AscendSpacing.lg),
            child: Semantics(
              header: true,
              child: Text(
                l10n.repeatTitle.toUpperCase(),
                style: theme.textTheme.headlineSmall,
              ),
            ),
          ),
          const SizedBox(height: AscendSpacing.sm),
          Flexible(
            child: switch (sessions) {
              AsyncData(value: final list) when list.isEmpty => Padding(
                padding: const EdgeInsets.all(AscendSpacing.lg),
                child: Text(l10n.repeatEmpty, style: theme.textTheme.bodyLarge),
              ),
              AsyncData(value: final list) => ListView.builder(
                shrinkWrap: true,
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final s = list[i];
                  final date = material.formatMediumDate(
                    s.localDate.toLocalDateTime(),
                  );
                  final names = s.exerciseNames.take(3).join(', ');
                  final more = s.exerciseNames.length > 3 ? '…' : '';
                  final summary = l10n.repeatSummary(
                    s.exerciseNames.length,
                    s.setCount,
                  );
                  return MergeSemantics(
                    child: ListTile(
                      minTileHeight: 64,
                      title: Text(date),
                      subtitle: Text('$names$more\n$summary'),
                      isThreeLine: true,
                      trailing: const Icon(Icons.replay),
                      onTap: () => Navigator.of(context).pop(s.id),
                    ),
                  );
                },
              ),
              AsyncError() => Padding(
                padding: const EdgeInsets.all(AscendSpacing.lg),
                child: Text(l10n.sessionSaveFailed),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(AscendSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ),
        ],
      ),
    );
  }
}
