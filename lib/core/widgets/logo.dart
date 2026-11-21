import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../utils/svg_path.dart';

/// The NeuroTrack mark: Jugnu's light over the meadow.
///
/// A firefly rises from the hills leaving a trail of dots — one for each day
/// noticed — and glows at the top of its flight. The hill line is the
/// person's normal; the trail is what NeuroTrack tracks; the light is them.
/// Drawn in the colours of the app's meadow, no lettering.
class NeuroMarkPainter extends CustomPainter {
  NeuroMarkPainter({
    this.ring = 1,
    this.signal = 1,
    this.node = 1,
    this.glow = 1,
    this.background = false,
    this.fullBleed = false,
    this.bleed = false,
  });

  /// Draw progress (0–1) of the hills rising, the trail, and the firefly.
  final double ring;
  final double signal;
  final double node;
  final double glow;

  /// Paint the sky-and-meadow tile behind the firefly (app icon look).
  final bool background;

  /// Fill the whole square (iOS/Android icon source; the OS masks corners).
  final bool fullBleed;

  /// Let the sky and hills run on past the square, so a scaled-down mark
  /// still fills a larger canvas without a seam (adaptive icons, splash).
  final bool bleed;

  /// Where the firefly glows, in unit coordinates.
  static const spark = Offset(0.68, 0.34);

  /// The flight, in unit coordinates: a dip, then a rise to the light.
  static Offset _flight(double t) {
    const p0 = Offset(0.14, 0.6), c1 = Offset(0.32, 0.76), c2 = Offset(0.46, 0.3), p3 = spark;
    final u = 1 - t;
    return p0 * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + p3 * (t * t * t);
  }

  static const _sparkCore = Color(0xFFF4FFB0);
  static const _sparkGlow = Color(0xFFE6FF7A);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final rect = Rect.fromLTWH(0, 0, s, s);

    if (background || fullBleed) _paintTile(canvas, rect, s);
    if (signal > 0) _paintTrail(canvas, s);
    if (node > 0) _paintFirefly(canvas, s);
    canvas.restore();
  }

  void _paintTile(Canvas canvas, Rect rect, double s) {
    final shape = bleed
        ? (Path()..addRect(rect.inflate(s)))
        : fullBleed
            ? (Path()..addRect(rect))
            : (Path()..addRSuperellipse(RSuperellipse.fromRectAndRadius(rect, Radius.circular(s * 0.235))));
    // With bleed, the left and right ends of each hill run on flat.
    final edge = bleed ? s : 0.0;
    canvas.save();
    canvas.clipPath(shape);
    // Sky: deep at the top, pale at the horizon.
    canvas.drawRect(
      rect.inflate(edge),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2F7FD6), Color(0xFF58AEEB), Color(0xFFB9E4F6)],
          stops: [0, 0.5, 0.74],
        ).createShader(rect),
    );
    // Warm light around where the firefly glows.
    final c = spark * s;
    canvas.drawCircle(
      c,
      s * 0.5,
      Paint()..shader = RadialGradient(colors: [const Color(0xFFFFF3C4).withValues(alpha: 0.42 * glow), const Color(0x00FFF3C4)]).createShader(Rect.fromCircle(center: c, radius: s * 0.5)),
    );

    // Two rolling hills rise into place.
    final lift = (1 - ring) * s * 0.4;
    canvas.save();
    canvas.translate(0, lift);
    final back = Path()
      ..moveTo(-edge, s * 0.7)
      ..lineTo(0, s * 0.7)
      ..cubicTo(s * 0.18, s * 0.6, s * 0.38, s * 0.62, s * 0.56, s * 0.7)
      ..cubicTo(s * 0.72, s * 0.77, s * 0.86, s * 0.66, s, s * 0.63)
      ..lineTo(s + edge, s * 0.63)
      ..lineTo(s + edge, s + edge)
      ..lineTo(-edge, s + edge)
      ..close();
    canvas.drawPath(
      back,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9BDB84), Color(0xFF6CBF62)]).createShader(Rect.fromLTWH(0, s * 0.6, s, s * 0.4)),
    );
    final front = Path()
      ..moveTo(-edge, s * 0.83)
      ..lineTo(0, s * 0.83)
      ..cubicTo(s * 0.24, s * 0.72, s * 0.58, s * 0.73, s, s * 0.86)
      ..lineTo(s + edge, s * 0.86)
      ..lineTo(s + edge, s + edge)
      ..lineTo(-edge, s + edge)
      ..close();
    canvas.drawPath(
      front,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4DB15C), Color(0xFF2B8648)]).createShader(Rect.fromLTWH(0, s * 0.72, s, s * 0.28)),
    );
    // A soft highlight along the front crest.
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.06, s * 0.805)
        ..cubicTo(s * 0.26, s * 0.735, s * 0.5, s * 0.735, s * 0.72, s * 0.78),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.restore();

    // Glass sheen across the top.
    if (!bleed) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, s, s * 0.5),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, 0, s, s * 0.5)),
      );
    }
    canvas.restore();
  }

  /// The flight path: a faint line with dots that grow and brighten
  /// towards the light.
  void _paintTrail(Canvas canvas, double s) {
    const steps = 48;
    final shown = signal.clamp(0.0, 1.0);
    final line = Path()..moveTo(_flight(0).dx * s, _flight(0).dy * s);
    for (var i = 1; i <= steps * shown; i++) {
      final p = _flight(i / steps * 0.9) * s;
      line.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(colors: [Colors.white.withValues(alpha: 0.05), Colors.white.withValues(alpha: 0.5)]).createShader(Rect.fromLTWH(0, 0, s, s)),
    );
    const dots = 6;
    for (var i = 0; i < dots; i++) {
      final t = i / dots * 0.86;
      if (t > shown * 0.9) break;
      final k = i / (dots - 1);
      final c = _flight(t) * s;
      canvas.drawCircle(c, s * (0.014 + 0.012 * k), Paint()..color = Color.lerp(Colors.white, _sparkCore, k)!.withValues(alpha: 0.55 + 0.45 * k));
    }
  }

  /// Jugnu at the top of its flight: the glowing lantern trails behind a
  /// small hooded head, wings swept back.
  void _paintFirefly(Canvas canvas, double s) {
    final c = spark * s;
    final k = node;
    canvas.drawCircle(
      c,
      s * 0.2 * k,
      Paint()..shader = RadialGradient(colors: [_sparkGlow.withValues(alpha: 0.75 * glow), _sparkGlow.withValues(alpha: 0.22 * glow), _sparkGlow.withValues(alpha: 0)], stops: const [0, 0.45, 1]).createShader(Rect.fromCircle(center: c, radius: s * 0.2 * k)),
    );
    // Flying up and to the right, along the end of the trail.
    final head = c + Offset(s * 0.052, -s * 0.04) * k;
    // Wings from the shoulders, swept back over the lantern.
    for (final (angle, length) in const [(-2.0, 0.1), (-2.75, 0.085)]) {
      canvas.save();
      canvas.translate(head.dx - s * 0.012 * k, head.dy - s * 0.012 * k);
      canvas.rotate(angle);
      final wing = Rect.fromLTWH(0, -s * 0.022 * k, s * length * k, s * 0.044 * k);
      canvas.drawOval(wing, Paint()..color = Colors.white.withValues(alpha: 0.8));
      canvas.drawOval(
        wing,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.004
          ..color = const Color(0xFF9CCBEE),
      );
      canvas.restore();
    }
    // The lantern.
    final r = s * 0.06 * k;
    canvas.drawCircle(
      c,
      r,
      Paint()..shader = const RadialGradient(center: Alignment(-0.25, -0.3), colors: [Colors.white, _sparkCore, Color(0xFFD3F25C)], stops: [0, 0.5, 1]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // The head, in Jugnu's hood blue, with a glint.
    final hr = s * 0.034 * k;
    canvas.drawCircle(
      head,
      hr,
      Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6CB4F6), Color(0xFF2A6CAD)]).createShader(Rect.fromCircle(center: head, radius: hr)),
    );
    canvas.drawCircle(head + Offset(-hr * 0.35, -hr * 0.35), hr * 0.3, Paint()..color = Colors.white.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(NeuroMarkPainter old) =>
      old.ring != ring || old.signal != signal || old.node != node || old.glow != glow || old.background != background || old.fullBleed != fullBleed || old.bleed != bleed;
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

/// Opening animation: the meadow rises, the firefly's trail draws itself,
/// then the firefly lights up.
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

/// Renders the mark to PNG bytes (used to export app icons and splashes).
///
/// The mark is drawn at [scale] about the centre. [backdrop] lets its sky and
/// hills run on to the edges, so a scaled-down mark fills the square without
/// a seam (Android adaptive-icon background, Android 12 splash).
/// [transparent] renders an empty image (adaptive-icon foreground).
Future<List<int>> renderMarkPng(int size, {bool fullBleed = true, bool background = true, double scale = 1, bool backdrop = false, bool transparent = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final s = size.toDouble();
  if (!transparent) {
    canvas.save();
    if (scale != 1) {
      canvas.translate(s * (1 - scale) / 2, s * (1 - scale) / 2);
      canvas.scale(scale);
    }
    NeuroMarkPainter(background: background, fullBleed: fullBleed || backdrop, bleed: backdrop).paint(canvas, Size.square(s));
    canvas.restore();
  }
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
