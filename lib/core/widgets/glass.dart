import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';

/// Frosted-glass backdrop: a blur plus a gentle saturation lift (iOS
/// "vibrancy"), so colours passing behind glass stay alive instead of
/// turning grey.
ui.ImageFilter frostFilter(double sigma, {double saturation = 1.6}) {
  final blur = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
  if (saturation == 1) return blur;
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final s = saturation;
  final i = 1 - s;
  return ui.ImageFilter.compose(
    outer: ui.ColorFilter.matrix(<double>[
      r * i + s, g * i, b * i, 0, 0, //
      r * i, g * i + s, b * i, 0, 0, //
      r * i, g * i, b * i + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ]),
    inner: blur,
  );
}

/// Apple-style liquid glass: a translucent body, a glossy top sheen, a soft
/// lower shade and a light-catching specular rim on continuous corners.
/// Pass [blur] > 0 only where content scrolls *behind* the surface
/// (navigation, sheets); cards over the static aurora use a cheaper
/// faux-glass that looks the same.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = Radii.lg,
    this.blur = 0,
    this.padding,
    this.strong = false,
    this.clear = false,
    this.tint,
    this.tintStrength = 0.16,
    this.rim = true,
    this.gloss = true,
    this.shadow = false,
    this.borderRadius,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final bool strong;

  /// A thinner body for floating chrome, so more of what passes behind it
  /// shows through (frosted by [blur]).
  final bool clear;
  final Color? tint;
  final double tintStrength;
  final bool rim;
  final bool gloss;
  final bool shadow;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final br = borderRadius ?? BorderRadius.circular(radius);
    final alpha = clear ? (p.isDark ? 0.07 : 0.42) : (strong ? p.glassFillStrong.a : p.glassFill.a);
    final base = p.glassFill.withValues(alpha: alpha);
    Color wash(Color c) => tint == null ? c : Color.alphaBlend(tint!.withValues(alpha: tintStrength), c);

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [wash(base), wash(base.withValues(alpha: base.a * (p.isDark ? 0.55 : 0.78)))],
        ),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    if (gloss) {
      content = CustomPaint(painter: GlossPainter(gloss: p.glassGloss, shade: p.glassShade), child: content);
    }
    if (rim) {
      content = CustomPaint(
        foregroundPainter: GlassRimPainter(borderRadius: br, color: p.glassRim, border: p.glassBorder),
        child: content,
      );
    }
    if (blur > 0) {
      content = BackdropFilter(filter: frostFilter(blur), child: content);
    }
    content = ClipRSuperellipse(borderRadius: br, child: content);

    if (shadow) {
      content = DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: br),
          shadows: glassShadows(p),
        ),
        child: content,
      );
    }
    return content;
  }
}

/// Soft two-layer elevation: a wide ambient shadow plus a tight contact one.
List<BoxShadow> glassShadows(NTPalette p, {double lift = 1}) => [
      BoxShadow(color: p.shadow, blurRadius: 40 * lift, offset: Offset(0, 18 * lift), spreadRadius: -16),
      BoxShadow(color: p.shadow.withValues(alpha: p.shadow.a * 0.45), blurRadius: 10, offset: const Offset(0, 4), spreadRadius: -6),
    ];

/// The glossy part of glass: light pooling along the top, a whisper of
/// shade along the bottom. Painted beneath content so text stays crisp.
class GlossPainter extends CustomPainter {
  const GlossPainter({required this.gloss, required this.shade});

  final Color gloss;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final top = Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gloss, gloss.withValues(alpha: 0)],
        ).createShader(top),
    );
    final bottom = Rect.fromLTWH(0, size.height * 0.6, size.width, size.height * 0.4);
    canvas.drawRect(
      bottom,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [shade.withValues(alpha: 0), shade],
        ).createShader(bottom),
    );
  }

  @override
  bool shouldRepaint(GlossPainter old) => old.gloss != gloss || old.shade != shade;
}

/// Paints a hairline border plus a light-catching specular edge that is
/// bright at the top-left, fades across the body and glints again at the
/// bottom-right — the way light rolls around a lens.
class GlassRimPainter extends CustomPainter {
  GlassRimPainter({required this.borderRadius, required this.color, required this.border, this.strokeWidth = 1});

  final BorderRadius borderRadius;
  final Color color;
  final Color border;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final shape = borderRadius.toRSuperellipse(rect);
    canvas.drawRSuperellipse(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = border,
    );
    canvas.drawRSuperellipse(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0), color.withValues(alpha: 0), color.withValues(alpha: color.a * 0.5)],
          stops: const [0, 0.36, 0.7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      old.color != color || old.border != border || old.borderRadius != borderRadius;
}

/// A card: faux-glass surface with standard padding.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.lg),
    this.radius = Radii.lg,
    this.tint,
    this.tintStrength = 0.14,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double tintStrength;

  @override
  Widget build(BuildContext context) =>
      GlassSurface(radius: radius, padding: padding, tint: tint, tintStrength: tintStrength, child: child);
}
