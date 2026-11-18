import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';

/// Estilo de [AscendTag].
enum AscendTagTone {
  /// Dato neutro (músculo, equipo).
  neutral,

  /// Algo propio del usuario: borde rojo.
  accent,

  /// Estado secundario (oculto, archivado): texto atenuado.
  muted,
}

/// Etiqueta pequeña, no interactiva, para datos de una fila de lista.
class AscendTag extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.tone = AscendTagTone.neutral,
    this.icon,
  });

  final String label;
  final AscendTagTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.ascendColors;
    final (fg, border) = switch (tone) {
      AscendTagTone.neutral => (theme.colorScheme.onSurface, colors.border),
      AscendTagTone.accent => (colors.primaryText, colors.primaryText),
      AscendTagTone.muted => (colors.textMuted, colors.border),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone == AscendTagTone.accent ? null : colors.surfaceAlt,
        borderRadius: BorderRadius.circular(AscendShapes.radius - 2),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AscendSpacing.sm,
          vertical: 2,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              if (icon != null) ...[
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: AscendSpacing.xs),
                    child: Icon(icon, size: 12, color: fg),
                  ),
                ),
              ],
              TextSpan(text: label),
            ],
          ),
          style: theme.textTheme.labelSmall?.copyWith(color: fg),
        ),
      ),
    );
  }
}
