import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/mood_entry.dart';
import '../theme/palette.dart';

/// Pip's face. Follows the person's inner weather; never reflects test
/// results — a flagged signal must not make the companion look upset.
enum PipMood {
  bright,
  happy,
  okay,
  low,
  worried,

  /// Eyes closed, soft smile — for breathing and calm moments.
  calm;

  static PipMood fromWeather(Weather? w) => switch (w) {
        null => PipMood.happy,
        Weather.sunny => PipMood.bright,
        Weather.partly => PipMood.happy,
        Weather.cloudy => PipMood.okay,
        Weather.rainy => PipMood.low,
        Weather.stormy => PipMood.worried,
      };
}

/// Pip — NeuroTrack's companion: a little seedling with a soft, glossy
/// body. Its sprout grows as NeuroTrack learns your normal ([growth] 0…1,
/// the 14-day learning period) and blooms once your baseline is ready.
/// Gently bobs, sways and blinks; still under reduced motion.
class Pip extends StatefulWidget {
  const Pip({
    super.key,
    this.size = 120,
    this.mood = PipMood.happy,
    this.growth = 1,
    this.bloom = false,
    this.animate = true,
    this.semanticLabel,
  });

  final double size;
  final PipMood mood;
  final double growth;
  final bool bloom;
  final bool animate;
  final String? semanticLabel;

  @override
  State<Pip> createState() => _PipState();
}

class _PipState extends State<Pip> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 8400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Pip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.animate && !context.reduceMotion;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.semanticLabel;
    final pip = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // 8.4 s loop: two slow bobs, one sway, a blink at 3.6 s and 7.8 s.
          final t = _c.value;
          final ms = t * 8400;
          final blinking = (ms > 3600 && ms < 3740) || (ms > 7800 && ms < 7940);
          return CustomPaint(
            size: Size.square(widget.size),
            painter: PipPainter(
              mood: widget.mood,
              growth: widget.growth.clamp(0.0, 1.0),
              bloom: widget.bloom,
              bob: math.sin(t * 4 * math.pi),
              sway: math.sin(t * 2 * math.pi),
              blink: blinking,
            ),
          );
        },
      ),
    );
    return label == null ? ExcludeSemantics(child: pip) : Semantics(label: label, image: true, child: pip);
  }
}

class PipPainter extends CustomPainter {
  PipPainter({
    required this.mood,
    required this.growth,
    required this.bloom,
    this.bob = 0,
    this.sway = 0,
    this.blink = false,
  });

  final PipMood mood;
  final double growth;
  final bool bloom;

  /// −1…1 offsets for the idle animation.
  final double bob;
  final double sway;
  final bool blink;

  static const _ink = Color(0xFF2A2F45);
  static const _blush = Color(0xFFFF9DB1);
  static const _leafLight = Color(0xFF9BE6AE);
  static const _leafDeep = Color(0xFF2E9E5C);
  static const _stem = Color(0xFF3FA662);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    // Ground shadow stays put while Pip bobs, shrinking a touch as it rises.
    final lift = bob * s * 0.012;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.955), width: s * (0.62 + bob * 0.02), height: s * 0.07),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025),
    );
    canvas.translate(0, -lift.abs());

    final body = Rect.fromLTRB(s * 0.11, s * 0.36, s * 0.89, s * 0.95);
    _paintSprout(canvas, s, Offset(s * 0.5, body.top + s * 0.012));
    _paintBody(canvas, s, body);
    _paintFace(canvas, s);
    canvas.restore();
  }

  void _paintBody(Canvas canvas, double s, Rect body) {
    final shape = RRect.fromRectAndCorners(
      body,
      topLeft: Radius.elliptical(s * 0.39, s * 0.34),
      topRight: Radius.elliptical(s * 0.39, s * 0.34),
      bottomLeft: Radius.elliptical(s * 0.33, s * 0.22),
      bottomRight: Radius.elliptical(s * 0.33, s * 0.22),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.5),
          radius: 1.05,
          colors: [Colors.white, Color(0xFFFFF7E9), Color(0xFFEFDFC4)],
          stops: [0, 0.55, 1],
        ).createShader(body),
    );
    // Warm shade along the bottom and a glossy highlight up top.
    canvas.save();
    canvas.clipRRect(shape);
    final lower = Rect.fromLTRB(body.left, body.top + body.height * 0.6, body.right, body.bottom);
    canvas.drawRect(
      lower,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFD9BE94).withValues(alpha: 0), const Color(0xFFD9BE94).withValues(alpha: 0.28)],
        ).createShader(lower),
    );
    canvas.restore();
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.31, s * 0.47), width: s * 0.17, height: s * 0.09),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.012),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = const Color(0xFFE2CDA8).withValues(alpha: 0.6),
    );
  }

  void _paintSprout(Canvas canvas, double s, Offset base) {
    final g = growth;
    final lean = sway * 0.06;
    final height = s * (0.08 + 0.15 * g);
    final tip = base + Offset(math.sin(lean) * height, -math.cos(lean) * height);
    final stem = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(base.dx + s * 0.03, base.dy - height * 0.55, tip.dx, tip.dy);
    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.03
        ..strokeCap = StrokeCap.round
        ..color = _stem,
    );

    // Two leaves. Once in bloom they sit a little lower on the stem.
    final leafAt = bloom ? Offset.lerp(base, tip, 0.62)! : tip;
    final length = s * (0.12 + 0.11 * g);
    for (final side in [-1.0, 1.0]) {
      final angle = side * (0.78 + 0.08 * sway * side) + lean - math.pi / 2;
      _leaf(canvas, leafAt, angle, length, s);
    }
    if (bloom) _flower(canvas, tip, s);
  }

  void _leaf(Canvas canvas, Offset at, double angle, double length, double s) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle + math.pi / 2);
    final w = length * 0.56;
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(w, -length * 0.42, 0, -length)
      ..quadraticBezierTo(-w, -length * 0.42, 0, 0)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [_leafLight, _leafDeep],
        ).createShader(Rect.fromLTWH(-w, -length, w * 2, length)),
    );
    canvas.drawLine(
      Offset(0, -length * 0.12),
      Offset(0, -length * 0.82),
      Paint()
        ..strokeWidth = s * 0.008
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.restore();
  }

  void _flower(Canvas canvas, Offset c, double s) {
    final r = s * 0.06;
    final petal = Paint()
      ..shader = const RadialGradient(colors: [Color(0xFFFFD1DF), Color(0xFFF27BA0)]).createShader(Rect.fromCircle(center: c, radius: r * 2.2));
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 - math.pi / 2 + sway * 0.05;
      final pc = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawCircle(pc, r * 0.82, petal);
    }
    canvas.drawCircle(c, r * 0.62, Paint()..color = const Color(0xFFFFD27A));
    canvas.drawCircle(c + Offset(-r * 0.18, -r * 0.2), r * 0.2, Paint()..color = Colors.white.withValues(alpha: 0.7));
  }

  void _paintFace(Canvas canvas, double s) {
    final ink = Paint()..color = _ink;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.024
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _ink;
    final left = Offset(s * 0.375, s * 0.655);
    final right = Offset(s * 0.625, s * 0.655);

    // Cheeks.
    for (final x in [0.27, 0.73]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s * x, s * 0.745), width: s * 0.11, height: s * 0.06),
        Paint()
          ..color = _blush.withValues(alpha: mood == PipMood.bright ? 0.75 : 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.01),
      );
    }

    // Eyes.
    final closedHappy = mood == PipMood.bright;
    final closedCalm = mood == PipMood.calm;
    for (final e in [left, right]) {
      if (closedHappy) {
        canvas.drawPath(
          Path()
            ..moveTo(e.dx - s * 0.042, e.dy + s * 0.012)
            ..quadraticBezierTo(e.dx, e.dy - s * 0.045, e.dx + s * 0.042, e.dy + s * 0.012),
          line,
        );
      } else if (closedCalm || blink) {
        canvas.drawPath(
          Path()
            ..moveTo(e.dx - s * 0.04, e.dy - s * 0.004)
            ..quadraticBezierTo(e.dx, e.dy + s * 0.032, e.dx + s * 0.04, e.dy - s * 0.004),
          line,
        );
      } else {
        final look = mood == PipMood.low ? s * 0.012 : 0.0;
        canvas.drawOval(Rect.fromCenter(center: e + Offset(0, look), width: s * 0.078, height: s * 0.092), ink);
        canvas.drawCircle(e + Offset(s * 0.014, -s * 0.018 + look), s * 0.017, Paint()..color = Colors.white);
        canvas.drawCircle(e + Offset(-s * 0.012, s * 0.014 + look), s * 0.007, Paint()..color = Colors.white.withValues(alpha: 0.7));
      }
    }

    // Worried brows, inner ends raised.
    if (mood == PipMood.worried) {
      final brow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.018
        ..strokeCap = StrokeCap.round
        ..color = _ink;
      canvas.drawLine(Offset(s * 0.33, s * 0.585), Offset(s * 0.405, s * 0.565), brow);
      canvas.drawLine(Offset(s * 0.595, s * 0.565), Offset(s * 0.67, s * 0.585), brow);
    }

    // Mouth.
    final m = Offset(s * 0.5, s * 0.745);
    switch (mood) {
      case PipMood.bright:
        final open = Path()
          ..moveTo(m.dx - s * 0.055, m.dy - s * 0.012)
          ..quadraticBezierTo(m.dx, m.dy + s * 0.075, m.dx + s * 0.055, m.dy - s * 0.012)
          ..close();
        canvas.drawPath(open, ink);
        canvas.save();
        canvas.clipPath(open);
        canvas.drawOval(Rect.fromCenter(center: m + Offset(0, s * 0.036), width: s * 0.06, height: s * 0.04), Paint()..color = const Color(0xFFFF8FA6));
        canvas.restore();
      case PipMood.happy || PipMood.calm:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.045, m.dy - s * 0.008)
            ..quadraticBezierTo(m.dx, m.dy + s * 0.04, m.dx + s * 0.045, m.dy - s * 0.008),
          line,
        );
      case PipMood.okay:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.03, m.dy + s * 0.002)
            ..quadraticBezierTo(m.dx, m.dy + s * 0.016, m.dx + s * 0.03, m.dy + s * 0.002),
          line,
        );
      case PipMood.low:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.032, m.dy + s * 0.02)
            ..quadraticBezierTo(m.dx, m.dy - s * 0.008, m.dx + s * 0.032, m.dy + s * 0.02),
          line,
        );
      case PipMood.worried:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.04, m.dy + s * 0.012)
            ..cubicTo(m.dx - s * 0.015, m.dy - s * 0.012, m.dx + s * 0.015, m.dy + s * 0.032, m.dx + s * 0.04, m.dy + s * 0.008),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(PipPainter old) =>
      old.mood != mood ||
      old.growth != growth ||
      old.bloom != bloom ||
      old.bob != bob ||
      old.sway != sway ||
      old.blink != blink;
}
