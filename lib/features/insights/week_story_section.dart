import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/models/mood_entry.dart';
import '../../data/services/rituals.dart';
import '../../state/providers.dart';

/// Insights → Your week: the week in bold story blocks (days shown up, the
/// usual sky, the steadiest signal), then the sky day by day and the good
/// things noted along the way.
class WeekStorySection extends ConsumerWidget {
  const WeekStorySection({super.key, this.wide = false});

  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final story = ref.watch(weekStoryProvider);
    final report = ref.watch(reportProvider);
    final days = _DaysBlock(story: story);
    final sky = _SkyBlock(story: story);
    final steady = _SteadyBlock(story: story, noise: report.noise);
    final strip = _SkyStrip(story: story, now: report.now);

    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: days),
                const SizedBox(width: Space.lg),
                Expanded(child: sky),
                const SizedBox(width: Space.lg),
                Expanded(child: steady),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          strip,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: days), const SizedBox(width: Space.md), Expanded(child: sky)],
          ),
        ),
        const SizedBox(height: Space.md),
        steady,
        const SizedBox(height: Space.md),
        strip,
      ],
    );
  }
}

/// A bold colour block with a diagonal sheen, like a page of a story.
class _Block extends StatelessWidget {
  const _Block({required this.colors, required this.ink, required this.eyebrow, required this.children, this.semantics});

  final List<Color> colors;
  final Color ink;
  final String eyebrow;
  final List<Widget> children;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.xl);
    return Semantics(
      container: true,
      label: semantics,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: br),
          shadows: [BoxShadow(color: colors.first.withValues(alpha: 0.32), blurRadius: 24, offset: const Offset(0, 12), spreadRadius: -10)],
        ),
        child: ClipRSuperellipse(
          borderRadius: br,
          child: CustomPaint(
            painter: _SheenPainter(),
            foregroundPainter: GlassRimPainter(borderRadius: br, color: Colors.white.withValues(alpha: 0.55), border: Colors.white.withValues(alpha: 0.12)),
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)),
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(eyebrow, style: NTType.overline.copyWith(color: ink.withValues(alpha: 0.85))),
                    const SizedBox(height: Space.sm),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.55, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.62)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.08));
  }

  @override
  bool shouldRepaint(_SheenPainter old) => false;
}

/// Rounded vertical bars with labels underneath.
class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.labels, required this.ink, this.height = 64, this.highlight});

  final List<double> values;
  final List<String> labels;
  final Color ink;
  final double height;
  final int? highlight;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++) ...[
            if (i > 0) const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: height,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        DecoratedBox(
                          decoration: ShapeDecoration(shape: const StadiumBorder(), color: ink.withValues(alpha: 0.18)),
                          child: const SizedBox.expand(),
                        ),
                        FractionallySizedBox(
                          heightFactor: values[i].clamp(0.08, 1.0),
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              color: highlight == null || highlight == i ? ink : ink.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(labels[i], maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: NTType.caption.copyWith(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DaysBlock extends StatelessWidget {
  const _DaysBlock({required this.story});

  final WeekStory story;

  @override
  Widget build(BuildContext context) {
    const ink = NTColors.sunInk;
    final d = story.daysThisWeek;
    final last = story.daysLastWeek;
    final note = d == 0
        ? 'A fresh week. Begin whenever you like.'
        : d > last
            ? 'More than last week — lovely.'
            : d == last
                ? 'Steady, just like last week.'
                : 'A gentler week. Missing a day breaks nothing.';
    return _Block(
      colors: NTColors.blockSun,
      ink: ink,
      eyebrow: 'THIS WEEK',
      semantics: 'This week: you showed up $d of 7 days. Last week $last. $note',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$d', style: NTType.metric.copyWith(color: ink, fontSize: 46)),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('of 7\ndays', style: NTType.caption.copyWith(color: ink, fontWeight: FontWeight.w700, height: 1.1)),
            ),
            const Spacer(),
            SizedBox(
              width: 58,
              child: _Bars(values: [last / 7, d / 7], labels: const ['Last', 'This'], ink: ink, height: 52, highlight: 1),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Text(note, style: NTType.footnote.copyWith(color: ink, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _SkyBlock extends StatelessWidget {
  const _SkyBlock({required this.story});

  final WeekStory story;

  @override
  Widget build(BuildContext context) {
    const ink = Colors.white;
    final usual = story.usualWeather;
    return _Block(
      colors: NTColors.blockSky,
      ink: ink,
      eyebrow: 'YOUR SKY',
      semantics: usual == null ? 'Your sky: no check-ins yet this week.' : 'Your sky: ${usual.mostly.toLowerCase()}, from ${story.checkIns} check-ins.',
      children: [
        Icon(usual?.icon ?? CupertinoIcons.cloud, size: 40, color: ink),
        const SizedBox(height: Space.sm),
        Text(
          usual == null ? 'No check-ins yet' : usual.mostly,
          style: NTType.title3.copyWith(color: ink),
        ),
        const SizedBox(height: 2),
        Text(
          story.checkIns == 0 ? 'Tell $companionName how today feels.' : '${story.checkIns} check-in${story.checkIns == 1 ? '' : 's'} this week',
          style: NTType.footnote.copyWith(color: ink.withValues(alpha: 0.9)),
        ),
      ],
    );
  }
}

class _SteadyBlock extends StatelessWidget {
  const _SteadyBlock({required this.story, required this.noise});

  final WeekStory story;
  final Map<String, double?> noise;

  @override
  Widget build(BuildContext context) {
    const ink = Colors.white;
    final steadiest = story.steadiest;
    final values = [for (final d in Domain.values) noise[d.name]];
    final known = values.whereType<double>().toList();
    final lowest = known.isEmpty ? null : known.reduce(math.min);
    final favourite = story.favourite == null ? null : Games.of(story.favourite!).title;
    return _Block(
      colors: NTColors.blockMeadow,
      ink: ink,
      eyebrow: 'STEADIEST SIGNAL',
      semantics: steadiest == null
          ? 'Steadiest signal: still learning.'
          : 'Steadiest signal: ${steadiest.label}, the least day-to-day noise while learning.',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(steadiest?.label ?? 'Still learning', style: NTType.title1.copyWith(color: ink)),
                  const SizedBox(height: 2),
                  Text(
                    steadiest == null
                        ? 'Appears once your baseline is learned.'
                        : 'The least day-to-day noise while NeuroTrack learned your normal.',
                    style: NTType.footnote.copyWith(color: ink.withValues(alpha: 0.9)),
                  ),
                ],
              ),
            ),
            if (lowest != null) ...[
              const SizedBox(width: Space.md),
              SizedBox(
                width: 112,
                child: _Bars(
                  values: [for (final v in values) v == null ? 0.0 : lowest / v],
                  labels: const ['Sleep', 'Move', 'Mind'],
                  ink: ink,
                  height: 64,
                  highlight: steadiest == null ? null : Domain.values.indexOf(steadiest),
                ),
              ),
            ],
          ],
        ),
        if (favourite != null) ...[
          const SizedBox(height: Space.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: ShapeDecoration(shape: const StadiumBorder(), color: Colors.white.withValues(alpha: 0.18)),
            child: Text(
              'Most played: $favourite ×${story.favouriteCount}',
              style: NTType.caption.copyWith(color: ink, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }
}

/// The last seven days as a row of skies, and this week's good things.
class _SkyStrip extends StatelessWidget {
  const _SkyStrip({required this.story, required this.now});

  final WeekStory story;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final today = Dates.day(now);
    return GlassCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your sky, day by day', style: NTType.headline.copyWith(color: p.textPrimary)),
          const SizedBox(height: Space.md),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _Day(day: today.subtract(Duration(days: 6 - i)), mood: story.sky[i], today: i == 6)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Container(height: 0.6, color: p.hairline),
          const SizedBox(height: Space.md),
          Row(
            children: [
              GradientIcon(CupertinoIcons.sparkles, gradient: NTColors.tileWarm, size: 26),
              const SizedBox(width: Space.sm),
              Text('Good things this week', style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: Space.sm),
          if (story.goodThings.isEmpty)
            Text('Add one good thing when you check in — they collect here.', style: NTType.footnote.copyWith(color: p.textSecondary))
          else
            for (final g in story.goodThings.take(3))
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: Space.sm),
                      child: Container(width: 5, height: 5, decoration: const ShapeDecoration(shape: CircleBorder(), color: NTColors.sun)),
                    ),
                    Expanded(child: Text('“$g”', style: NTType.callout.copyWith(color: p.textSecondary))),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.mood, required this.today});

  final DateTime day;
  final MoodEntry? mood;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final w = mood?.weather;
    return Semantics(
      label: '${Dates.weekdayShort(day)}: ${w?.label ?? 'no check-in'}',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            Dates.weekdayLetter(day),
            style: NTType.caption.copyWith(color: today ? p.accent : p.textSecondary, fontWeight: today ? FontWeight.w800 : FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Container(
            width: 38,
            height: 38,
            decoration: ShapeDecoration(
              shape: CircleBorder(side: BorderSide(color: w == null ? p.textTertiary.withValues(alpha: 0.4) : Colors.transparent, width: 1.2)),
              gradient: w == null ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: w.colors),
            ),
            child: w == null ? null : Icon(w.icon, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
