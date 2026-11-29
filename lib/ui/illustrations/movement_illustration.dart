import 'dart:math' as math;

import 'package:ascend/domain/exercises/body_muscle.dart';
import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/ui/theme/ascend_colors.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

part 'movement_poses.g.dart';

/// Ilustración esquemática y animada de un patrón de movimiento: un maniquí
/// pasa de la posición inicial a la final y vuelve, con pausas en los
/// extremos, y ilumina los músculos que trabaja el ejercicio. Si el
/// sistema pide reducir animaciones, muestra las dos posiciones quietas,
/// una al lado de la otra.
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
    this.primary = const {},
    this.secondary = const {},
  });

  final MovementPattern pattern;
  final Equipment? equipment;

  /// Músculos que se iluminan: los principales con fuerza y los
  /// secundarios más suaves y con contorno.
  final Set<BodyMuscle> primary;
  final Set<BodyMuscle> secondary;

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
      body: Color.alphaBlend(
        scheme.onSurface.withValues(alpha: 0.13),
        scheme.surface,
      ),
      primary: widget.primary,
      secondary: widget.secondary,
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
    this.wrist = 0,
  });

  /// Vista frontal (ambos lados iguales) o lateral (lado lejano atenuado).
  final bool front;
  final List<Offset> start;
  final List<Offset> end;
  final List<_Prop> props;

  /// Punto de la polea o banda, si el patrón la usa.
  final Offset? anchor;

  /// Barrido de la muñeca en grados (±): la mano se mueve y el antebrazo
  /// no. Solo para ejercicios de antebrazo (flexión de muñeca…).
  final double wrist;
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
const _headRadius = 0.056;

// Radios del maniquí (fracción del lado del lienzo).
const _armR0 = 0.034;
const _armR1 = 0.028;
const _foreR1 = 0.022;
const _shinR0 = 0.04;
const _shinR1 = 0.027;

class _Painter extends CustomPainter {
  new({
    required this.data,
    required this.t,
    required this.equipment,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.prop,
    required this.body,
    required this.primary,
    required this.secondary,
  });

  final _PatternData data;
  final double t;
  final Equipment? equipment;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color prop;

  /// Relleno opaco del maniquí (así las partes se tapan unas a otras).
  final Color body;
  final Set<BodyMuscle> primary;
  final Set<BodyMuscle> secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset raw(int joint) =>
        Offset.lerp(data.start[joint], data.end[joint], t)! * s;
    // Con muñeca móvil, «la mano» es el puño, que gira respecto al
    // antebrazo; sin ella, es el extremo del antebrazo.
    Offset at(int joint) {
      final p = raw(joint);
      if (data.wrist == 0 || (joint != _handA && joint != _handB)) return p;
      return _fist(p, raw(joint == _handA ? _elbowA : _elbowB), s);
    }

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

    _paintMannequin(canvas, s, at, raw);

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

  // --- Maniquí ----------------------------------------------------------

  /// Hacia dónde mira la figura: +1 derecha, −1 izquierda (por el pie).
  double _facing(Offset Function(int) at) {
    final dx = at(_toeA).dx - at(_ankleA).dx;
    return dx < 0 ? -1 : 1;
  }

  /// Posición del puño: sale del extremo del antebrazo girado según el
  /// barrido de la muñeca (de −wrist a +wrist a lo largo del movimiento).
  Offset _fist(Offset hand, Offset elbow, double s) {
    final d = hand - elbow;
    if (d.distance < 1e-6) return hand;
    final u = d / d.distance;
    final angle = (t * 2 - 1) * data.wrist * math.pi / 180;
    final c = math.cos(angle);
    final sn = math.sin(angle);
    final rotated = Offset(u.dx * c - u.dy * sn, u.dx * sn + u.dy * c);
    return hand + rotated * (s * 0.055);
  }

  void _paintMannequin(
    Canvas canvas,
    double s,
    Offset Function(int) at,
    Offset Function(int) raw,
  ) {
    final front = data.front;
    final facing = _facing(at);
    final outline = ink.withValues(alpha: 0.9);
    final farBody = Color.alphaBlend(muted.withValues(alpha: 0.18), body);
    final farOutline = muted.withValues(alpha: 0.7);

    // Una parte del cuerpo: un segmento con radio inicial y final.
    _Part part(int a, int b, double r0, double r1) =>
        _Part(at(a), at(b), r0 * s, r1 * s);

    // Contorno y relleno de un grupo: primero todos los contornos y luego
    // todos los rellenos, así dentro del grupo no se ven líneas internas.
    void unit(List<_Part> parts, Color fill, Color line) {
      final lineWidth = s * 0.011;
      final stroke = Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth * 2
        ..strokeJoin = StrokeJoin.round;
      // Un borde fino del mismo color tapa las costuras entre formas.
      final paint = Paint()
        ..color = fill
        ..style = PaintingStyle.fill;
      final seam = Paint()
        ..color = fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.004;
      for (final p in parts) {
        for (final shape in p.shapes) {
          canvas.drawPath(shape, stroke);
        }
      }
      for (final p in parts) {
        for (final shape in p.shapes) {
          canvas
            ..drawPath(shape, paint)
            ..drawPath(shape, seam);
        }
      }
    }

    final torsoR0 = front ? 0.078 : 0.064;
    final torsoR1 = front ? 0.062 : 0.058;
    final thighR = front ? 0.052 : 0.056;
    final torso = [
      part(_neck, _pelvis, torsoR0, torsoR1),
      _Part(at(_neck), at(_head), s * 0.026, s * 0.026),
      _Part(at(_head), at(_head), _headRadius * s, _headRadius * s),
    ];

    List<_Part> arm(int sh, int el, int ha) => [
      part(sh, el, _armR0, _armR1),
      _Part(raw(el), raw(ha), _armR1 * s, _foreR1 * s),
      if (data.wrist != 0) _Part(raw(ha), at(ha), _foreR1 * s, s * 0.02),
      _Part(at(ha), at(ha), s * 0.027, s * 0.027),
    ];
    List<_Part> leg(int hip, int kn, int an, int toe) => [
      part(hip, kn, thighR, _shinR0),
      part(kn, an, _shinR0, _shinR1),
      part(an, toe, 0.026, 0.021),
    ];

    final dim = front ? 1.0 : 0.55;
    final farFill = front ? body : farBody;
    final farLine = front ? outline : farOutline;

    // De atrás hacia delante: pierna y brazo lejanos, pierna cercana,
    // tronco (cubre las caderas) y brazo cercano.
    unit(leg(_hipB, _kneeB, _ankleB, _toeB), farFill, farLine);
    _legMuscles(canvas, s, at, _hipB, _kneeB, _ankleB, facing, dim, thighR);
    unit(arm(_shoulderB, _elbowB, _handB), farFill, farLine);
    _armMuscles(canvas, s, raw, _shoulderB, _elbowB, _handB, facing, dim);

    unit(leg(_hipA, _kneeA, _ankleA, _toeA), body, outline);
    _legMuscles(canvas, s, at, _hipA, _kneeA, _ankleA, facing, 1, thighR);

    unit(torso, body, outline);
    _torsoMuscles(canvas, s, at, facing, torsoR0, torsoR1);
    _glutes(canvas, s, at, facing, thighR, 1);

    unit(arm(_shoulderA, _elbowA, _handA), body, outline);
    _armMuscles(canvas, s, raw, _shoulderA, _elbowA, _handA, facing, 1);
  }

  /// 0 = ninguno, 1 = secundario, 2 = principal.
  int _level(BodyMuscle m) =>
      primary.contains(m) ? 2 : (secondary.contains(m) ? 1 : 0);

  /// Ilumina una zona elíptica a lo largo del segmento [a]→[b], entre las
  /// fracciones [f0] y [f1], desplazada [offset] radios hacia [side]
  /// (+1 frente del cuerpo, −1 espalda, 0 centro) y con [thickness] radios
  /// de grosor. [r0]/[r1] son los radios del segmento (ya en píxeles).
  void _glow(
    Canvas canvas,
    BodyMuscle muscle,
    Offset a,
    Offset b, {
    required double r0,
    required double r1,
    required double f0,
    required double f1,
    required double side,
    required double offset,
    required double thickness,
    required double facing,
    required double alphaScale,
  }) {
    final level = _level(muscle);
    if (level == 0) return;
    final delta = b - a;
    final len = delta.distance;
    if (len < 1e-6) return;
    final d = delta / len;
    // Normal «hacia el frente del cuerpo»: la que más mira hacia donde
    // mira la figura; si el segmento es casi horizontal, la de arriba.
    var n = Offset(-d.dy, d.dx);
    final dot = n.dx * facing;
    if (dot.abs() < 0.35) {
      if (n.dy > 0) n = -n;
    } else if (dot < 0) {
      n = -n;
    }
    final f = (f0 + f1) / 2;
    final r = r0 + (r1 - r0) * f;
    // En vista frontal no hay «frente» ni «espalda»: se dibuja centrado.
    final lateral = data.front ? 0.0 : side * offset * r;
    final center = Offset.lerp(a, b, f)! + n * lateral;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: len * (f1 - f0),
      height: r * 2 * thickness,
    );
    final isPrimary = level == 2;
    final fill = Paint()
      ..color = accent.withValues(alpha: (isPrimary ? 0.95 : 0.4) * alphaScale);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(math.atan2(d.dy, d.dx))
      ..drawOval(rect, fill);
    if (!isPrimary) {
      canvas.drawOval(
        rect,
        Paint()
          ..color = accent.withValues(alpha: 0.85 * alphaScale)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.14,
      );
    }
    canvas.restore();
  }

  void _torsoMuscles(
    Canvas canvas,
    double s,
    Offset Function(int) at,
    double facing,
    double r0,
    double r1,
  ) {
    final a = at(_neck);
    final b = at(_pelvis);
    void glow(
      BodyMuscle m,
      double f0,
      double f1,
      double side,
      double offset,
      double thickness,
    ) => _glow(
      canvas,
      m,
      a,
      b,
      r0: r0 * s,
      r1: r1 * s,
      f0: f0,
      f1: f1,
      side: side,
      offset: offset,
      thickness: thickness,
      facing: facing,
      alphaScale: 1,
    );
    glow(BodyMuscle.chest, 0.1, 0.45, 1, 0.42, 0.72);
    glow(BodyMuscle.core, 0.47, 0.97, 1, 0.38, 0.7);
    glow(BodyMuscle.lats, 0.15, 0.68, -1, 0.42, 0.72);
    glow(BodyMuscle.traps, 0, 0.3, -1, 0.4, 0.75);
  }

  void _armMuscles(
    Canvas canvas,
    double s,
    Offset Function(int) at,
    int sh,
    int el,
    int ha,
    double facing,
    double alpha,
  ) {
    final shoulder = at(sh);
    final elbow = at(el);
    final hand = at(ha);
    void upper(
      BodyMuscle m,
      double f0,
      double f1,
      double side,
      double offset,
      double thickness,
    ) => _glow(
      canvas,
      m,
      shoulder,
      elbow,
      r0: s * _armR0,
      r1: s * _armR1,
      f0: f0,
      f1: f1,
      side: side,
      offset: offset,
      thickness: thickness,
      facing: facing,
      alphaScale: alpha,
    );
    upper(BodyMuscle.frontDelt, 0, 0.34, 1, 0.3, 1.15);
    upper(BodyMuscle.sideDelt, 0, 0.34, 0, 0, 1.2);
    upper(BodyMuscle.rearDelt, 0, 0.34, -1, 0.3, 1.15);
    upper(BodyMuscle.biceps, 0.25, 0.88, 1, 0.3, 0.78);
    upper(BodyMuscle.triceps, 0.25, 0.88, -1, 0.3, 0.78);
    _glow(
      canvas,
      BodyMuscle.forearms,
      elbow,
      hand,
      r0: s * _armR1,
      r1: s * _foreR1,
      f0: 0.08,
      f1: 0.82,
      side: 0,
      offset: 0,
      thickness: 0.95,
      facing: facing,
      alphaScale: alpha,
    );
  }

  /// Los glúteos se dibujan después del tronco, que cubre la cadera.
  void _glutes(
    Canvas canvas,
    double s,
    Offset Function(int) at,
    double facing,
    double thighR,
    double alpha,
  ) => _glow(
    canvas,
    BodyMuscle.glutes,
    at(_hipA),
    at(_kneeA),
    r0: s * thighR,
    r1: s * _shinR0,
    f0: 0,
    f1: 0.34,
    side: -1,
    offset: 0.5,
    thickness: 1.15,
    facing: facing,
    alphaScale: alpha,
  );

  void _legMuscles(
    Canvas canvas,
    double s,
    Offset Function(int) at,
    int hip,
    int kn,
    int an,
    double facing,
    double alpha,
    double thighR,
  ) {
    final h = at(hip);
    final k = at(kn);
    final a = at(an);
    void thigh(
      BodyMuscle m,
      double f0,
      double f1,
      double side,
      double offset,
      double thickness,
    ) => _glow(
      canvas,
      m,
      h,
      k,
      r0: s * thighR,
      r1: s * _shinR0,
      f0: f0,
      f1: f1,
      side: side,
      offset: offset,
      thickness: thickness,
      facing: facing,
      alphaScale: alpha,
    );
    thigh(BodyMuscle.quads, 0.12, 0.93, 1, 0.34, 0.8);
    thigh(BodyMuscle.hamstrings, 0.12, 0.93, -1, 0.34, 0.8);
    thigh(BodyMuscle.glutes, 0, 0.34, -1, 0.5, 1.15);
    thigh(BodyMuscle.adductors, 0.1, 0.62, 0, 0, 0.5);
    _glow(
      canvas,
      BodyMuscle.calves,
      k,
      a,
      r0: s * _shinR0,
      r1: s * _shinR1,
      f0: 0.08,
      f1: 0.66,
      side: -1,
      offset: 0.4,
      thickness: 0.85,
      facing: facing,
      alphaScale: alpha,
    );
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.t != t ||
      old.data != data ||
      old.equipment != equipment ||
      old.ink != ink ||
      old.accent != accent ||
      old.body != body ||
      !setEquals(old.primary, primary) ||
      !setEquals(old.secondary, secondary);
}

/// Un segmento del cuerpo: cápsula entre dos puntos con radio inicial y
/// final (en píxeles). Con los dos puntos iguales es un círculo. Se compone
/// de formas sueltas (dos círculos y un trapecio) que se dibujan por
/// separado: en un mismo trazado, el sentido de giro opuesto del trapecio
/// dejaría huecos al rellenar.
final class _Part {
  new(this.a, this.b, this.r0, this.r1) {
    shapes = [
      Path()..addOval(Rect.fromCircle(center: a, radius: r0)),
      Path()..addOval(Rect.fromCircle(center: b, radius: r1)),
    ];
    final delta = b - a;
    if (delta.distance > 1e-6) {
      final d = delta / delta.distance;
      final n = Offset(-d.dy, d.dx);
      shapes.add(
        Path()
          ..addPolygon([a + n * r0, b + n * r1, b - n * r1, a - n * r0], true),
      );
    }
  }

  final Offset a;
  final Offset b;
  final double r0;
  final double r1;
  late final List<Path> shapes;
}
