import 'dart:async';

import 'package:ascend/ui/theme/ascend_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Botón ✓ de 56 dp para completar una serie (§7.4). Vibra al tocarlo.
class StampCheckButton extends StatelessWidget {
  const new({required this.onPressed, required this.semanticLabel, super.key});

  /// Lado del botón (§7.4: «botón ✓ de 56 pt»).
  static const size = 56.0;

  /// `null` lo deshabilita.
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Material(
          color: enabled
              ? scheme.primary
              : scheme.onSurface.withValues(alpha: 0.12),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AscendShapes.radius),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled
                ? () {
                    unawaited(HapticFeedback.mediumImpact());
                    onPressed!();
                  }
                : null,
            child: Icon(
              Icons.check,
              size: 32,
              color: enabled
                  ? scheme.onPrimary
                  : scheme.onSurface.withValues(alpha: 0.38),
            ),
          ),
        ),
      ),
    );
  }
}
