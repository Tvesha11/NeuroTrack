import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/charts/rings.dart';
import '../../core/widgets/charts/sparkline.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/meadow_scene.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/models/mood_entry.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/baseline_engine.dart';
import '../../data/services/rituals.dart';
import '../../state/providers.dart';
import '../calm/calm_corner.dart';
import '../common/avatar.dart';
import '../common/copy.dart';
import '../common/launch.dart';
import '../insights/experiment_screen.dart';
import '../mood/mood_check_in_sheet.dart';
import '../profile/about_screen.dart';
import '../sleep/sleep_log_sheet.dart';

/// Everything the scene needs to know about today.
class _Sky {
  _Sky(WidgetRef ref)
      : report = ref.watch(reportProvider),
        rituals = ref.watch(ritualsProvider);

  final BaselineReport report;
  final DailyRituals rituals;

  Weather? get weather => rituals.mood?.weather;
  int get days => report.activeDays;
  double get growth => report.isEmpty ? 0 : (report.learningDay / BaselineEngine.learningDays).clamp(0.0, 1.0);
  bool get bloom => report.ready;

  /// Pip mirrors the person's inner weather — and is proud of them once
  /// the day's three small things are done.
  PipMood get pipMood {
    final mood = PipMood.fromWeather(weather);
    if (!rituals.allDone) return mood;
    return mood == PipMood.bright ? mood : PipMood.happy;
  }

  MeadowScene scene({double pipX = 0.62, double pipScale = 0.3}) => MeadowScene(
        weather: weather,
        clearing: rituals.progress,
        rainbow: rituals.allDone,
        daysCared: days,
        pipMood: pipMood,
        pipGrowth: growth,
        pipBloom: bloom,
        pipX: pipX,
        pipScale: pipScale,
      );
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Height of the phone meadow below the status bar. The status card
  /// overlaps its last [_overlap] pixels, resting on the grass.
  static const _heroBody = 316.0;
  static const _overlap = 30.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sky = _Sky(ref);
    final report = sky.report;
    final profile = ref.watch(profileProvider).value;
    final user = ref.watch(currentUserProvider);
    final preview = ref.watch(appConfigProvider).preview;
    final now = DateTime.now();
    final wide = Layout.isWide(context);
    final top = MediaQuery.paddingOf(context).top;

    final experiment = NTBanner(
      gradient: NTColors.bannerExperiment,
      eyebrow: 'The experiment',
      title: 'Is one signal ever enough?',
      body: 'See whether your combined signal is steadier than sleep, movement or cognition alone.',
      cta: 'Explore',
      art: VennArt(anchor: const Alignment(0.62, -0.05)),
      onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const ExperimentScreen())),
    );
    final science = NTBanner(
      gradient: NTColors.bannerScience,
      eyebrow: 'Why early matters',
      title: 'Change starts years before symptoms',
      body: 'Earlier signals could open the door to earlier care — and to trials while treatment can still help.',
      cta: 'Read the science',
      art: NeuralNetArt(seed: 7, density: 20),
      onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const AboutScreen())),
    );
    final signalsHeader = SectionHeader(
      'Your three signals',
      subtitle: 'Each compared with your own baseline',
      action: 'Insights',
      onAction: () => ref.read(navIndexProvider.notifier).go(3),
    );
    final notices = [
      if (preview) const _PreviewChip(),
      if (user != null && user.usesPassword && !user.emailVerified) const _VerifyEmailCard(),
    ];

    if (wide) {
      return NTPage(
        eyebrow: Dates.longDate(now),
        title: 'Today',
        subtitle: '${Dates.greeting(now)}, ${profile?.firstName ?? 'there'}',
        slivers: [
          if (notices.isNotEmpty) _Padded(child: Column(children: notices)),
          _Padded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: SizedBox(height: 468, child: _SceneCard(sky: sky))),
                const SizedBox(width: Space.xl),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StatusCard(sky: sky),
                      const SizedBox(height: Space.lg),
                      _TodaysThree(rituals: sky.rituals, report: report, inset: 0),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(child: SectionHeader('Your normal', subtitle: 'How your recent days compare with your baseline')),
          _Padded(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 7,
                    child: Column(
                      children: [
                        Expanded(child: _HeroCard(report: report, fill: true)),
                        const SizedBox(height: Space.xl),
                        const _StatsRow(),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xl),
                  const Expanded(flex: 5, child: _CalmCard(rows: 5)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: signalsHeader),
          _Padded(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, d) in Domain.values.indexed) ...[
                    if (i > 0) const SizedBox(width: Space.lg),
                    Expanded(child: _DomainCard(report: report.domains[d]!)),
                  ],
                ],
              ),
            ),
          ),
          _Padded(
            top: Space.huge,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [Expanded(child: experiment), const SizedBox(width: Space.xl), Expanded(child: science)],
              ),
            ),
          ),
          const _Disclaimer(),
        ],
      );
    }

    return NTPage(
      title: 'Today',
      hero: _SceneHero(sky: sky, firstName: profile?.firstName, initials: profile?.initials, photoUrl: profile?.photoUrl ?? user?.photoUrl),
      heroHeight: top + _heroBody - _overlap,
      slivers: [
        if (notices.isNotEmpty) _Padded(child: Column(children: notices)),
        SliverToBoxAdapter(child: _TodaysThree(rituals: sky.rituals, report: report)),
        SliverToBoxAdapter(
          child: SectionHeader(
            'Your normal',
            subtitle: 'Recent days compared with your baseline',
            action: 'Insights',
            onAction: () => ref.read(navIndexProvider.notifier).go(3),
          ),
        ),
        _Padded(child: _HeroCard(report: report)),
        SliverToBoxAdapter(child: signalsHeader),
        for (final d in Domain.values) _Padded(bottom: Space.md, child: _DomainCard(report: report.domains[d]!)),
        const SliverToBoxAdapter(child: SizedBox(height: Space.md)),
        const _Padded(child: _CalmCard(rows: 2)),
        _Padded(top: Space.xxl, child: experiment),
        const _Padded(top: Space.xl, child: _StatsRow()),
        _Padded(top: Space.xl, child: science),
        const _Disclaimer(),
      ],
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded({required this.child, this.top = 0, this.bottom = 0});

  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: EdgeInsets.fromLTRB(Space.gutter, top, Space.gutter, bottom),
        sliver: SliverToBoxAdapter(child: child),
      );
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
          child: Text(
            'NeuroTrack is a research screening tool. It does not diagnose, treat or predict any disease. '
            'Pip reflects how you say you feel — never your results.',
            style: NTType.footnote.copyWith(color: context.nt.textTertiary),
          ),
        ),
      );
}

/// Phone header: the living meadow, full-bleed under the status bar, with
/// the greeting, avatar and the inner-weather check-in.
class _SceneHero extends ConsumerWidget {
  const _SceneHero({required this.sky, this.firstName, this.initials, this.photoUrl});

  final _Sky sky;
  final String? firstName;
  final String? initials;
  final String? photoUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final top = MediaQuery.paddingOf(context).top;
    final now = DateTime.now();
    final ink = MeadowScene.inkOn(sky.weather, sky.rituals.progress, night: p.isDark);
    final height = top + HomeScreen._heroBody;
    // One box: the meadow behind, Pip's status card resting on its grass.
    return Stack(
      children: [
        Positioned(left: 0, right: 0, top: 0, height: height, child: sky.scene(pipX: 0.65)),
        Column(
          children: [
            SizedBox(height: height - HomeScreen._overlap),
            Padding(padding: const EdgeInsets.symmetric(horizontal: Space.gutter), child: _StatusCard(sky: sky)),
          ],
        ),
        Positioned(
          top: top + Space.sm,
          left: Space.gutter,
          right: Space.gutter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _SkyChip(child: Text(Dates.longDate(now).toUpperCase(), style: NTType.overline.copyWith(color: p.textPrimary, fontSize: 10.5))),
                  const Spacer(),
                  Pressable(
                    onTap: () => ref.read(navIndexProvider.notifier).go(4),
                    semanticLabel: 'Open profile',
                    focusRadius: 23,
                    child: Avatar(initials: initials ?? 'N', photoUrl: photoUrl, size: 44),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Semantics(
                header: true,
                child: Text(
                  '${Dates.greeting(now)},\n${firstName ?? 'there'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NTType.largeTitle.copyWith(color: ink, fontSize: 31, height: 1.08),
                ),
              ),
              const SizedBox(height: Space.md),
              _WeatherButton(weather: sky.weather, compact: true),
            ],
          ),
        ),
      ],
    );
  }
}

/// Website: the meadow as a large rounded card, with the check-in on it.
class _SceneCard extends StatelessWidget {
  const _SceneCard({required this.sky});

  final _Sky sky;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.xl);
    return DecoratedBox(
      decoration: ShapeDecoration(shape: RoundedSuperellipseBorder(borderRadius: br), shadows: glassShadows(context.nt)),
      child: ClipRSuperellipse(
        borderRadius: br,
        child: Stack(
          children: [
            Positioned.fill(child: sky.scene(pipX: 0.6, pipScale: 0.32)),
            Positioned(left: Space.xl, top: Space.xl, child: _WeatherButton(weather: sky.weather)),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: GlassRimPainter(borderRadius: br, color: Colors.white.withValues(alpha: 0.7), border: Colors.white.withValues(alpha: 0.12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small frosted chip for text that sits on the sky.
class _SkyChip extends StatelessWidget {
  const _SkyChip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GlassSurface(
        radius: Radii.pill,
        strong: true,
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
        child: child,
      );
}

/// "How's your inner weather?" — or today's answer once checked in.
class _WeatherButton extends StatelessWidget {
  const _WeatherButton({required this.weather, this.compact = false});

  final Weather? weather;

  /// Short label, for the phone sky where Pip needs the room.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final w = weather;
    return Pressable(
      onTap: () => showMoodCheckIn(context),
      semanticLabel: w == null ? 'Check in: how’s your inner weather?' : 'Today’s inner weather: ${w.label}. Change it.',
      excludeSemantics: true,
      focusRadius: 22,
      child: GlassSurface(
        radius: Radii.pill,
        strong: true,
        shadow: true,
        padding: const EdgeInsets.fromLTRB(6, 6, Space.md, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: ShapeDecoration(
                shape: const CircleBorder(),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: (w ?? Weather.partly).colors),
              ),
              child: Icon(w?.icon ?? CupertinoIcons.cloud_sun_fill, size: 16, color: Colors.white),
            ),
            const SizedBox(width: Space.sm),
            Text(
              compact ? (w?.label ?? 'Check in') : (w == null ? 'How’s your inner weather?' : '${w.label} · ${w.feeling.toLowerCase()}'),
              style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: Space.xs),
            Icon(w == null ? CupertinoIcons.chevron_right : CupertinoIcons.pencil, size: 14, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Pip's line for the day and a sky-progress bar: the sun climbs as the
/// day's three small things get done.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.sky});

  final _Sky sky;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final r = sky.rituals;
    final next = MeadowScene.nextMilestone(sky.days);
    return GlassSurface(
      radius: Radii.xl,
      strong: true,
      shadow: true,
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${pipFeeling(sky.weather)}${r.allDone ? ' — and proud of you' : ''}', style: NTType.title3.copyWith(color: p.textPrimary)),
                    const SizedBox(height: 2),
                    Text(r.encouragement, style: NTType.footnote.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              _DoneChip(done: r.done),
            ],
          ),
          const SizedBox(height: Space.md),
          _SkyProgress(value: r.progress),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Icon(CupertinoIcons.tree, size: 14, color: p.ink(NTColors.meadow)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  sky.days == 0
                      ? 'Your meadow starts with your first check-in'
                      : 'Your meadow · ${sky.days} day${sky.days == 1 ? '' : 's'} of care${next == null ? ' · in full bloom' : ' · next: ${next[0].toLowerCase()}${next.substring(1)}'}',
                  maxLines: 2,
                  style: NTType.caption.copyWith(color: p.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoneChip extends StatelessWidget {
  const _DoneChip({required this.done});

  final int done;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: NTColors.meadow.withValues(alpha: p.isDark ? 0.2 : 0.14)),
      child: Text('$done / ${DailyRituals.total} done', style: NTType.caption.copyWith(color: p.ink(NTColors.meadow), fontWeight: FontWeight.w800)),
    );
  }
}

class _SkyProgress extends StatelessWidget {
  const _SkyProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Semantics(
      label: 'Today’s progress',
      value: '${(value * 100).round()} percent',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: context.reduceMotion ? Duration.zero : Motion.slower,
        curve: Motion.emphasized,
        builder: (context, v, _) => LayoutBuilder(
          builder: (context, box) {
            const h = 12.0;
            const sun = 24.0;
            final x = (box.maxWidth - sun) * v;
            return SizedBox(
              height: sun,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (sun - h) / 2,
                    height: h,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.textPrimary.withValues(alpha: p.isDark ? 0.12 : 0.08)),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: (sun - h) / 2,
                    height: h,
                    width: math.max(h, x + sun / 2),
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(shape: StadiumBorder(), gradient: LinearGradient(colors: [Color(0xFF7BD49A), Color(0xFF2FA36B)])),
                    ),
                  ),
                  Positioned(
                    left: x,
                    top: 0,
                    child: Container(
                      width: sun,
                      height: sun,
                      decoration: ShapeDecoration(
                        shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
                        gradient: const RadialGradient(center: Alignment(-0.3, -0.3), colors: [Color(0xFFFFF1B8), Color(0xFFFFC23D)]),
                        shadows: [BoxShadow(color: const Color(0xFFFFC23D).withValues(alpha: 0.5), blurRadius: 10, spreadRadius: -1)],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Today's three: check in, sleep log, today's tasks — and the next step.
class _TodaysThree extends ConsumerWidget {
  const _TodaysThree({required this.rituals, required this.report, this.inset = Space.gutter});

  final DailyRituals rituals;
  final BaselineReport report;
  final double inset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = rituals;
    final mood = r.mood;
    final next = nextCheckInGame(report);
    final nights = ref.watch(sleepProvider).value;
    final lastNight = nights == null || nights.isEmpty ? null : (nights.toList()..sort((a, b) => b.wakeTime.compareTo(a.wakeTime))).first;

    final (String? cta, IconData? ctaIcon, VoidCallback? onCta) = !r.checkedIn
        ? ('Check in with Pip', CupertinoIcons.cloud_sun_fill, () => showMoodCheckIn(context))
        : !r.sleepLogged
            ? ('Log last night’s sleep', CupertinoIcons.moon_zzz_fill, () => showSleepLogSheet(context))
            : next != null
                ? (r.tasksDone == 0 ? 'Start today’s tasks' : 'Continue · ${Games.of(next).title}', CupertinoIcons.play_fill, () => openGame(context, next))
                : (null, null, null);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (inset > 0)
            SectionHeader('Today’s three', subtitle: 'Small things for a clearer sky', inset: 0)
          else
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: Text('Today’s three', style: NTType.title2.copyWith(color: context.nt.textPrimary)),
            ),
          _RitualRow(
            icon: mood?.weather.icon ?? CupertinoIcons.cloud_sun_fill,
            gradient: mood?.weather.colors ?? NTColors.tileSky,
            title: 'Check in with yourself',
            subtitle: mood == null ? 'How’s your inner weather? · 20 sec' : '${mood.weather.label} · ${Dates.time(mood.at)}',
            done: r.checkedIn,
            onTap: () => showMoodCheckIn(context),
          ),
          const SizedBox(height: Space.sm),
          _RitualRow(
            icon: CupertinoIcons.moon_zzz_fill,
            gradient: NTColors.sleep,
            title: 'Log last night’s sleep',
            subtitle: r.sleepLogged && lastNight != null ? '${Dates.duration(lastNight.duration)} · logged' : 'About 20 seconds',
            done: r.sleepLogged,
            onTap: () => showSleepLogSheet(context, initial: r.sleepLogged ? lastNight : null),
          ),
          const SizedBox(height: Space.sm),
          _RitualRow(
            icon: CupertinoIcons.play_fill,
            gradient: NTColors.tileMeadow,
            title: 'Today’s tasks',
            subtitle: r.tasksComplete ? 'All ${r.tasksTotal} done · thank you' : '${r.tasksDone} of ${r.tasksTotal} done · about 4 min',
            done: r.tasksComplete,
            progress: r.tasksTotal == 0 ? 0 : r.tasksDone / r.tasksTotal,
            onTap: () => next == null ? ref.read(navIndexProvider.notifier).go(1) : openGame(context, next),
          ),
          const SizedBox(height: Space.lg),
          if (cta != null)
            NTButton(label: cta, icon: ctaIcon, onPressed: onCta)
          else
            NTButton.glass(label: 'Clear skies · take a calm minute', icon: CupertinoIcons.wind, onPressed: () => openCalm(context, 'sigh')),
        ],
      ),
    );
  }
}

class _RitualRow extends StatelessWidget {
  const _RitualRow({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
    this.progress,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  /// Partial progress (tasks), shown as a ring until done.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      semanticLabel: '$title. $subtitle. ${done ? 'Done' : 'Not done yet'}',
      excludeSemantics: true,
      child: GlassSurface(
        radius: Radii.lg,
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
        child: Row(
          children: [
            GradientIcon(icon, gradient: gradient, size: 42),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NTType.headline.copyWith(color: p.textPrimary)),
                  Text(subtitle, style: NTType.footnote.copyWith(color: p.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            _Check(done: done, progress: progress),
          ],
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.done, this.progress});

  final bool done;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return AnimatedSwitcher(
      duration: Motion.normal,
      transitionBuilder: (child, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Motion.spring), child: child),
      child: done
          ? Container(
              key: const ValueKey(true),
              width: 30,
              height: 30,
              decoration: const ShapeDecoration(shape: CircleBorder(), gradient: LinearGradient(colors: [Color(0xFF4CC383), Color(0xFF1F8A57)])),
              child: const Icon(CupertinoIcons.checkmark_alt, size: 18, color: Colors.white),
            )
          : SizedBox(
              key: const ValueKey(false),
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                value: progress == null || progress == 0 ? 1 : progress,
                strokeWidth: 2.2,
                backgroundColor: progress == null || progress == 0 ? null : p.textTertiary.withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation(progress == null || progress == 0 ? p.textTertiary.withValues(alpha: 0.45) : NTColors.meadow),
              ),
            ),
    );
  }
}

/// "Need a moment?" — a few calm-corner exercises.
class _CalmCard extends StatelessWidget {
  const _CalmCard({required this.rows});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return GlassSurface(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Pip(size: 48, mood: PipMood.calm, animate: false),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Need a moment?', style: NTType.title3.copyWith(color: p.textPrimary)),
                    Text('Breathe or ground yourself with Pip. Not measured — just for you.', style: NTType.footnote.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          for (final (i, e) in CalmExercise.all.take(rows).indexed) ...[
            if (i > 0) const SizedBox(height: Space.sm),
            CalmRow(exercise: e, compact: true),
          ],
        ],
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip();

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Row(
        children: [
          Flexible(
            child: GlassSurface(
              radius: Radii.pill,
              tint: NTColors.amber,
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.sparkles, size: 13, color: p.ink(NTColors.amber)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Preview · demo data on this device', style: NTType.caption.copyWith(color: p.textPrimary)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifyEmailCard extends ConsumerStatefulWidget {
  const _VerifyEmailCard();

  @override
  ConsumerState<_VerifyEmailCard> createState() => _VerifyEmailCardState();
}

class _VerifyEmailCardState extends ConsumerState<_VerifyEmailCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showToast(context, done);
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, e.message, icon: CupertinoIcons.exclamationmark_triangle_fill);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final auth = ref.read(authServiceProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: GlassCard(
        tint: NTColors.amber,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(CupertinoIcons.envelope_badge_fill, color: p.ink(NTColors.amber)),
                const SizedBox(width: Space.sm),
                Text('Verify your email', style: NTType.headline.copyWith(color: p.textPrimary)),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text('We sent a link to ${ref.watch(currentUserProvider)?.email ?? 'your inbox'}. It keeps your research data tied to you.',
                style: NTType.footnote.copyWith(color: p.textSecondary)),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: NTButton.glass(
                    label: 'Resend',
                    height: 44,
                    loading: _busy,
                    onPressed: () => _run(auth.sendEmailVerification, 'Verification email sent'),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: NTButton(
                    label: 'I’ve verified',
                    height: 44,
                    onPressed: _busy ? null : () => _run(() async => auth.reload(), 'Checked your status'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.report, this.fill = false});

  final BaselineReport report;

  /// Grows to the height it is given (website bento row), spreading its
  /// rings and legend apart.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final (title, body) = heroCopy(report);
    final learning = report.signal == Signal.learning || report.isEmpty;
    final rings = [
      for (final d in Domain.values)
        RingData(
          learning || report.domains[d]!.match == null ? report.domains[d]!.countProgress : report.domains[d]!.match! / 100,
          d.gradient,
        ),
    ];
    final Widget center = learning
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Day ${math.max(1, math.min(report.learningDay, BaselineEngine.learningDays))}',
                style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 17),
              ),
              Text('of ${BaselineEngine.learningDays}', style: NTType.caption.copyWith(color: p.textSecondary, fontSize: 10.5)),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                report.match == null ? '—' : '${report.match!.round()}%',
                style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 21),
              ),
              Text('match', style: NTType.caption.copyWith(color: p.textSecondary, fontSize: 10.5)),
            ],
          );

    return GlassSurface(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        children: [
          Row(
            children: [
              ActivityRings(rings: rings, size: fill ? 168 : 142, stroke: fill ? 14 : 12, gap: 3, center: center),
              const SizedBox(width: Space.xl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill(report.isEmpty ? Signal.learning : report.signal, short: true),
                    const SizedBox(height: Space.sm),
                    Text(title, style: NTType.title2.copyWith(color: p.textPrimary)),
                    const SizedBox(height: Space.xs),
                    Text(body, style: NTType.footnote.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          if (fill) Expanded(child: _CombinedTrend(report: report)),
          const SizedBox(height: Space.lg),
          Container(height: 0.6, color: p.hairline),
          const SizedBox(height: Space.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in Domain.values)
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: ShapeDecoration(shape: const CircleBorder(), gradient: LinearGradient(colors: d.gradient)),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.label, style: NTType.caption.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
                            Text(report.domains[d]!.signal.short, style: NTType.caption.copyWith(color: p.textSecondary, fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The last two weeks of the combined signal, for the roomier website card.
class _CombinedTrend extends StatelessWidget {
  const _CombinedTrend({required this.report});

  final BaselineReport report;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final points = report.trend.length > 14 ? report.trend.sublist(report.trend.length - 14) : report.trend;
    if (points.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('LAST TWO WEEKS', style: NTType.overline.copyWith(color: p.textTertiary)),
              const Spacer(),
              Text('Band = your normal range', style: NTType.caption.copyWith(color: p.textTertiary)),
            ],
          ),
          const SizedBox(height: Space.md),
          Sparkline(values: [for (final o in points) -o.value], colors: NTColors.aurora, height: 72, band: (-1.0, 1.0)),
        ],
      ),
    );
  }
}

class _DomainCard extends StatelessWidget {
  const _DomainCard({required this.report});

  final DomainReport report;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final d = report.domain;
    final ready = report.features.where((f) => f.ready).length;
    final values = report.trend.length > 14 ? report.trend.sublist(report.trend.length - 14) : report.trend;
    return Pressable(
      onTap: () => openDomain(context, d),
      scale: 0.98,
      semanticLabel: '${d.label}. ${report.signal.label}.',
      child: GlassSurface(
        radius: Radii.lg,
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            GradientIcon(d.icon, gradient: d.gradient, size: 44),
            const SizedBox(width: Space.md),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.label, style: NTType.headline.copyWith(color: p.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    ready == 0 ? 'Learning · ${report.observations} plays so far' : '$ready of ${report.features.length} signals learned',
                    style: NTType.footnote.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: Space.sm),
                  StatusPill(report.signal, short: true),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              flex: 4,
              child: Sparkline(
                values: [for (final o in values) -o.value],
                colors: d.gradient,
                height: 50,
                band: values.isEmpty ? null : (-1.0, 1.0),
              ),
            ),
            const SizedBox(width: Space.xs),
            Icon(CupertinoIcons.chevron_right, size: 16, color: p.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// Gentle numbers — days shown up this week rather than a streak to break.
class _StatsRow extends ConsumerWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportProvider);
    final story = ref.watch(weekStoryProvider);
    final items = [
      (CupertinoIcons.sun_max_fill, NTColors.tileWarm, '${story.daysThisWeek}/7', 'days this week'),
      (CupertinoIcons.bolt_fill, NTColors.tileMeadow, '${report.totalSessions}', 'tasks played'),
      (CupertinoIcons.chart_pie_fill, NTColors.tileSky, '${(report.progress * 100).round()}%', 'baseline learned'),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: Space.md),
          Expanded(
            child: GlassSurface(
              radius: Radii.lg,
              padding: const EdgeInsets.all(Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GradientIcon(items[i].$1, gradient: items[i].$2, size: 30),
                  const SizedBox(height: Space.md),
                  Text(items[i].$3, style: NTType.metricSmall.copyWith(color: context.nt.textPrimary)),
                  const SizedBox(height: 2),
                  Text(items[i].$4, style: NTType.caption.copyWith(color: context.nt.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
