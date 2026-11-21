import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Vector illustrations for banners. Each painter draws luminous white
/// strokes intended for vivid gradient backgrounds.

Paint _glow(Color c, double sigma) => Paint()
  ..color = c
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

/// Jugnu's glow, shared by the banner art.
const _firefly = Color(0xFFE6FF7A);

/// A constellation of neurons with a few "firing".
class NeuralNetArt extends CustomPainter {
  NeuralNetArt({this.t = 0, this.seed = 3, this.density = 18});

  final double t;
  final int seed;
  final int density;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final nodes = [
      for (var i = 0; i < density; i++)
        Offset(size.width * (0.42 + r.nextDouble() * 0.62), size.height * (0.05 + r.nextDouble() * 0.9)),
    ];
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1.1;
    for (var i = 0; i < nodes.length; i++) {
      final others = [...nodes]..sort((a, b) => (a - nodes[i]).distance.compareTo((b - nodes[i]).distance));
      for (final o in others.skip(1).take(2)) {
        canvas.drawLine(nodes[i], o, edge);
      }
    }
    for (var i = 0; i < nodes.length; i++) {
      final firing = i % 5 == 0;
      final pulse = firing ? 0.5 + 0.5 * math.sin(t * 2 * math.pi + i) : 0.0;
      final rad = 2.0 + (i % 3) * 1.1;
      // Firing neurons glow like fireflies.
      if (firing) canvas.drawCircle(nodes[i], rad * (3 + pulse * 2), _glow(_firefly.withValues(alpha: 0.45 + pulse * 0.3), 6));
      canvas.drawCircle(nodes[i], rad, Paint()..color = firing ? const Color(0xFFF7FFC9) : Colors.white.withValues(alpha: 0.6));
    }
  }

  @override
  bool shouldRepaint(NeuralNetArt old) => old.t != t;
}

/// Layered brain-wave lines.
class WaveArt extends CustomPainter {
  WaveArt({this.t = 0});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const layers = [(0.38, 1.6, 0.34, 2.4), (0.28, 2.4, 0.22, 1.8), (0.2, 3.3, 0.14, 1.4)];
    for (var i = 0; i < layers.length; i++) {
      final (amp, freq, alpha, width) = layers[i];
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 3) {
        final u = x / size.width;
        final y = size.height * (0.62 + i * 0.07) +
            math.sin(u * freq * 2 * math.pi + t * 2 * math.pi + i) * size.height * amp * 0.35 * (0.4 + 0.6 * u);
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(WaveArt old) => old.t != t;
}

/// Crescent moon, stars and soft hills.
class NightSkyArt extends CustomPainter {
  NightSkyArt({this.t = 0, this.moon = const Offset(0.8, 0.34), this.moonScale = 1, this.hills = true});

  final double t;

  /// Moon centre as a fraction of the canvas.
  final Offset moon;
  final double moonScale;
  final bool hills;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(5);
    for (var i = 0; i < 36; i++) {
      final p = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * 0.75);
      final tw = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 1.5 + i);
      canvas.drawCircle(p, 0.6 + r.nextDouble() * 1.3, Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.5 * tw * r.nextDouble()));
    }
    final c = Offset(size.width * moon.dx, size.height * moon.dy);
    final rad = math.min(size.width, size.height) * 0.2 * moonScale;
    canvas.drawCircle(c, rad * 2.1, _glow(const Color(0x66E3F0FF), 28));
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: rad)),
      Path()..addOval(Rect.fromCircle(center: c + Offset(-rad * 0.45, -rad * 0.3), radius: rad * 0.88)),
    );
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0xFFE3F0FF)])
            .createShader(Rect.fromCircle(center: c, radius: rad)),
    );
    if (!hills) return;
    for (final (y0, alpha) in [(0.82, 0.16), (0.9, 0.22)]) {
      final hill = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 4) {
        hill.lineTo(x, size.height * y0 + math.sin(x / size.width * math.pi * 2 + y0 * 9) * size.height * 0.05);
      }
      hill
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(hill, Paint()..color = const Color(0xFF0B1420).withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(NightSkyArt old) => old.t != t;
}

/// Three overlapping domains with a glowing intersection — the combined signal.
class VennArt extends CustomPainter {
  VennArt({this.anchor = const Alignment(0.55, 0), this.scale = 1});

  final Alignment anchor;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = anchor.alongSize(size);
    final rad = math.min(size.width, size.height) * 0.26 * scale;
    final off = rad * 0.62;
    const colors = [Color(0xFF7DAEF2), Color(0xFF5FC6E8), Color(0xFFFBB07E)];
    final centers = [
      center + Offset(0, -off),
      center + Offset(off * math.cos(math.pi / 6), off * 0.5),
      center + Offset(-off * math.cos(math.pi / 6), off * 0.5),
    ];
    canvas.saveLayer(Offset.zero & size, Paint());
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        centers[i],
        rad,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(colors: [colors[i].withValues(alpha: 0.85), colors[i].withValues(alpha: 0.35)])
              .createShader(Rect.fromCircle(center: centers[i], radius: rad)),
      );
    }
    canvas.restore();
    for (final c in centers) {
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: 0.55),
      );
    }
    canvas.drawCircle(center, rad * 0.32, _glow(Colors.white.withValues(alpha: 0.9), rad * 0.18));
    canvas.drawCircle(center, rad * 0.1, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(VennArt old) => false;
}

/// A personal normal band with points that start to drift out of it.
class BaselineArt extends CustomPainter {
  BaselineArt({this.drift = true});

  final bool drift;

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width * 0.44;
    final right = size.width * 0.94;
    final mid = size.height * 0.6;
    final band = size.height * 0.13;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(left - 8, mid - band, right + 8, mid + band), const Radius.circular(14)),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    final r = math.Random(9);
    const n = 11;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final u = i / (n - 1);
      final rise = drift && i >= n - 3 ? (i - (n - 4)) * band * 0.85 : 0.0;
      pts.add(Offset(left + (right - left) * u, mid + (r.nextDouble() - 0.5) * band * 1.1 - rise));
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    for (var i = 0; i < pts.length; i++) {
      final out = drift && i >= n - 2;
      if (out) canvas.drawCircle(pts[i], 9, _glow(const Color(0xFFFDE68A), 6));
      canvas.drawCircle(pts[i], out ? 5 : 3.6, Paint()..color = out ? const Color(0xFFFEF3C7) : Colors.white);
    }
  }

  @override
  bool shouldRepaint(BaselineArt old) => old.drift != drift;
}

/// Radial lotus geometry — a nod to rangoli, for the India-grounding story.
class LotusArt extends CustomPainter {
  LotusArt({this.anchor = const Alignment(0.95, -0.1), this.t = 0});

  final Alignment anchor;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = anchor.alongSize(size);
    final rad = math.min(size.width, size.height) * 0.62;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.24);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * math.pi / 6);
    for (final (k, petals) in [(1.0, 12), (0.7, 8), (0.42, 8)]) {
      for (var i = 0; i < petals; i++) {
        canvas.save();
        canvas.rotate(i * 2 * math.pi / petals);
        canvas.drawOval(Rect.fromCenter(center: Offset(0, -rad * k * 0.5), width: rad * k * 0.32, height: rad * k), stroke);
        canvas.restore();
      }
    }
    for (final k in [0.18, 1.05]) {
      canvas.drawCircle(Offset.zero, rad * k, stroke);
    }
    for (var i = 0; i < 24; i++) {
      final a = i * 2 * math.pi / 24;
      canvas.drawCircle(Offset(math.cos(a), math.sin(a)) * rad * 1.05, 2.2, Paint()..color = Colors.white.withValues(alpha: 0.5));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LotusArt old) => old.t != t;
}

/// The NeuroTrack mark as banner art: soft hills along the bottom, a trail of
/// tracked days rising off them, and Jugnu's light at the top of its flight.
/// [anchor] is where the firefly glows.
class MeadowTrailArt extends CustomPainter {
  MeadowTrailArt({this.t = 0, this.anchor = const Alignment(0.78, -0.5)});

  final double t;
  final Alignment anchor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final unit = math.min(w * 0.5, h);

    // Two translucent hills, highest on the right, away from the text.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.32, h)
        ..cubicTo(w * 0.48, h * 0.74, w * 0.7, h * 0.62, w * 0.86, h * 0.7)
        ..cubicTo(w * 0.94, h * 0.74, w * 0.98, h * 0.7, w, h * 0.66)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.48, h)
        ..cubicTo(w * 0.64, h * 0.82, w * 0.84, h * 0.78, w, h * 0.86)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );

    // The flight: a dip, then a rise to the light.
    final end = anchor.alongSize(size);
    final p0 = Offset(w * 0.5, h * 0.9);
    final c1 = Offset(w * 0.62, h * 1.02);
    final c2 = Offset(end.dx - w * 0.24, end.dy + h * 0.16);
    Offset at(double t) {
      final u = 1 - t;
      return p0 * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + end * (t * t * t);
    }

    final line = Path()..moveTo(p0.dx, p0.dy);
    for (var i = 1; i <= 40; i++) {
      final p = at(i / 40 * 0.9);
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.28),
    );
    const dots = 6;
    for (var i = 0; i < dots; i++) {
      final k = i / (dots - 1);
      canvas.drawCircle(at(k * 0.84), 2.4 + 2.4 * k, Paint()..color = Color.lerp(Colors.white, const Color(0xFFF7FFC9), k)!.withValues(alpha: 0.45 + 0.5 * k));
    }

    // Distant fireflies.
    final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
    for (final (x, y, r) in const [(0.9, 0.18, 2.6), (0.56, 0.3, 2.0), (0.95, 0.5, 2.2)]) {
      final c = Offset(w * x, h * y);
      canvas.drawCircle(c, r * 4, _glow(_firefly.withValues(alpha: 0.35 + 0.2 * pulse), 5));
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7FFC9));
    }

    // Jugnu: glow, wings, lantern, hooded head leading the way.
    final k = unit / 190;
    canvas.drawCircle(end, 34 * k, _glow(_firefly.withValues(alpha: 0.6), 16 * k));
    final head = end + Offset(9, -7) * k;
    for (final (angle, length) in const [(-2.0, 19.0), (-2.75, 16.0)]) {
      canvas.save();
      canvas.translate(head.dx - 2 * k, head.dy - 2 * k);
      canvas.rotate(angle);
      canvas.drawOval(Rect.fromLTWH(0, -4 * k, length * k, 8 * k), Paint()..color = Colors.white.withValues(alpha: 0.85));
      canvas.restore();
    }
    final lantern = Rect.fromCircle(center: end, radius: 10.5 * k);
    canvas.drawCircle(end, 10.5 * k, Paint()..shader = const RadialGradient(center: Alignment(-0.25, -0.3), colors: [Colors.white, Color(0xFFF4FFB0), Color(0xFFD3F25C)], stops: [0, 0.5, 1]).createShader(lantern));
    final hood = Rect.fromCircle(center: head, radius: 6 * k);
    canvas.drawCircle(head, 6 * k, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6CB4F6), Color(0xFF2A6CAD)]).createShader(hood));
    canvas.drawCircle(head + Offset(-2, -2) * k, 1.8 * k, Paint()..color = Colors.white.withValues(alpha: 0.75));
  }

  @override
  bool shouldRepaint(MeadowTrailArt old) => old.t != t || old.anchor != anchor;
}

/// Concentric orbits with travelling dots.
class OrbitArt extends CustomPainter {
  OrbitArt({this.t = 0, this.anchor = const Alignment(0.85, 0.2)});

  final double t;
  final Alignment anchor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = anchor.alongSize(size);
    final base = math.min(size.width, size.height) * 0.22;
    for (var i = 0; i < 4; i++) {
      final rad = base * (1 + i * 0.62);
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.28 - i * 0.05),
      );
      final a = t * 2 * math.pi * (i.isEven ? 1 : -1) * (1 - i * 0.15) + i * 1.3;
      final dot = c + Offset(math.cos(a), math.sin(a)) * rad;
      canvas.drawCircle(dot, 9, _glow(Colors.white.withValues(alpha: 0.4), 5));
      canvas.drawCircle(dot, 3.6, Paint()..color = Colors.white);
    }
    canvas.drawCircle(c, base * 0.55, _glow(Colors.white.withValues(alpha: 0.55), 14));
    canvas.drawCircle(c, base * 0.3, Paint()..color = Colors.white.withValues(alpha: 0.95));
  }

  @override
  bool shouldRepaint(OrbitArt old) => old.t != t;
}

/// Privacy shield with a check.
class ShieldArt extends CustomPainter {
  ShieldArt({this.anchor = const Alignment(0.7, 0)});

  final Alignment anchor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = anchor.alongSize(size);
    final h = math.min(size.width, size.height) * 0.62;
    final w = h * 0.8;
    final shield = Path()
      ..moveTo(c.dx, c.dy - h / 2)
      ..cubicTo(c.dx + w * 0.25, c.dy - h * 0.38, c.dx + w * 0.42, c.dy - h * 0.4, c.dx + w / 2, c.dy - h * 0.36)
      ..cubicTo(c.dx + w / 2, c.dy + h * 0.05, c.dx + w * 0.32, c.dy + h * 0.36, c.dx, c.dy + h / 2)
      ..cubicTo(c.dx - w * 0.32, c.dy + h * 0.36, c.dx - w / 2, c.dy + h * 0.05, c.dx - w / 2, c.dy - h * 0.36)
      ..cubicTo(c.dx - w * 0.42, c.dy - h * 0.4, c.dx - w * 0.25, c.dy - h * 0.38, c.dx, c.dy - h / 2)
      ..close();
    canvas.drawPath(shield, _glow(Colors.white.withValues(alpha: 0.35), 18));
    canvas.drawPath(shield, Paint()..color = Colors.white.withValues(alpha: 0.18));
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.8),
    );
    final check = Path()
      ..moveTo(c.dx - w * 0.2, c.dy + h * 0.0)
      ..lineTo(c.dx - w * 0.04, c.dy + h * 0.14)
      ..lineTo(c.dx + w * 0.22, c.dy - h * 0.14);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(ShieldArt old) => false;
}
