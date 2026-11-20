import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../utils/svg_path.dart';

/// The NeuroTrack mark.
///
/// A single stroke enters on a baseline orbit, spikes into an "N" like a
/// neural pulse, and leaves at a different level than it entered — the
/// whole idea of the app (learn the normal, notice the change) drawn as one
/// line. It ends in a glowing, tracked node.
class NeuroMarkPainter extends CustomPainter {
  NeuroMarkPainter({
    this.ring = 1,
    this.signal = 1,
    this.node = 1,
    this.glow = 1,
    this.background = false,
    this.fullBleed = false,
  });

  /// Draw progress of the orbit, the pulse stroke and the end node (0–1).
  final double ring;
  final double signal;
  final double node;
  final double glow;

  /// Paint the squircle tile behind the mark (app icon look).
  final bool background;

  /// Fill the whole square (iOS/Android icon source; the OS masks corners).
  final bool fullBleed;

  static const _r = 0.335;
  static const _startDeg = 160.0;
  static const _endDeg = -20.0;

  static Offset _onRing(double deg) =>
      Offset(0.5 + _r * math.cos(deg * math.pi / 180), 0.5 + _r * math.sin(deg * math.pi / 180));

  /// The pulse, in unit coordinates. Point-symmetric about the centre.
  static Path signalPath(double s) {
    final start = _onRing(_startDeg);
    final end = _onRing(_endDeg);
    return Path()
      ..moveTo(start.dx * s, start.dy * s)
      ..lineTo(0.33 * s, start.dy * s)
      ..lineTo(0.40 * s, 0.30 * s)
      ..lineTo(0.60 * s, 0.70 * s)
      ..lineTo(0.67 * s, end.dy * s)
      ..lineTo(end.dx * s, end.dy * s);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final rect = Rect.fromLTWH(0, 0, s, s);

    if (background || fullBleed) _paintTile(canvas, rect, s);

    // Orbit — two arcs leaving gaps where the pulse meets it.
    if (ring > 0) {
      const gap = 15.0;
      final arcRect = Rect.fromCircle(center: Offset(s / 2, s / 2), radius: _r * s);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.027
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: const [Color(0xFF8BE3B0), Color(0xFFBFE4FB), Color(0xFFFFFFFF), Color(0xFFFFE3A3), Color(0xFF8BE3B0)],
          stops: const [0, 0.3, 0.55, 0.8, 1],
        ).createShader(arcRect);
      const sweep = (180 - 2 * gap) * math.pi / 180;
      double rad(double d) => d * math.pi / 180;
      canvas.drawArc(arcRect, rad(_startDeg + gap), sweep * ring, false, paint);
      canvas.drawArc(arcRect, rad(_endDeg + gap), sweep * ring, false, paint..color = paint.color.withValues(alpha: 0.7));
    }

    // Pulse stroke with a soft neon underglow.
    if (signal > 0) {
      final full = signalPath(s);
      final path = signal >= 1 ? full : _trim(full, signal);
      if (glow > 0) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.11
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.035)
            ..shader = const LinearGradient(colors: [Color(0xCC9FD8FF), Color(0xCC8BE3B0)]).createShader(rect)
            ..color = Colors.white.withValues(alpha: glow),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.058
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0xFFF2FAFF), Color(0xFFE2F8EA)])
              .createShader(rect),
      );
      // Start node.
      final start = _onRing(_startDeg) * s;
      canvas.drawCircle(start, s * 0.034, Paint()..color = Colors.white);
    }

    // End node: the tracked point, with a reticle halo.
    if (node > 0) {
      final end = _onRing(_endDeg) * s;
      final k = node;
      canvas.drawCircle(
        end,
        s * 0.085 * k,
        Paint()
          ..color = const Color(0xFFFFD27A).withValues(alpha: 0.6 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.03),
      );
      canvas.drawCircle(
        end,
        s * 0.064 * k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.014
          ..color = const Color(0xFFFFF1CC),
      );
      canvas.drawCircle(end, s * 0.04 * k, Paint()..color = Colors.white);
    }
    canvas.restore();
  }

  void _paintTile(Canvas canvas, Rect rect, double s) {
    final shape = fullBleed
        ? (Path()..addRect(rect))
        : (Path()..addRSuperellipse(RSuperellipse.fromRectAndRadius(rect, Radius.circular(s * 0.235))));
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3E9BE6), Color(0xFF2C86C4), Color(0xFF1F8A57)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    void glowAt(Offset c, double r, Color color) => canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: c, radius: r)),
        );
    glowAt(Offset(s * 0.18, s * 0.12), s * 0.75, const Color(0x8077C4F7));
    glowAt(Offset(s * 0.98, s * 0.95), s * 0.62, const Color(0x7748C483));
    glowAt(Offset(s * 0.85, s * 0.1), s * 0.35, const Color(0x55FFD27A));
    // Glass sheen across the top.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s, s * 0.5),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, s, s * 0.5)),
    );
    canvas.restore();
  }

  static Path _trim(Path path, double t) {
    final out = Path();
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    var remaining = total * t;
    for (final m in metrics) {
      if (remaining <= 0) break;
      out.addPath(m.extractPath(0, math.min(remaining, m.length)), Offset.zero);
      remaining -= m.length;
    }
    return out;
  }

  @override
  bool shouldRepaint(NeuroMarkPainter old) =>
      old.ring != ring || old.signal != signal || old.node != node || old.glow != glow || old.background != background;
}

/// Static logo mark.
class NeuroMark extends StatelessWidget {
  const NeuroMark({super.key, this.size = 64, this.background = true});

  final double size;
  final bool background;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'NeuroTrack logo',
        image: true,
        child: CustomPaint(size: Size.square(size), painter: NeuroMarkPainter(background: background)),
      );
}

/// Opening animation: orbit sweeps in, the pulse draws itself, the tracked
/// node pops with a glow.
class AnimatedNeuroMark extends StatefulWidget {
  const AnimatedNeuroMark({super.key, this.size = 148, this.background = true, this.onComplete});

  final double size;
  final bool background;
  final VoidCallback? onComplete;

  @override
  State<AnimatedNeuroMark> createState() => _AnimatedNeuroMarkState();
}

class _AnimatedNeuroMarkState extends State<AnimatedNeuroMark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onComplete?.call();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.reduceMotion) {
        _c.value = 1;
        widget.onComplete?.call();
      } else {
        _c.forward();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'NeuroTrack logo',
      image: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          double seg(double a, double b, Curve c) => c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
          final tile = seg(0, 0.35, Curves.easeOutCubic);
          return Transform.scale(
            scale: 0.86 + 0.14 * tile,
            child: Opacity(
              opacity: tile,
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: NeuroMarkPainter(
                  background: widget.background,
                  ring: seg(0.1, 0.55, Curves.easeOutCubic),
                  signal: seg(0.25, 0.78, Curves.easeInOutCubic),
                  node: seg(0.7, 0.92, Curves.easeOutBack),
                  glow: seg(0.6, 1, Curves.easeOut),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "NeuroTrack" wordmark.
class NeuroWordmark extends StatelessWidget {
  const NeuroWordmark({super.key, this.size = 30, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final base = TextStyle(
      fontFamily: NTType.displayFamily,
      fontSize: size,
      height: 1,
      letterSpacing: -size * 0.03,
    );
    // One text run so "Neuro" and "Track" kern as a single word; the
    // gradient shader is positioned over the "Track" half.
    // Deeper stops on light backgrounds keep "Track" as legible as "Neuro".
    final track = LinearGradient(
      colors: p.isDark ? const [Color(0xFF8FD0FF), Color(0xFF7BE0A6)] : const [Color(0xFF1868C2), Color(0xFF177A4B)],
    ).createShader(Rect.fromLTWH(size * 2.45, 0, size * 2.6, size));
    return Semantics(
      label: 'NeuroTrack',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: 'Neur', style: base.copyWith(fontWeight: FontWeight.w900, color: color ?? p.textPrimary)),
          // Kerning can't cross font weights, so tighten the o|T seam by hand.
          TextSpan(
            text: 'o',
            style: base.copyWith(fontWeight: FontWeight.w900, color: color ?? p.textPrimary, letterSpacing: -size * 0.06),
          ),
          TextSpan(text: 'Track', style: base.copyWith(fontWeight: FontWeight.w700, foreground: Paint()..shader = track)),
        ]),
      ),
    );
  }
}

/// Logo lock-up: mark + wordmark.
class NeuroLockup extends StatelessWidget {
  const NeuroLockup({super.key, this.markSize = 40});

  final double markSize;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NeuroMark(size: markSize),
          const SizedBox(width: Space.md),
          NeuroWordmark(size: markSize * 0.62),
        ],
      );
}

/// The multi-colour Google "G", drawn from Google's published vector.
class GoogleGlyph extends StatelessWidget {
  const GoogleGlyph({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: _GooglePainter()));
}

class _GooglePainter extends CustomPainter {
  static final _parts = [
    (const Color(0xFFEA4335), parseSvgPath(
        'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z')),
    (const Color(0xFF4285F4), parseSvgPath(
        'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z')),
    (const Color(0xFFFBBC05), parseSvgPath(
        'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z')),
    (const Color(0xFF34A853), parseSvgPath(
        'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z')),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    for (final (color, path) in _parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_GooglePainter old) => false;
}

/// Renders the mark to PNG bytes (used to export app icons). [tileOnly]
/// draws just the sky-to-meadow tile (Android adaptive-icon background).
Future<List<int>> renderMarkPng(int size, {bool fullBleed = true, bool background = true, double scale = 1, bool tileOnly = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final s = size.toDouble();
  if (scale != 1) {
    canvas.translate(s * (1 - scale) / 2, s * (1 - scale) / 2);
    canvas.scale(scale);
  }
  final painter = tileOnly
      ? NeuroMarkPainter(background: background, fullBleed: fullBleed, ring: 0, signal: 0, node: 0, glow: 0)
      : NeuroMarkPainter(background: background, fullBleed: fullBleed);
  painter.paint(canvas, Size.square(s));
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
