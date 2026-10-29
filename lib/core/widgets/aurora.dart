import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';

enum AuroraScheme { brand, home, play, sleep, insights, profile }

class _Blob {
  const _Blob(this.color, this.x, this.y, this.radius, this.opacity, {this.phase = 0});
  final Color color;
  final double x;
  final double y;
  final double radius;
  final double opacity;
  final double phase;
}

// Soft, analogous light pools — dusk iris, lagoon, sea-glass and a faint
// warm glow. Light themes lift each pool toward pastel (see painter).
const _schemes = <AuroraScheme, List<_Blob>>{
  AuroraScheme.brand: [
    _Blob(Color(0xFF5B5FE0), -0.9, -0.85, 1.0, 0.56),
    _Blob(Color(0xFF7B5BE0), 1.0, -0.35, 0.9, 0.4, phase: 1.7),
    _Blob(Color(0xFF1F8F9A), -0.75, 0.6, 0.85, 0.34, phase: 3.1),
    _Blob(Color(0xFFB0558F), 0.95, 1.0, 0.75, 0.2, phase: 4.4),
  ],
  AuroraScheme.home: [
    _Blob(Color(0xFF5560E0), -0.95, -1.0, 0.95, 0.48),
    _Blob(Color(0xFF3E86D9), 1.05, -0.7, 0.8, 0.36, phase: 2),
    _Blob(Color(0xFF1D8C93), -1.0, 0.4, 0.7, 0.22, phase: 3.4),
    _Blob(Color(0xFFE08A6A), 1.1, 0.95, 0.6, 0.12, phase: 5),
  ],
  AuroraScheme.play: [
    _Blob(Color(0xFF3E8FE0), 1.0, -0.95, 0.95, 0.42),
    _Blob(Color(0xFF7559DD), -1.0, -0.6, 0.8, 0.34, phase: 1.3),
    _Blob(Color(0xFFE39563), -0.9, 0.85, 0.75, 0.18, phase: 2.6),
    _Blob(Color(0xFFD86A8E), 1.0, 0.8, 0.6, 0.12, phase: 4),
  ],
  AuroraScheme.sleep: [
    _Blob(Color(0xFF3B44B8), 0.2, -1.1, 1.05, 0.58),
    _Blob(Color(0xFF6A4FD0), 1.1, -0.2, 0.8, 0.36, phase: 2.2),
    _Blob(Color(0xFF1E3A8A), -1.0, 0.7, 0.9, 0.4, phase: 3.6),
  ],
  AuroraScheme.insights: [
    _Blob(Color(0xFF178F8A), -1.0, -0.95, 0.9, 0.34),
    _Blob(Color(0xFF2F7FC4), 1.0, -0.8, 0.85, 0.36, phase: 1.1),
    _Blob(Color(0xFF5B5FE0), 0.2, 0.95, 0.85, 0.28, phase: 2.9),
  ],
  AuroraScheme.profile: [
    _Blob(Color(0xFF6F58DA), 0.0, -1.1, 1.0, 0.46),
    _Blob(Color(0xFFC85C8E), 1.1, -0.5, 0.65, 0.18, phase: 1.9),
    _Blob(Color(0xFF4E55D8), -1.0, 0.7, 0.85, 0.3, phase: 3.3),
  ],
};

/// Full-bleed mesh-gradient background inspired by the northern lights.
/// Animation is opt-in (hero screens only): the light pools drift and
/// breathe very slowly. Disabled under reduced motion.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, this.scheme = AuroraScheme.brand, this.animate = false, this.colors});

  /// Custom aurora built from the given colours (used by game screens).
  const AuroraBackground.custom({super.key, required List<Color> this.colors, this.animate = false})
      : scheme = AuroraScheme.brand;

  final AuroraScheme scheme;
  final bool animate;
  final List<Color>? colors;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 30));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AuroraBackground oldWidget) {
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

  List<_Blob> get _blobs {
    final custom = widget.colors;
    if (custom == null) return _schemes[widget.scheme]!;
    const spots = [(-0.95, -0.9, 0.95, 0.5), (1.0, -0.4, 0.85, 0.4), (-0.8, 0.75, 0.8, 0.3), (0.9, 1.0, 0.7, 0.22)];
    return [
      for (var i = 0; i < custom.length && i < spots.length; i++)
        _Blob(custom[i], spots[i].$1, spots[i].$2, spots[i].$3, spots[i].$4, phase: i * 1.6),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        isComplex: true,
        willChange: widget.animate,
        painter: _AuroraPainter(
          blobs: _blobs,
          palette: p,
          stars: widget.scheme == AuroraScheme.sleep && widget.colors == null,
          animation: _c,
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.blobs, required this.palette, required this.stars, required this.animation})
      : super(repaint: animation);

  final List<_Blob> blobs;
  final NTPalette palette;
  final bool stars;
  final Animation<double> animation;

  static final List<(double, double, double, double)> _starField = () {
    final r = math.Random(11);
    return List.generate(80, (_) => (r.nextDouble(), r.nextDouble() * 0.7, 0.5 + r.nextDouble() * 1.3, r.nextDouble()));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final t = animation.value * 2 * math.pi;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: palette.isDark ? [palette.bgDeep, palette.bg] : [palette.bg, palette.bgDeep],
        ).createShader(rect),
    );

    final scale = size.longestSide * 0.72;
    for (final b in blobs) {
      final dx = math.sin(t + b.phase) * 0.12;
      final dy = math.cos(t * 0.8 + b.phase) * 0.1;
      // A slow breath: each pool swells and settles out of step with the others.
      final breath = 1 + math.sin(t * 2 + b.phase * 1.3) * 0.06;
      final center = Offset(
        size.width * (0.5 + (b.x + dx) * 0.5),
        size.height * (0.5 + (b.y + dy) * 0.5),
      );
      final radius = b.radius * scale * breath;
      final color = palette.isDark ? b.color : Color.lerp(b.color, Colors.white, 0.3)!;
      final o = b.opacity * palette.auroraStrength;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: o), color.withValues(alpha: o * 0.35), color.withValues(alpha: 0)],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    if (stars && palette.isDark) {
      final paint = Paint();
      for (final (x, y, r, phase) in _starField) {
        final twinkle = 0.55 + 0.45 * math.sin(t * 3 + phase * 12);
        paint.color = Colors.white.withValues(alpha: (0.25 + phase * 0.55) * twinkle);
        canvas.drawCircle(Offset(x * size.width, y * size.height), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.blobs != blobs || old.palette != palette || old.stars != stars;
}
