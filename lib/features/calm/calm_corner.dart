import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/pressable.dart';
import 'breathe_screen.dart';
import 'breathing.dart';
import 'grounding_screen.dart';

/// A calm-corner exercise. Not measured — just for the person.
class CalmExercise {
  const CalmExercise({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.length,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  /// Deep gradient for the pill row; white text is ≥ 4.5:1 on every stop.
  final List<Color> colors;
  final String length;

  static final all = [
    CalmExercise(
      id: BreathPattern.sigh.id,
      title: BreathPattern.sigh.name,
      subtitle: BreathPattern.sigh.purpose,
      icon: BreathPattern.sigh.icon,
      colors: const [Color(0xFF155E63), Color(0xFF1C7A76)],
      length: '1 min',
    ),
    CalmExercise(
      id: BreathPattern.box.id,
      title: BreathPattern.box.name,
      subtitle: BreathPattern.box.purpose,
      icon: BreathPattern.box.icon,
      colors: const [Color(0xFF173A63), Color(0xFF23578E)],
      length: '1 min',
    ),
    CalmExercise(
      id: BreathPattern.fourSevenEight.id,
      title: BreathPattern.fourSevenEight.name,
      subtitle: BreathPattern.fourSevenEight.purpose,
      icon: BreathPattern.fourSevenEight.icon,
      colors: const [Color(0xFF1A2C55), Color(0xFF2C4C8C)],
      length: '1 min',
    ),
    CalmExercise(
      id: BreathPattern.resonance.id,
      title: BreathPattern.resonance.name,
      subtitle: 'Six slow breaths a minute',
      icon: BreathPattern.resonance.icon,
      colors: const [Color(0xFF1E5B44), Color(0xFF267A55)],
      length: '1 min',
    ),
    const CalmExercise(
      id: 'grounding',
      title: '5-4-3-2-1 grounding',
      subtitle: 'When thoughts are racing',
      icon: CupertinoIcons.hand_raised_fill,
      colors: [Color(0xFF7A3B2E), Color(0xFFA3553F)],
      length: '2 min',
    ),
  ];

  static CalmExercise byId(String id) => all.firstWhere((e) => e.id == id);
}

/// Opens an exercise full-screen.
Future<void> openCalm(BuildContext context, String id) => Navigator.of(context).push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => id == 'grounding' ? const GroundingScreen() : BreatheScreen(pattern: BreathPattern.byId(id)),
      ),
    );

/// A rich gradient pill for one exercise: icon bubble, title and purpose,
/// length and a chevron.
class CalmRow extends StatelessWidget {
  const CalmRow({super.key, required this.exercise, this.compact = false});

  final CalmExercise exercise;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final radius = BorderRadius.circular(compact ? 26 : 32);
    return Pressable(
      onTap: () => openCalm(context, e.id),
      scale: 0.98,
      semanticLabel: '${e.title}. ${e.subtitle}. ${e.length}.',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: radius),
          shadows: [BoxShadow(color: e.colors.first.withValues(alpha: 0.32), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -8)],
        ),
        child: ClipRSuperellipse(
          borderRadius: radius,
          child: CustomPaint(
            foregroundPainter: GlassRimPainter(borderRadius: radius, color: Colors.white.withValues(alpha: 0.45), border: Colors.white.withValues(alpha: 0.1)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: e.colors),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Colors.white.withValues(alpha: 0.14), Colors.white.withValues(alpha: 0)],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: Space.md, vertical: compact ? Space.sm + 2 : Space.md),
                  child: Row(
                    children: [
                      Container(
                        width: compact ? 40 : 46,
                        height: compact ? 40 : 46,
                        decoration: ShapeDecoration(shape: const CircleBorder(), color: Colors.white.withValues(alpha: 0.9)),
                        child: Icon(e.icon, size: compact ? 19 : 22, color: e.colors.first),
                      ),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: NTType.headline.copyWith(color: Colors.white)),
                            Text(e.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: NTType.footnote.copyWith(color: Colors.white.withValues(alpha: 0.86))),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: ShapeDecoration(shape: const StadiumBorder(), color: Colors.white.withValues(alpha: 0.16)),
                        child: Text(e.length, style: NTType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: Space.xs),
                      Icon(CupertinoIcons.chevron_right, size: 15, color: Colors.white.withValues(alpha: 0.8)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
