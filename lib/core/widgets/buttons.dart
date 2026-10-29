import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'glass.dart';
import 'pressable.dart';

enum NTButtonStyle { primary, glass, light, plain }

/// Capsule button. `primary` is a luminous gradient pill (one per screen),
/// `glass` is the secondary action, `light` is a white pill for social sign-in.
class NTButton extends StatelessWidget {
  const NTButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.leading,
    this.loading = false,
    this.gradient,
    this.style = NTButtonStyle.primary,
    this.height = 56,
    this.expand = true,
  });

  const NTButton.glass({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.leading,
    this.loading = false,
    this.height = 56,
    this.expand = true,
  })  : style = NTButtonStyle.glass,
        gradient = null;

  const NTButton.plain({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.leading,
    this.loading = false,
    this.height = 44,
    this.expand = false,
  })  : style = NTButtonStyle.plain,
        gradient = null;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final bool loading;
  final List<Color>? gradient;
  final NTButtonStyle style;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final enabled = onPressed != null && !loading;
    final Color fg = switch (style) {
      NTButtonStyle.primary => Colors.white,
      NTButtonStyle.light => const Color(0xFF1F1F1F),
      NTButtonStyle.glass => p.textPrimary,
      NTButtonStyle.plain => p.accent,
    };

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          CupertinoActivityIndicator(color: fg, radius: 10)
        else ...[
          if (leading != null) ...[leading!, const SizedBox(width: Space.md)],
          if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: Space.sm)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: NTType.headline.copyWith(color: fg),
            ),
          ),
        ],
      ],
    );

    final shape = const StadiumBorder();
    final colors = gradient ?? NTColors.brandButton;
    final Widget body = switch (style) {
      NTButtonStyle.primary => DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape,
            gradient: LinearGradient(colors: legibleGradient(colors)),
            shadows: enabled
                ? [
                    BoxShadow(
                      color: colors.first.withValues(alpha: p.isDark ? 0.45 : 0.32),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                      spreadRadius: -8,
                    ),
                  ]
                : const [],
          ),
          child: Stack(
            children: [
              // Top sheen and a specular rim give the pill a glossy,
              // lit-from-above finish, like a drop of coloured glass.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: shape,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Colors.white.withValues(alpha: 0.3), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: GlassRimPainter(
                    borderRadius: BorderRadius.circular(height / 2),
                    color: Colors.white.withValues(alpha: 0.6),
                    border: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Space.xl), child: content)),
            ],
          ),
        ),
      NTButtonStyle.light => DecoratedBox(
          decoration: ShapeDecoration(
            shape: StadiumBorder(side: BorderSide(color: p.isDark ? Colors.transparent : p.hairline)),
            color: Colors.white,
            shadows: [BoxShadow(color: p.shadow, blurRadius: 20, offset: const Offset(0, 8), spreadRadius: -8)],
          ),
          child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Space.xl), child: content)),
        ),
      NTButtonStyle.glass => GlassSurface(
          radius: Radii.pill,
          strong: true,
          child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Space.xl), child: content)),
        ),
      NTButtonStyle.plain => Center(
          widthFactor: expand ? null : 1,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: Space.sm), child: content),
        ),
    };

    return Pressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: label,
      excludeSemantics: true,
      focusRadius: height / 2,
      child: AnimatedOpacity(
        opacity: onPressed == null ? 0.45 : 1,
        duration: Motion.fast,
        child: SizedBox(height: height, width: expand ? double.infinity : null, child: body),
      ),
    );
  }
}

/// Keeps a white label legible (≥ 4.5:1 at the centre, where it sits) on
/// any gradient: the light stop is drawn toward the deep stop as far as
/// needed, then the whole gradient is deepened if that still isn't enough.
List<Color> legibleGradient(List<Color> colors) {
  double contrast(List<Color> c) => 1.05 / (Color.lerp(c.first, c.last, 0.5)!.computeLuminance() + 0.05);
  var out = colors;
  for (var t = 0.15; contrast(out) < 4.5 && t <= 1.0; t += 0.15) {
    out = [Color.lerp(colors.first, colors.last, t)!, ...colors.skip(1)];
  }
  for (var i = 0; contrast(out) < 4.5 && i < 6; i++) {
    out = [for (final c in out) Color.lerp(c, NTColors.navy, 0.12)!];
  }
  return out;
}

/// Circular glass icon button (44pt minimum target).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onPressed, required this.semanticLabel, this.size = 44, this.blur = 18, this.iconColor});

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final double blur;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      excludeSemantics: true,
      focusRadius: size / 2,
      child: SizedBox.square(
        dimension: size,
        child: GlassSurface(
          radius: size / 2,
          blur: blur,
          strong: true,
          child: Center(child: Icon(icon, size: size * 0.45, color: iconColor ?? context.nt.textPrimary)),
        ),
      ),
    );
  }
}
