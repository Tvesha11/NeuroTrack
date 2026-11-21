import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/mood_entry.dart';
import '../theme/palette.dart';

/// The companion's name in all copy. Jugnu is Hindi for firefly.
const companionName = 'Jugnu';

/// The companion's face. Follows the person's inner weather; never reflects
/// test results — a flagged signal must not make the companion look upset.
enum CompanionMood {
  bright,
  happy,
  okay,
  low,
  worried,

  /// Eyes closed, soft smile, wings still — for breathing and calm moments.
  calm;

  static CompanionMood fromWeather(Weather? w) => switch (w) {
        null => CompanionMood.happy,
        Weather.sunny => CompanionMood.bright,
        Weather.partly => CompanionMood.happy,
        Weather.cloudy => CompanionMood.okay,
        Weather.rainy => CompanionMood.low,
        Weather.stormy => CompanionMood.worried,
      };
}

/// Jugnu — NeuroTrack's companion: a little firefly in a hood the colours of
/// the logo, whose lantern is the logo's spark. Its light grows as NeuroTrack
/// learns your normal ([growth] 0…1, the 14-day learning period) and its
/// antennae light up once your baseline is ready ([lit]).
/// Hovers, flutters, glows and blinks; still under reduced motion.
class Companion extends StatefulWidget {
  const Companion({
    super.key,
    this.size = 120,
    this.mood = CompanionMood.happy,
    this.growth = 1,
    this.lit = false,
    this.animate = true,
    this.semanticLabel,
  });

  final double size;
  final CompanionMood mood;
  final double growth;
  final bool lit;
  final bool animate;
  final String? semanticLabel;

  @override
  State<Companion> createState() => _CompanionState();
}

class _CompanionState extends State<Companion> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 8400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Companion oldWidget) {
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
    final art = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // 8.4 s loop: two slow hovers, one sway, three lantern breaths,
          // a soft wing flutter and a blink at 3.6 s and 7.8 s.
          final t = _c.value;
          final ms = t * 8400;
          final blinking = (ms > 3600 && ms < 3740) || (ms > 7800 && ms < 7940);
          return CustomPaint(
            size: Size.square(widget.size),
            painter: CompanionPainter(
              mood: widget.mood,
              growth: widget.growth.clamp(0.0, 1.0),
              lit: widget.lit,
              bob: math.sin(t * 4 * math.pi),
              sway: math.sin(t * 2 * math.pi),
              flutter: math.sin(t * 2 * math.pi * 32),
              pulse: math.sin(t * 2 * math.pi * 3),
              drift: t,
              blink: blinking,
            ),
          );
        },
      ),
    );
    return label == null ? ExcludeSemantics(child: art) : Semantics(label: label, image: true, child: art);
  }
}

class CompanionPainter extends CustomPainter {
  CompanionPainter({
    required this.mood,
    required this.growth,
    required this.lit,
    this.bob = 0,
    this.sway = 0,
    this.flutter = 0,
    this.pulse = 0,
    this.drift = 0.35,
    this.blink = false,
  });

  final CompanionMood mood;
  final double growth;
  final bool lit;

  /// −1…1 offsets for the idle animation.
  final double bob;
  final double sway;
  final double flutter;
  final double pulse;

  /// 0…1 loop phase for the motes of light rising off the lantern.
  final double drift;
  final bool blink;

  static const _ink = Color(0xFF1F2A44);
  static const _blush = Color(0xFFFF9DB1);
  static const _hood = [Color(0xFF6CB4F6), Color(0xFF3F8EDD), Color(0xFF2CA68A)];
  static const _hoodEdge = Color(0xFF2A6CAD);
  static const _face = [Color(0xFFF6FBFF), Color(0xFFDDEEF9)];
  static const _glow = Color(0xFFE6FF7A);
  static const _lanternLit = [Color(0xFFFFFFF0), Color(0xFFF2FF9A), Color(0xFFBFE646)];
  static const _lanternDim = [Color(0xFFFBFCEB), Color(0xFFE7EFC2), Color(0xFFC3D48F)];

  /// Lantern strength: a faint glow on day one, full once the baseline is learned.
  double get _light => 0.3 + 0.7 * growth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    // Jugnu hovers: the shadow and the lantern's pool of light stay on the
    // ground, softening a touch as it rises.
    final rise = 0.5 + 0.5 * bob;
    final ground = Offset(s * 0.5, s * 0.955);
    final pool = Rect.fromCenter(center: ground, width: s * 0.72, height: s * 0.13);
    canvas.drawOval(
      pool,
      Paint()..shader = RadialGradient(colors: [_glow.withValues(alpha: 0.22 * _light), _glow.withValues(alpha: 0)]).createShader(pool),
    );
    canvas.drawOval(
      Rect.fromCenter(center: ground, width: s * (0.34 - rise * 0.05), height: s * 0.05),
      Paint()
        ..color = const Color(0xFF16304A).withValues(alpha: 0.12 - rise * 0.035)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.018),
    );

    canvas.translate(sway * s * 0.012, -rise * s * 0.035);
    canvas.translate(s * 0.5, s * 0.5);
    canvas.rotate(sway * 0.035);
    canvas.translate(-s * 0.5, -s * 0.5);

    final head = Offset(s * 0.5, s * 0.43);
    final lantern = Offset(s * 0.5, s * 0.73);
    _halo(canvas, s, lantern);
    _motes(canvas, s, lantern);
    _wings(canvas, s, head);
    _lantern(canvas, s, lantern);
    _antennae(canvas, s, head);
    _head(canvas, s, head);
    _hands(canvas, s, lantern);
    _paintFace(canvas, s, head);
    if (lit && s >= 72) _sparkles(canvas, s);
    canvas.restore();
  }

  void _halo(Canvas canvas, double s, Offset c) {
    final strength = _light * (0.88 + 0.12 * pulse);
    final r = s * 0.34;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [_glow.withValues(alpha: 0.6 * strength), _glow.withValues(alpha: 0.2 * strength), _glow.withValues(alpha: 0)],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _wings(Canvas canvas, double s, Offset head) {
    // An upper and a lower wing each side, behind the hood. They flutter by
    // tilting and narrowing; calm Jugnu holds them still.
    final beat = mood == CompanionMood.calm ? flutter * 0.25 : flutter;
    for (final side in [-1.0, 1.0]) {
      for (final (dx, dy, w, h, angle) in const [(0.17, -0.05, 0.27, 0.16, -0.48), (0.16, 0.08, 0.2, 0.12, 0.3)]) {
        canvas.save();
        canvas.translate(head.dx + side * s * dx, head.dy + s * dy);
        canvas.rotate(side * (angle - beat * 0.1));
        final rect = Rect.fromCenter(center: Offset(side * s * w * 0.46, 0), width: s * w, height: s * h * (1 - 0.16 * beat.abs()));
        canvas.drawOval(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: 0.9), const Color(0xFFC7E6FB).withValues(alpha: 0.6), const Color(0xFFCDF3E2).withValues(alpha: 0.55)],
              stops: const [0, 0.55, 1],
            ).createShader(rect),
        );
        canvas.drawOval(
          Rect.fromCenter(center: rect.center + Offset(side * rect.width * 0.12, -rect.height * 0.18), width: rect.width * 0.42, height: rect.height * 0.22),
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
        canvas.drawOval(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.008
            ..color = const Color(0xFF8DBFE6).withValues(alpha: 0.9),
        );
        canvas.drawLine(
          Offset(rect.left + rect.width * 0.18, rect.center.dy),
          Offset(rect.right - rect.width * 0.18, rect.center.dy),
          Paint()
            ..strokeWidth = s * 0.006
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF8DBFE6).withValues(alpha: 0.55),
        );
        canvas.restore();
      }
    }
  }

  void _lantern(Canvas canvas, double s, Offset c) {
    final scale = 0.9 + 0.1 * growth;
    final w = s * 0.29 * scale;
    final h = s * 0.27 * scale;
    final rect = Rect.fromCenter(center: c, width: w, height: h);
    final shape = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.elliptical(w / 2, h * 0.42),
      topRight: Radius.elliptical(w / 2, h * 0.42),
      bottomLeft: Radius.elliptical(w / 2, h * 0.58),
      bottomRight: Radius.elliptical(w / 2, h * 0.58),
    );
    final colors = [for (var i = 0; i < 3; i++) Color.lerp(_lanternDim[i], _lanternLit[i], growth)!];
    canvas.drawRRect(
      shape,
      Paint()..shader = RadialGradient(center: const Alignment(0, 0.3), radius: 0.85, colors: colors, stops: const [0, 0.5, 1]).createShader(rect),
    );
    // Body segments across the top, and a glint.
    canvas.save();
    canvas.clipRRect(shape);
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF8FAF2E).withValues(alpha: 0.4);
    for (final y in [0.3, 0.48]) {
      final at = rect.top + h * y;
      canvas.drawPath(
        Path()
          ..moveTo(rect.left, at - h * 0.04)
          ..quadraticBezierTo(rect.center.dx, at + h * 0.08, rect.right, at - h * 0.04),
        band,
      );
    }
    // The light itself: a bright core low in the lantern.
    final core = Rect.fromCenter(center: c + Offset(0, h * 0.18), width: w * 0.8, height: h * 0.6);
    canvas.drawOval(
      core,
      Paint()..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.75 * growth), Colors.white.withValues(alpha: 0)]).createShader(core),
    );
    canvas.restore();
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-w * 0.24, h * 0.06), width: w * 0.14, height: h * 0.2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.006),
    );
  }

  /// Two little hands hugging the lantern, as if carrying its light.
  void _hands(Canvas canvas, double s, Offset lantern) {
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(lantern.dx + side * s * 0.142, lantern.dy + s * 0.01);
      canvas.rotate(side * 1.05);
      final hand = Rect.fromCenter(center: Offset.zero, width: s * 0.062, height: s * 0.04);
      canvas.drawOval(hand, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4F9BE6), _hoodEdge]).createShader(hand));
      canvas.drawCircle(Offset(-s * 0.008, -s * 0.008), s * 0.007, Paint()..color = Colors.white.withValues(alpha: 0.55));
      canvas.restore();
    }
  }

  /// Three motes of light drifting up from the lantern and fading.
  void _motes(Canvas canvas, double s, Offset lantern) {
    if (growth <= 0.05) return;
    for (var i = 0; i < 3; i++) {
      final t = (drift * 2 + i / 3) % 1;
      final fade = math.sin(t * math.pi);
      final x = lantern.dx + s * (i - 1) * 0.1 + math.sin((t + i) * 2 * math.pi) * s * 0.025;
      final y = lantern.dy + s * 0.05 - t * s * 0.42;
      final c = Offset(x, y);
      canvas.drawCircle(c, s * 0.028, Paint()..shader = RadialGradient(colors: [_glow.withValues(alpha: 0.5 * fade * _light), _glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: s * 0.028)));
      canvas.drawCircle(c, s * 0.008, Paint()..color = const Color(0xFFF7FFC9).withValues(alpha: 0.9 * fade));
    }
  }

  void _antennae(Canvas canvas, double s, Offset head) {
    // They perk up on bright days and droop on low ones.
    final (up, out) = switch (mood) {
      CompanionMood.bright => (0.03, 0.0),
      CompanionMood.low => (-0.06, 0.04),
      CompanionMood.worried => (-0.025, 0.02),
      _ => (0.0, 0.0),
    };
    final stalk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02
      ..strokeCap = StrokeCap.round
      ..color = _hoodEdge;
    for (final side in [-1.0, 1.0]) {
      final base = head + Offset(side * s * 0.07, -s * 0.2);
      final tip = head + Offset(side * s * (0.16 + out) + sway * s * 0.008, -s * (0.35 + up));
      final ctrl = head + Offset(side * s * 0.05, -s * (0.36 + up * 0.5));
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy),
        stalk,
      );
      if (lit) {
        final r = s * 0.065 * (0.9 + 0.1 * pulse);
        canvas.drawCircle(tip, r, Paint()..shader = RadialGradient(colors: [_glow.withValues(alpha: 0.75), _glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: tip, radius: r)));
        canvas.drawCircle(tip, s * 0.027, Paint()..color = const Color(0xFFF7FFC4));
      } else {
        canvas.drawCircle(tip, s * 0.026, Paint()..color = _hoodEdge);
        canvas.drawCircle(tip + Offset(-s * 0.008, -s * 0.008), s * 0.009, Paint()..color = Colors.white.withValues(alpha: 0.6));
      }
    }
  }

  void _head(Canvas canvas, double s, Offset c) {
    final r = s * 0.25;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c + Offset(0, s * 0.02),
      r,
      Paint()
        ..color = const Color(0xFF14325A).withValues(alpha: 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
    );
    canvas.drawCircle(c, r, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _hood).createShader(rect));

    // The face peeks out of the hood.
    final face = Rect.fromCenter(center: c + Offset(0, s * 0.035), width: s * 0.4, height: s * 0.33);
    canvas.drawOval(
      face.inflate(s * 0.006),
      Paint()
        ..color = const Color(0xFF173C6B).withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.008),
    );
    canvas.drawOval(face, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _face).createShader(face));
    canvas.drawOval(
      face.deflate(s * 0.006),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.006
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Colors.white.withValues(alpha: 0)]).createShader(face),
    );

    // The lantern lights the hood from below.
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final under = Rect.fromCenter(center: c + Offset(0, r * 1.05), width: r * 2.2, height: r * 1.1);
    canvas.drawOval(
      under,
      Paint()..shader = RadialGradient(colors: [_glow.withValues(alpha: 0.55 * _light * (0.9 + 0.1 * pulse)), _glow.withValues(alpha: 0)]).createShader(under),
    );
    canvas.restore();

    // Gloss on the hood and a soft rim.
    canvas.save();
    canvas.translate(c.dx - s * 0.115, c.dy - s * 0.165);
    canvas.rotate(-0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 0.13, height: s * 0.05),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.008),
    );
    canvas.restore();
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = _hoodEdge.withValues(alpha: 0.45),
    );
  }

  void _paintFace(Canvas canvas, double s, Offset c) {
    final ink = Paint()..color = _ink;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _ink;
    final left = c + Offset(-s * 0.08, s * 0.03);
    final right = c + Offset(s * 0.08, s * 0.03);

    // Cheeks.
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: c + Offset(side * s * 0.13, s * 0.09), width: s * 0.075, height: s * 0.042),
        Paint()
          ..color = _blush.withValues(alpha: mood == CompanionMood.bright ? 0.8 : 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.008),
      );
    }

    // Eyes.
    for (final e in [left, right]) {
      if (mood == CompanionMood.bright) {
        canvas.drawPath(
          Path()
            ..moveTo(e.dx - s * 0.034, e.dy + s * 0.01)
            ..quadraticBezierTo(e.dx, e.dy - s * 0.036, e.dx + s * 0.034, e.dy + s * 0.01),
          line,
        );
      } else if (mood == CompanionMood.calm || blink) {
        canvas.drawPath(
          Path()
            ..moveTo(e.dx - s * 0.032, e.dy - s * 0.004)
            ..quadraticBezierTo(e.dx, e.dy + s * 0.026, e.dx + s * 0.032, e.dy - s * 0.004),
          line,
        );
      } else {
        final look = mood == CompanionMood.low ? s * 0.01 : 0.0;
        final eye = Rect.fromCenter(center: e + Offset(0, look), width: s * 0.068, height: s * 0.082);
        canvas.drawOval(eye, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_ink, Color(0xFF2E4A7A)]).createShader(eye));
        canvas.drawOval(
          Rect.fromCenter(center: e + Offset(0, s * 0.024 + look), width: s * 0.04, height: s * 0.016),
          Paint()..color = const Color(0xFF7FB8F0).withValues(alpha: 0.55),
        );
        canvas.drawCircle(e + Offset(s * 0.013, -s * 0.016 + look), s * 0.0155, Paint()..color = Colors.white);
        canvas.drawCircle(e + Offset(-s * 0.012, s * 0.01 + look), s * 0.0065, Paint()..color = Colors.white.withValues(alpha: 0.85));
      }
    }

    // Worried brows, inner ends raised.
    if (mood == CompanionMood.worried) {
      final brow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.015
        ..strokeCap = StrokeCap.round
        ..color = _ink;
      canvas.drawLine(c + Offset(-s * 0.115, -s * 0.03), c + Offset(-s * 0.055, -s * 0.045), brow);
      canvas.drawLine(c + Offset(s * 0.055, -s * 0.045), c + Offset(s * 0.115, -s * 0.03), brow);
    }

    // Mouth.
    final m = c + Offset(0, s * 0.092);
    switch (mood) {
      case CompanionMood.bright:
        final open = Path()
          ..moveTo(m.dx - s * 0.044, m.dy - s * 0.01)
          ..quadraticBezierTo(m.dx, m.dy + s * 0.06, m.dx + s * 0.044, m.dy - s * 0.01)
          ..close();
        canvas.drawPath(open, ink);
        canvas.save();
        canvas.clipPath(open);
        canvas.drawOval(Rect.fromCenter(center: m + Offset(0, s * 0.029), width: s * 0.048, height: s * 0.032), Paint()..color = const Color(0xFFFF8FA6));
        canvas.restore();
      case CompanionMood.happy || CompanionMood.calm:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.036, m.dy - s * 0.006)
            ..quadraticBezierTo(m.dx, m.dy + s * 0.032, m.dx + s * 0.036, m.dy - s * 0.006),
          line,
        );
      case CompanionMood.okay:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.024, m.dy + s * 0.002)
            ..quadraticBezierTo(m.dx, m.dy + s * 0.013, m.dx + s * 0.024, m.dy + s * 0.002),
          line,
        );
      case CompanionMood.low:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.026, m.dy + s * 0.016)
            ..quadraticBezierTo(m.dx, m.dy - s * 0.006, m.dx + s * 0.026, m.dy + s * 0.016),
          line,
        );
      case CompanionMood.worried:
        canvas.drawPath(
          Path()
            ..moveTo(m.dx - s * 0.032, m.dy + s * 0.01)
            ..cubicTo(m.dx - s * 0.012, m.dy - s * 0.01, m.dx + s * 0.012, m.dy + s * 0.026, m.dx + s * 0.032, m.dy + s * 0.006),
          line,
        );
    }
  }

  /// Two four-point twinkles once the baseline is ready.
  void _sparkles(Canvas canvas, double s) {
    final paint = Paint()..color = const Color(0xFFFFF6C8).withValues(alpha: 0.65 + 0.35 * pulse.abs());
    for (final (x, y, r) in const [(0.17, 0.2, 0.034), (0.85, 0.3, 0.026)]) {
      final c = Offset(s * x, s * y);
      final k = s * r;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - k)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + k, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + k)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - k, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - k)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CompanionPainter old) =>
      old.mood != mood ||
      old.growth != growth ||
      old.lit != lit ||
      old.bob != bob ||
      old.sway != sway ||
      old.flutter != flutter ||
      old.pulse != pulse ||
      old.drift != drift ||
      old.blink != blink;
}
