import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/mood_entry.dart';
import '../theme/palette.dart';
import 'companion.dart';

/// The living scene at the top of Today: a sky that shows the person's inner
/// weather, a meadow that grows with every day they show up, and Jugnu.
///
/// * [weather] sets the sky (null: a fair, partly sunny day).
/// * [clearing] (0…1) is today's progress — the clouds part and the rain
///   eases as the day's three small things get done.
/// * [rainbow] celebrates finishing all three.
/// * [daysCared] grows the meadow: flowers, trees, a pond, fireflies.
/// * Dark theme turns it into a night meadow with stars and a moon.
///
/// Animates gently (drifting clouds, rain, twinkling stars, fireflies);
/// still under reduced motion.
class MeadowScene extends StatefulWidget {
  const MeadowScene({
    super.key,
    this.weather,
    this.clearing = 0,
    this.rainbow = false,
    this.daysCared = 0,
    this.companionMood = CompanionMood.happy,
    this.companionGrowth = 1,
    this.companionLit = false,
    this.showCompanion = true,
    this.companionX = 0.5,
    this.companionScale = 0.32,
    this.animate = true,
    this.night,
  });

  final Weather? weather;
  final double clearing;
  final bool rainbow;
  final int daysCared;
  final CompanionMood companionMood;
  final double companionGrowth;
  final bool companionLit;
  final bool showCompanion;

  /// Jugnu's horizontal position (0…1) and size as a share of scene height.
  final double companionX;
  final double companionScale;
  final bool animate;

  /// Night meadow; defaults to the current theme.
  final bool? night;

  /// Ink for large text drawn straight onto the sky: navy on bright skies,
  /// white on dark ones — ≥ 3:1 (large-text AA) for every sky. Small text
  /// belongs on a glass chip instead.
  static Color inkOn(Weather? weather, double clearing, {required bool night}) {
    if (night) return Colors.white;
    final l = MeadowPainter.skyTop(weather, clearing, night: false).computeLuminance();
    return l > 0.245 ? const Color(0xFF1E2A40) : Colors.white;
  }

  /// Where the meadow is heading next, in words ("A pond at 5 days").
  static String? nextMilestone(int days) {
    for (final (at, what) in _milestones) {
      if (days < at) return '$what at $at day${at == 1 ? '' : 's'}';
    }
    return null;
  }

  static const _milestones = [
    (2, 'A first tree'),
    (5, 'A pond'),
    (7, 'A tall pine'),
    (10, 'Butterflies'),
    (14, 'A full meadow'),
  ];

  @override
  State<MeadowScene> createState() => _MeadowSceneState();
}

class _MeadowSceneState extends State<MeadowScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(MeadowScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.animate && !context.reduceMotion;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.night ?? context.nt.isDark;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final companionSize = h * widget.companionScale;
        final ground = MeadowPainter.frontTop(widget.companionX) * h;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  isComplex: true,
                  willChange: _c.isAnimating,
                  painter: MeadowPainter(
                    weather: widget.weather,
                    clearing: widget.clearing.clamp(0.0, 1.0),
                    rainbow: widget.rainbow,
                    days: widget.daysCared,
                    night: night,
                    companionX: widget.showCompanion ? widget.companionX : -1,
                    animation: _c,
                  ),
                ),
              ),
            ),
            if (widget.showCompanion && w > 0)
              Positioned(
                left: widget.companionX * w - companionSize / 2,
                top: ground - companionSize * 0.93,
                child: Companion(
                  size: companionSize,
                  mood: widget.companionMood,
                  growth: widget.companionGrowth,
                  lit: widget.companionLit,
                  animate: widget.animate,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Sky {
  const _Sky(this.top, this.bottom);
  final Color top;
  final Color bottom;
}

class MeadowPainter extends CustomPainter {
  MeadowPainter({
    required this.weather,
    required this.clearing,
    required this.rainbow,
    required this.days,
    required this.night,
    required this.companionX,
    required this.animation,
  }) : super(repaint: animation);

  final Weather? weather;
  final double clearing;
  final bool rainbow;
  final int days;
  final bool night;
  final double companionX;
  final Animation<double> animation;

  /// Size unit for sun, clouds, trees and flowers. Capped, so a full-screen
  /// desktop meadow shows more meadow rather than giant flowers.
  static double _unit(double w, double h) => math.min(math.min(w, h * 1.6), 760);

  // Hill tops as a share of height, for x in 0…1. Jugnu hovers over the front.
  static double farTop(double x) => 0.6 - 0.045 * math.sin(math.pi * (x * 1.3 + 0.1)) + 0.02 * math.sin(2 * math.pi * (x * 1.7 + 0.3));
  static double midTop(double x) => 0.7 - 0.05 * math.sin(math.pi * (x * 1.1 + 0.05)) + 0.015 * math.sin(2 * math.pi * (x * 2.1 + 0.6));
  static double frontTop(double x) => 0.8 - 0.05 * math.sin(math.pi * x) + 0.012 * math.sin(2 * math.pi * (x * 1.5 + 0.2));

  static const _skies = {
    Weather.sunny: _Sky(Color(0xFF5FB2F2), Color(0xFFCDEBFC)),
    Weather.partly: _Sky(Color(0xFF74B8EC), Color(0xFFD3EAF8)),
    Weather.cloudy: _Sky(Color(0xFF93AFCB), Color(0xFFDCE6EF)),
    Weather.rainy: _Sky(Color(0xFF7D93B0), Color(0xFFC4D0DE)),
    Weather.stormy: _Sky(Color(0xFF61718F), Color(0xFFA6B2C5)),
  };
  static const _nightSky = _Sky(Color(0xFF0A1530), Color(0xFF1E3A5F));

  /// How overcast each sky is (0 clear … 1 heavy), before clearing.
  static double _overcast(Weather w) => switch (w) {
        Weather.sunny => 0.0,
        Weather.partly => 0.25,
        Weather.cloudy => 0.6,
        Weather.rainy => 0.8,
        Weather.stormy => 1.0,
      };

  Weather get _w => weather ?? Weather.partly;

  /// Effective cloud cover after today's progress clears the sky.
  double get cover => _overcast(_w) * (1 - clearing * 0.75);
  double get rain => switch (_w) { Weather.rainy => 0.7, Weather.stormy => 1.0, _ => 0.0 } * (1 - clearing);

  /// The colour behind the top of the scene, for choosing legible ink.
  static Color skyTop(Weather? weather, double clearing, {required bool night}) {
    if (night) return _nightSky.top;
    final base = _skies[weather ?? Weather.partly]!;
    return Color.lerp(base.top, _skies[Weather.sunny]!.top, clearing * 0.75)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final t = animation.value;
    final rect = Offset.zero & size;

    // Sky.
    final sky = night
        ? _nightSky
        : _Sky(
            skyTop(weather, clearing, night: false),
            Color.lerp(_skies[_w]!.bottom, _skies[Weather.sunny]!.bottom, clearing * 0.75)!,
          );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: const Alignment(0, 0.4), colors: [sky.top, sky.bottom]).createShader(rect),
    );

    final unit = _unit(w, h);
    if (night) {
      _stars(canvas, w, h, t);
      _moon(canvas, Offset(w * 0.8, h * 0.35), unit * 0.05);
    } else {
      _sun(canvas, Offset(w * 0.8, h * 0.36), unit * 0.058, (1 - cover * 1.3).clamp(0.0, 1.0), t);
    }
    if (rainbow) _rainbow(canvas, w, h);
    _clouds(canvas, w, h, t, unit);

    // Hills, back to front, with what has grown on them.
    final haze = night ? 0.0 : cover * 0.22;
    Color dim(Color c) => Color.lerp(c, const Color(0xFF8C9AAE), haze)!;
    _hill(canvas, w, h, farTop, night ? const [Color(0xFF1F3F3C), Color(0xFF173330)] : [dim(const Color(0xFFADDD92)), dim(const Color(0xFF8FCC74))]);
    _trees(canvas, w, h, dim);
    _hill(canvas, w, h, midTop, night ? const [Color(0xFF1B3D33), Color(0xFF15322A)] : [dim(const Color(0xFF8BCB6E)), dim(const Color(0xFF6DB95A))]);
    if (days >= 5) _pond(canvas, w, h, t);
    _bush(canvas, Offset(w * 0.3, midTop(0.3) * h + h * 0.02), unit * 0.05, night, dim);
    _hill(canvas, w, h, frontTop, night ? const [Color(0xFF1A3D2F), Color(0xFF112A20)] : [dim(const Color(0xFF74C262)), dim(const Color(0xFF55A84C))]);
    _bush(canvas, Offset(w * 0.95, frontTop(0.95) * h + h * 0.015), unit * 0.06, night, dim);
    _flowers(canvas, w, h, unit);
    if (night && days >= 3) _fireflies(canvas, w, h, t, unit);
    if (!night && days >= 10 && cover < 0.6) _butterflies(canvas, w, h, t, unit);
    if (rain > 0) _rain(canvas, w, h, t);
  }

  void _hill(Canvas canvas, double w, double h, double Function(double) top, List<Color> colors) {
    final path = Path()..moveTo(0, h);
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final x = i / steps;
      path.lineTo(x * w, top(x) * h);
    }
    path
      ..lineTo(w, h)
      ..close();
    final bounds = Rect.fromLTRB(0, h * 0.5, w, h);
    canvas.drawPath(path, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(bounds));
  }

  void _sun(Canvas canvas, Offset c, double r, double strength, double t) {
    if (strength <= 0.02) return;
    final pulse = 1 + 0.04 * math.sin(t * 2 * math.pi * 6);
    canvas.drawCircle(
      c,
      r * 3.2 * pulse,
      Paint()..shader = RadialGradient(colors: [const Color(0xFFFFE9A8).withValues(alpha: 0.55 * strength), const Color(0xFFFFE9A8).withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r * 3.2)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()..shader = RadialGradient(center: const Alignment(-0.3, -0.3), colors: [const Color(0xFFFFF6D0).withValues(alpha: strength), const Color(0xFFFFC94D).withValues(alpha: strength)]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _moon(Canvas canvas, Offset c, double r) {
    final visible = (1 - cover * 1.1).clamp(0.15, 1.0);
    canvas.drawCircle(
      c,
      r * 3,
      Paint()..shader = RadialGradient(colors: [const Color(0xFFFFF2C2).withValues(alpha: 0.22 * visible), const Color(0x00FFF2C2)]).createShader(Rect.fromCircle(center: c, radius: r * 3)),
    );
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(Rect.fromCircle(center: c + Offset(r * 0.45, -r * 0.3), radius: r * 0.86)),
    );
    canvas.drawPath(crescent, Paint()..color = const Color(0xFFFFF4D2).withValues(alpha: visible));
  }

  static final List<(double, double, double, double)> _starField = () {
    final r = math.Random(5);
    return List.generate(60, (_) => (r.nextDouble(), r.nextDouble() * 0.55, 0.5 + r.nextDouble() * 1.2, r.nextDouble()));
  }();

  void _stars(Canvas canvas, double w, double h, double t) {
    final paint = Paint();
    final visible = 1 - cover * 0.8;
    for (final (x, y, r, phase) in _starField) {
      final twinkle = 0.55 + 0.45 * math.sin(t * 2 * math.pi * 8 + phase * 12);
      paint.color = Colors.white.withValues(alpha: (0.3 + phase * 0.6) * twinkle * visible);
      canvas.drawCircle(Offset(x * w, y * h), r, paint);
    }
  }

  void _rainbow(Canvas canvas, double w, double h) {
    const bands = [Color(0xFFFF8A8A), Color(0xFFFFB86B), Color(0xFFFFE27A), Color(0xFF8EDB8E), Color(0xFF7CC4F7)];
    final c = Offset(w * 0.5, h * 0.9);
    final outer = math.min(w * 0.5, h * 0.62);
    final band = outer * 0.055;
    for (var i = 0; i < bands.length; i++) {
      canvas.drawCircle(
        c,
        outer - band * (i + 0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = band
          ..color = bands[i].withValues(alpha: night ? 0.22 : 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  static final List<(double, double, double, double)> _cloudField = () {
    // x, y (share of height), scale, speed.
    return const [
      (0.12, 0.18, 1.0, 0.9),
      (0.62, 0.12, 0.8, 0.6),
      (0.88, 0.36, 0.9, 0.75),
      (0.36, 0.3, 1.15, 0.5),
      (0.02, 0.4, 0.75, 0.8),
      (0.74, 0.22, 1.25, 0.4),
      (0.5, 0.44, 0.9, 0.7),
      (0.24, 0.08, 0.85, 0.65),
    ];
  }();

  void _clouds(Canvas canvas, double w, double h, double t, double unit) {
    final count = (2 + cover * 6).round().clamp(2, _cloudField.length);
    final grey = night ? 0.0 : (cover - 0.3).clamp(0.0, 0.7);
    final base = night ? const Color(0xFF3B4C6E) : Color.lerp(Colors.white, const Color(0xFF9AA6BA), grey)!;
    final shade = night ? const Color(0xFF26324C) : Color.lerp(const Color(0xFFE6EEF7), const Color(0xFF7D8AA0), grey)!;
    for (var i = 0; i < count; i++) {
      final (x0, y, scale, speed) = _cloudField[i];
      final x = ((x0 + t * speed * 0.6) % 1.3) - 0.15;
      _cloud(canvas, Offset(x * w, y * h), unit * 0.2 * scale, base, shade, night ? 0.75 : 0.96);
    }
  }

  void _cloud(Canvas canvas, Offset c, double width, Color top, Color bottom, double alpha) {
    final r = width * 0.22;
    final path = Path()
      ..addOval(Rect.fromCircle(center: c + Offset(-width * 0.28, r * 0.25), radius: r * 0.95))
      ..addOval(Rect.fromCircle(center: c + Offset(-width * 0.05, -r * 0.25), radius: r * 1.3))
      ..addOval(Rect.fromCircle(center: c + Offset(width * 0.22, r * 0.05), radius: r * 1.05))
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(c.dx - width * 0.46, c.dy, c.dx + width * 0.44, c.dy + r * 1.15), Radius.circular(r * 0.6)));
    final bounds = path.getBounds();
    canvas.drawPath(
      path.shift(Offset(0, r * 0.18)),
      Paint()
        ..color = Colors.black.withValues(alpha: night ? 0.12 : 0.05)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top.withValues(alpha: alpha), bottom.withValues(alpha: alpha)]).createShader(bounds),
    );
  }

  void _rain(Canvas canvas, double w, double h, double t) {
    final rnd = math.Random(3);
    final drops = (70 * rain).round();
    final paint = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = (night ? const Color(0xFFB8CCEB) : Colors.white).withValues(alpha: 0.55);
    final len = h * 0.04;
    for (var i = 0; i < drops; i++) {
      final x = rnd.nextDouble() * w * 1.1;
      final speed = 18 + rnd.nextDouble() * 10;
      final y = ((rnd.nextDouble() + t * speed) % 1) * h * 0.85 + h * 0.08;
      canvas.drawLine(Offset(x, y), Offset(x - len * 0.25, y + len), paint);
    }
  }

  void _trees(Canvas canvas, double w, double h, Color Function(Color) dim) {
    final spots = [
      if (days >= 2) (0.1, false, 1.0),
      if (days >= 4) (0.19, false, 0.8),
      if (days >= 7) (0.86, true, 1.1),
      if (days >= 10) (0.94, false, 0.9),
    ];
    final unit = _unit(w, h);
    for (final (x, pine, scale) in spots) {
      final base = Offset(x * w, farTop(x) * h + h * 0.02);
      final s = unit * 0.07 * scale;
      canvas.drawRect(Rect.fromCenter(center: base + Offset(0, -s * 0.35), width: s * 0.16, height: s * 0.75), Paint()..color = night ? const Color(0xFF2E2A26) : dim(const Color(0xFF8B6A4E)));
      final colors = night ? const [Color(0xFF285446), Color(0xFF173A30)] : [dim(const Color(0xFF8FD47A)), dim(const Color(0xFF3F9447))];
      if (pine) {
        for (var k = 0; k < 3; k++) {
          final top = base.dy - s * (1.0 + k * 0.42);
          final half = s * (0.62 - k * 0.14);
          final tri = Path()
            ..moveTo(base.dx, top - s * 0.55)
            ..lineTo(base.dx + half, top + s * 0.1)
            ..lineTo(base.dx - half, top + s * 0.1)
            ..close();
          canvas.drawPath(tri, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(tri.getBounds()));
        }
      } else {
        final c = base + Offset(0, -s * 1.05);
        canvas.drawCircle(c, s * 0.62, Paint()..shader = RadialGradient(center: const Alignment(-0.3, -0.4), colors: colors).createShader(Rect.fromCircle(center: c, radius: s * 0.62)));
      }
    }
  }

  void _pond(Canvas canvas, double w, double h, double t) {
    final c = Offset(w * 0.76, midTop(0.76) * h + h * 0.055);
    final rect = Rect.fromCenter(center: c, width: w * 0.2, height: h * 0.05);
    canvas.drawOval(rect.inflate(2), Paint()..color = night ? const Color(0xFF15302A) : const Color(0xFF5DAE55));
    canvas.drawOval(
      rect,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: night ? const [Color(0xFF2A4C74), Color(0xFF1C3556)] : const [Color(0xFF9AD8F5), Color(0xFF5BB4E5)]).createShader(rect),
    );
    final glint = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 5);
    canvas.drawLine(
      rect.center + Offset(-rect.width * 0.22, -rect.height * 0.1),
      rect.center + Offset(rect.width * 0.08, -rect.height * 0.1),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.35 + 0.35 * glint),
    );
  }

  void _bush(Canvas canvas, Offset c, double r, bool night, Color Function(Color) dim) {
    final colors = night ? const [Color(0xFF2A5A47), Color(0xFF173A2E)] : [dim(const Color(0xFF7BC968)), dim(const Color(0xFF3E8E45))];
    final paint = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(Rect.fromCircle(center: c, radius: r * 1.4));
    canvas.drawCircle(c + Offset(-r * 0.7, 0), r * 0.8, paint);
    canvas.drawCircle(c + Offset(r * 0.1, -r * 0.35), r, paint);
    canvas.drawCircle(c + Offset(r * 0.85, 0), r * 0.75, paint);
  }

  static final List<(double, double, int)> _flowerField = () {
    final r = math.Random(21);
    return List.generate(24, (i) => (r.nextDouble(), 0.03 + r.nextDouble() * 0.13, i % 4));
  }();

  void _flowers(Canvas canvas, double w, double h, double unit) {
    const petals = [Color(0xFFF7A6BF), Color(0xFFFFD27A), Color(0xFFFFFFFF), Color(0xFFF7A77E)];
    final count = math.min(days, 20);
    var drawn = 0;
    for (final (x, depth, kind) in _flowerField) {
      if (drawn >= count) break;
      if (companionX >= 0 && (x - companionX).abs() < 0.11) continue;
      drawn++;
      final base = Offset(x * w, (frontTop(x) + depth) * h);
      if (base.dy > h) continue;
      final r = unit * (0.011 + depth * 0.03);
      canvas.drawLine(base, base + Offset(0, r * 2.2), Paint()
        ..strokeWidth = math.max(1, r * 0.35)
        ..color = night ? const Color(0xFF2C5A44) : const Color(0xFF3E8E4A));
      final color = night ? petals[kind].withValues(alpha: 0.55) : petals[kind];
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5;
        canvas.drawCircle(base + Offset(math.cos(a), math.sin(a)) * r * 0.8, r * 0.62, Paint()..color = color);
      }
      canvas.drawCircle(base, r * 0.45, Paint()..color = const Color(0xFFFFC94D).withValues(alpha: night ? 0.6 : 1));
    }
  }

  void _fireflies(Canvas canvas, double w, double h, double t, double unit) {
    final rnd = math.Random(9);
    final n = math.min(4 + days ~/ 2, 12);
    for (var i = 0; i < n; i++) {
      final px = rnd.nextDouble();
      final py = 0.55 + rnd.nextDouble() * 0.35;
      final phase = rnd.nextDouble() * 2 * math.pi;
      final x = (px + 0.02 * math.sin(t * 2 * math.pi * 3 + phase)) * w;
      final y = (py + 0.015 * math.cos(t * 2 * math.pi * 4 + phase)) * h;
      final glow = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 9 + phase);
      final c = Offset(x, y);
      canvas.drawCircle(c, unit * 0.022, Paint()..shader = RadialGradient(colors: [const Color(0xFFEFFF9A).withValues(alpha: 0.5 * glow), const Color(0x00EFFF9A)]).createShader(Rect.fromCircle(center: c, radius: unit * 0.022)));
      canvas.drawCircle(c, unit * 0.0045, Paint()..color = const Color(0xFFF6FFC8).withValues(alpha: 0.4 + 0.6 * glow));
    }
  }

  void _butterflies(Canvas canvas, double w, double h, double t, double unit) {
    for (var i = 0; i < 2; i++) {
      final phase = i * 2.4;
      final x = (0.2 + i * 0.5 + 0.08 * math.sin(t * 2 * math.pi * 2 + phase)) * w;
      final y = (0.6 + 0.04 * math.cos(t * 2 * math.pi * 3 + phase)) * h;
      final flap = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 40 + phase)).abs();
      final r = unit * 0.016;
      final color = i == 0 ? const Color(0xFFF7A6BF) : const Color(0xFFFFD27A);
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x + side * r * 0.8 * flap, y), width: r * 1.6 * flap, height: r * 2), Paint()..color = color);
      }
      canvas.drawLine(Offset(x, y - r), Offset(x, y + r), Paint()
        ..strokeWidth = 1.2
        ..color = const Color(0xFF5A4636));
    }
  }

  @override
  bool shouldRepaint(MeadowPainter old) =>
      old.weather != weather ||
      old.clearing != clearing ||
      old.rainbow != rainbow ||
      old.days != days ||
      old.night != night ||
      old.companionX != companionX;
}
