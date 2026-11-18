import 'dart:math' as math;

import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:flutter/material.dart';

part 'movement_poses.g.dart';

/// Ilustración esquemática y animada de un patrón de movimiento: una
/// figura pasa de la posición inicial a la final y vuelve, con pausas en
/// los extremos. Si el sistema pide reducir animaciones, muestra las dos
/// posiciones quietas, una al lado de la otra.
///
/// Las posturas salen de `tool/illustrations/poses.py`.
class MovementIllustration extends StatefulWidget {
  const new({
    required this.pattern,
    required this.semanticLabel,
    required this.startLabel,
    required this.endLabel,
    super.key,
    this.equipment,
  });

  final MovementPattern pattern;
  final Equipment? equipment;

  /// Descripción para el lector de pantalla.
  final String semanticLabel;

  /// Rótulos de las posiciones cuando no hay animación.
  final String startLabel;
  final String endLabel;

  /// Duración de un ciclo completo (ida, pausa, vuelta, pausa).
  static const cycle = Duration(milliseconds: 3200);

  @override
  State<MovementIllustration> createState() => _MovementIllustrationState();
}

class _MovementIllustrationState extends State<MovementIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MovementIllustration.cycle,
  );

  /// Ida (0→1), pausa, vuelta (1→0), pausa.
  static final _progress = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 12),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 34,
    ),
    TweenSequenceItem(tween: ConstantTween(1), weight: 16),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 34,
    ),
    TweenSequenceItem(tween: ConstantTween(0), weight: 4),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _poses[widget.pattern]!;
    final colors = context.ascendColors;
    final scheme = Theme.of(context).colorScheme;
    _Painter painter(double t) => _Painter(
      data: data,
      t: t,
      equipment: widget.equipment,
      ink: scheme.onSurface,
      muted: colors.textMuted,
      accent: colors.primaryText,
      prop: colors.border,
    );

    final Widget child;
    if (MediaQuery.disableAnimationsOf(context)) {
      final caption = Theme.of(context).textTheme.labelSmall;
      Widget frame(double t, String label) => Expanded(
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(painter: painter(t)),
            ),
            Text(label, style: caption),
          ],
        ),
      );
      child = Row(
        children: [frame(0, widget.startLabel), frame(1, widget.endLabel)],
      );
    } else {
      child = AspectRatio(
        aspectRatio: 1,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: painter(_progress.transform(_controller.value)),
            ),
          ),
        ),
      );
    }
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: ExcludeSemantics(child: child),
    );
  }
}

/// Elementos del entorno: suelo, banco, barra fija…
sealed class _Prop {
  const new();
  const factory floor() = _Floor;
  const factory block(double x0, double x1, double y) = _Block;
  const factory bar(double y) = _Bar;
  const factory bars(double y) = _Bars;
  const factory line(double x0, double y0, double x1, double y1) = _Line;
}

final class _Floor extends _Prop {
  const new();
}

final class _Block extends _Prop {
  const new(this.x0, this.x1, this.y);
  final double x0;
  final double x1;
  final double y;
}

final class _Bar extends _Prop {
  const new(this.y);
  final double y;
}

final class _Bars extends _Prop {
  const new(this.y);
  final double y;
}

final class _Line extends _Prop {
  const new(this.x0, this.y0, this.x1, this.y1);
  final double x0;
  final double y0;
  final double x1;
  final double y1;
}

/// Posturas clave de un patrón (coordenadas normalizadas 0–1).
final class _PatternData {
  const new({
    required this.front,
    required this.start,
    required this.end,
    required this.props,
    required this.anchor,
  });

  /// Vista frontal (ambos lados iguales) o lateral (lado lejano atenuado).
  final bool front;
  final List<Offset> start;
  final List<Offset> end;
  final List<_Prop> props;

  /// Punto de la polea o banda, si el patrón la usa.
  final Offset? anchor;
}

// Índices de las articulaciones (mismo orden que poses.py → emit_dart).
const _head = 0;
const _neck = 1;
const _shoulderA = 2;
const _elbowA = 3;
const _handA = 4;
const _shoulderB = 5;
const _elbowB = 6;
const _handB = 7;
const _pelvis = 8;
const _hipA = 9;
const _kneeA = 10;
const _ankleA = 11;
const _toeA = 12;
const _hipB = 13;
const _kneeB = 14;
const _ankleB = 15;
const _toeB = 16;

const _floorY = 0.92;
const _headRadius = 0.048;

class _Painter extends CustomPainter {
  new({
    required this.data,
    required this.t,
    required this.equipment,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.prop,
  });

  final _PatternData data;
  final double t;
  final Equipment? equipment;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color prop;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset at(int joint) =>
        Offset.lerp(data.start[joint], data.end[joint], t)! * s;
    Offset pt(double x, double y) => Offset(x * s, y * s);

    final propPaint = Paint()
      ..color = prop
      ..style = PaintingStyle.fill;
    final barPaint = Paint()
      ..color = muted
      ..strokeWidth = s * 0.018
      ..strokeCap = StrokeCap.round;

    for (final p in data.props) {
      switch (p) {
        case _Floor():
          canvas.drawLine(
            pt(0.02, _floorY),
            pt(0.98, _floorY),
            Paint()
              ..color = prop
              ..strokeWidth = s * 0.012,
          );
        case _Block(:final x0, :final x1, :final y):
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(x0 * s, y * s, x1 * s, (y + 0.035) * s),
              Radius.circular(s * 0.01),
            ),
            propPaint,
          );
        case _Bar(:final y):
          canvas.drawLine(pt(0.2, y), pt(0.8, y), barPaint);
        case _Bars(:final y):
          canvas.drawLine(pt(0.3, y), pt(0.75, y), barPaint);
        case _Line(:final x0, :final y0, :final x1, :final y1):
          canvas.drawLine(
            pt(x0, y0),
            pt(x1, y1),
            Paint()
              ..color = prop
              ..strokeWidth = s * 0.035
              ..strokeCap = StrokeCap.round,
          );
      }
    }

    // Cable o banda hasta su anclaje.
    final anchor = data.anchor;
    if (anchor != null &&
        (equipment == Equipment.cable || equipment == Equipment.band)) {
      canvas.drawLine(
        at(_handA),
        anchor * s,
        Paint()
          ..color = accent
          ..strokeWidth = s * 0.008,
      );
    }

    Paint limb(Color c) => Paint()
      ..color = c
      ..strokeWidth = s * 0.03
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    void chain(List<int> joints, Paint paint) {
      final path = Path()..moveTo(at(joints.first).dx, at(joints.first).dy);
      for (final j in joints.skip(1)) {
        path.lineTo(at(j).dx, at(j).dy);
      }
      canvas.drawPath(path, paint);
    }

    // Lado lejano (atenuado en vista lateral), luego el cercano.
    final far = limb(data.front ? ink : muted.withValues(alpha: 0.6));
    final near = limb(ink);
    chain([_neck, _shoulderB, _elbowB, _handB], far);
    chain([_pelvis, _hipB, _kneeB, _ankleB, _toeB], far);
    chain([_neck, _pelvis], near);
    chain([_neck, _shoulderA, _elbowA, _handA], near);
    chain([_pelvis, _hipA, _kneeA, _ankleA, _toeA], near);
    canvas.drawCircle(at(_head), _headRadius * s, Paint()..color = ink);

    _paintEquipment(canvas, s, at);
  }

  void _paintEquipment(Canvas canvas, double s, Offset Function(int) at) {
    final fill = Paint()..color = accent;
    final stroke = Paint()
      ..color = accent
      ..strokeWidth = s * 0.016
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final hands = [at(_handA), if (data.front) at(_handB)];
    switch (equipment) {
      case Equipment.barbell || Equipment.ezBar || Equipment.smithMachine:
        if (data.front) {
          canvas.drawLine(at(_handB), at(_handA), stroke);
        } else {
          // Vista lateral: el disco de la barra.
          canvas
            ..drawCircle(at(_handA), s * 0.06, stroke)
            ..drawCircle(at(_handA), s * 0.012, fill);
        }
        if (equipment == Equipment.smithMachine) {
          final x = at(_handA).dx;
          canvas.drawLine(
            Offset(x, s * 0.04),
            Offset(x, s * _floorY),
            Paint()
              ..color = prop
              ..strokeWidth = s * 0.012,
          );
        }
      case Equipment.dumbbell:
        for (final h in hands) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: h, width: s * 0.07, height: s * 0.035),
              Radius.circular(s * 0.008),
            ),
            fill,
          );
        }
      case Equipment.kettlebell:
        for (final h in hands) {
          canvas
            ..drawCircle(h + Offset(0, s * 0.04), s * 0.03, fill)
            ..drawArc(
              Rect.fromCenter(
                center: h + Offset(0, s * 0.012),
                width: s * 0.035,
                height: s * 0.035,
              ),
              math.pi,
              math.pi,
              false,
              stroke,
            );
        }
      case Equipment.machine ||
          Equipment.cable ||
          Equipment.pullupBar ||
          Equipment.bodyweight ||
          Equipment.band ||
          Equipment.other ||
          null:
        break;
    }
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.t != t ||
      old.data != data ||
      old.equipment != equipment ||
      old.ink != ink ||
      old.accent != accent;
}
