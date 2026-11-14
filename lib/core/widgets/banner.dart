import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/models/game_info.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'art/game_art.dart';
import 'glass.dart';
import 'pressable.dart';

/// Luminous gradient banner with vector art, a glass sheen and a specular
/// rim. Height follows content so it survives large Dynamic Type sizes.
class NTBanner extends StatelessWidget {
  const NTBanner({
    super.key,
    required this.gradient,
    required this.title,
    this.eyebrow,
    this.body,
    this.cta,
    this.onTap,
    this.art,
    this.minHeight = 188,
    this.textWidth = 0.64,
    this.footer,
    this.leading,
  });

  final List<Color> gradient;
  final String title;
  final String? eyebrow;
  final String? body;
  final String? cta;
  final VoidCallback? onTap;
  final CustomPainter? art;
  final double minHeight;
  final double textWidth;
  final Widget? footer;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.xl);
    final banner = DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: br),
        shadows: [
          BoxShadow(color: gradient.first.withValues(alpha: context.nt.isDark ? 0.35 : 0.3), blurRadius: 28, offset: const Offset(0, 14), spreadRadius: -12),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: br,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradient),
                  ),
                ),
              ),
              if (art != null) Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: art))),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: const Alignment(0.3, 0.4),
                      colors: [Colors.white.withValues(alpha: 0.2), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: GlassRimPainter(
                    borderRadius: br,
                    color: Colors.white.withValues(alpha: 0.7),
                    border: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (leading != null) ...[leading!, const SizedBox(height: Space.md)],
                    if (eyebrow != null) ...[GlassTag(eyebrow!), const SizedBox(height: Space.md)],
                    FractionallySizedBox(
                      widthFactor: textWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: NTType.title2.copyWith(color: Colors.white, height: 1.16)),
                          if (body != null)
                            Padding(
                              padding: const EdgeInsets.only(top: Space.sm),
                              child: Text(body!, style: NTType.subhead.copyWith(color: Colors.white.withValues(alpha: 0.88), fontWeight: FontWeight.w400)),
                            ),
                        ],
                      ),
                    ),
                    if (footer != null) ...[const SizedBox(height: Space.lg), footer!],
                    if (cta != null) ...[const SizedBox(height: Space.lg), CtaPill(cta!, ink: gradient.first)],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return banner;
    return Pressable(onTap: onTap, scale: 0.975, semanticLabel: '$title. ${cta ?? ''}', child: banner);
  }
}

/// Small frosted label used on banners.
class GlassTag extends StatelessWidget {
  const GlassTag(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.28))),
        color: Colors.white.withValues(alpha: 0.18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: Colors.white), const SizedBox(width: 5)],
          Text(text.toUpperCase(), style: NTType.overline.copyWith(color: Colors.white, fontSize: 10.5)),
        ],
      ),
    );
  }
}

/// White call-to-action capsule for use on vivid surfaces.
class CtaPill extends StatelessWidget {
  const CtaPill(this.label, {super.key, required this.ink, this.icon = CupertinoIcons.arrow_right});

  final String label;
  final Color ink;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(ink, const Color(0xFF0B1420), 0.35)!;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.lg, 10, Space.md, 10),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: Colors.white,
        shadows: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -4)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: NTType.subhead.copyWith(color: color, fontWeight: FontWeight.w700)),
          const SizedBox(width: 6),
          Icon(icon, size: 16, color: color),
        ],
      ),
    );
  }
}

/// Bento tile for a task: gradient, vector art, title, duration, done badge.
class GameTile extends StatelessWidget {
  const GameTile({super.key, required this.game, required this.onTap, this.done = false, this.aspectRatio = 0.9});

  final GameInfo game;
  final VoidCallback onTap;
  final bool done;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.lg + 2);
    return Pressable(
      onTap: onTap,
      semanticLabel: '${game.title}. ${game.tagline}. ${game.duration}.${done ? ' Done today.' : ''}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: br),
            shadows: [
              BoxShadow(color: game.gradient.first.withValues(alpha: context.nt.isDark ? 0.32 : 0.28), blurRadius: 22, offset: const Offset(0, 12), spreadRadius: -10),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: br,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Bright behind the art (top-right), deep behind the title
                // (bottom-left) so white text keeps ≥ 4.5:1 contrast.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: game.gradient),
                  ),
                ),
                RepaintBoundary(child: CustomPaint(painter: gameArt(game.id))),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white.withValues(alpha: 0.24), Colors.transparent, Colors.black.withValues(alpha: 0.2)],
                      stops: const [0, 0.42, 1],
                    ),
                  ),
                ),
                CustomPaint(
                  painter: GlassRimPainter(
                    borderRadius: br,
                    color: Colors.white.withValues(alpha: 0.65),
                    border: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: ShapeDecoration(
                              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(11)),
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                            child: Icon(game.icon, size: 18, color: Colors.white),
                          ),
                          const Spacer(),
                          if (done)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const ShapeDecoration(shape: CircleBorder(), color: Colors.white),
                              child: Icon(CupertinoIcons.checkmark_alt, size: 14, color: game.gradient.last),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(game.title, style: NTType.headline.copyWith(color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(game.tagline, maxLines: 1, overflow: TextOverflow.ellipsis, style: NTType.footnote.copyWith(color: Colors.white.withValues(alpha: 0.88))),
                      const SizedBox(height: Space.sm),
                      Row(
                        children: [
                          Icon(CupertinoIcons.timer, size: 12, color: Colors.white.withValues(alpha: 0.9)),
                          const SizedBox(width: 4),
                          Text(game.duration, style: NTType.caption.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
