import 'dart:async';

import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Ficha seleccionable (p. ej. RIR 0–5+). La selección no depende solo del
/// color: la ficha elegida muestra además un ✓ y lo anuncia el lector.
class AscendChip extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
    this.semanticLabel,
    this.dense = false,
    this.showDropdown = false,
  });

  final String label;
  final bool selected;

  /// `null` deshabilita la ficha.
  final ValueChanged<bool>? onSelected;

  /// Texto para el lector de pantalla si [label] es ambiguo (p. ej. «5+»).
  final String? semanticLabel;

  /// Ancho máximo de una ficha.
  static const maxWidth = 360.0;

  /// Altura visible de la ficha compacta. La zona táctil sigue siendo de
  /// 48 dp (se amplía con margen transparente).
  static const denseHeight = 34.0;

  /// Compacta: para barras de filtros.
  final bool dense;

  /// Muestra ▾: la ficha abre una hoja de opciones.
  final bool showDropdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.ascendColors;
    final enabled = onSelected != null;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    final bg = selected ? scheme.primary : colors.surfaceAlt;
    final borderColor = selected ? scheme.primary : colors.border;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AscendShapes.radius)),
    );

    final onTap = enabled
        ? () {
            unawaited(HapticFeedback.selectionClick());
            onSelected!(!selected);
          }
        : null;

    final visual = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: bg,
        shape: shape.copyWith(side: BorderSide(color: borderColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // maxWidth acota el ancho también en listas horizontales
            // (ancho infinito), para que el texto pueda partirse.
            constraints: BoxConstraints(
              minWidth: dense ? 0 : AscendShapes.minTouch,
              minHeight: dense ? denseHeight : AscendShapes.minTouch,
              maxWidth: AscendChip.maxWidth,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dense ? AscendSpacing.md - 2 : AscendSpacing.md,
              ),
              // El texto es Flexible: con letra grande (1.3×) se parte en
              // varias líneas en lugar de desbordarse.
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 16, color: fg),
                    const SizedBox(width: AscendSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style:
                          (dense
                                  ? theme.textTheme.labelMedium
                                  : theme.textTheme.labelLarge)
                              ?.copyWith(color: fg),
                    ),
                  ),
                  if (showDropdown) ...[
                    const SizedBox(width: 2),
                    Icon(Icons.arrow_drop_down, size: 18, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: dense
          // Margen transparente que también responde: zona táctil ≥ 48 dp
          // aunque la ficha se vea más pequeña.
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: (AscendShapes.minTouch - denseHeight) / 2,
                ),
                child: visual,
              ),
            )
          : visual,
    );
  }
}
