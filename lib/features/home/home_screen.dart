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
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../common/avatar.dart';
import '../common/copy.dart';
import '../common/launch.dart';
import '../insights/experiment_screen.dart';
import '../profile/about_screen.dart';
import '../sleep/sleep_log_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final profile = ref.watch(profileProvider).value;
    final user = ref.watch(currentUserProvider);
    final preview = ref.watch(appConfigProvider).preview;
    final now = DateTime.now();
    final wide = Layout.isWide(context);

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
      subtitle: wide ? 'Each compared with your own baseline' : null,
      action: 'Insights',
      onAction: () => ref.read(navIndexProvider.notifier).go(3),
    );

    return NTPage(
      eyebrow: Dates.longDate(now),
      title: 'Today',
      subtitle: '${Dates.greeting(now)}, ${profile?.firstName ?? 'there'}',
      // On the website the avatar already sits in the top bar.
      trailing: wide
          ? null
          : Pressable(
              onTap: () => ref.read(navIndexProvider.notifier).go(4),
              semanticLabel: 'Open profile',
              focusRadius: 23,
              child: Avatar(initials: profile?.initials ?? 'N', photoUrl: profile?.photoUrl ?? user?.photoUrl, size: 46),
            ),
      slivers: [
        if (preview)
          const _Padded(child: _PreviewChip()),
        if (user != null && user.usesPassword && !user.emailVerified)
          const _Padded(child: _VerifyEmailCard()),
        if (wide) ...[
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
                        _StatsRow(report: report),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xl),
                  Expanded(flex: 5, child: _CheckInCard(report: report, titled: true)),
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
                children: [
                  Expanded(child: experiment),
                  const SizedBox(width: Space.xl),
                  Expanded(child: science),
                ],
              ),
            ),
          ),
        ] else ...[
          _Padded(child: _HeroCard(report: report)),
          const SliverToBoxAdapter(child: SectionHeader('Today’s check-in', subtitle: 'About four minutes · rotates daily')),
          _Padded(child: _CheckInCard(report: report)),
          SliverToBoxAdapter(child: signalsHeader),
          for (final d in Domain.values)
            _Padded(bottom: Space.md, child: _DomainCard(report: report.domains[d]!)),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
          _Padded(child: experiment),
          _Padded(top: Space.xl, child: _StatsRow(report: report)),
          _Padded(top: Space.xl, child: science),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
            child: Text(
              'NeuroTrack is a research screening tool. It does not diagnose, treat or predict any disease.',
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ),
        ),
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
                style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 20),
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

class _CheckInCard extends ConsumerWidget {
  const _CheckInCard({required this.report, this.titled = false});

  final BaselineReport report;

  /// Carries its own heading (website layout, where it sits in a column).
  final bool titled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final plan = BaselineEngine.planFor(report.now);
    final done = plan.where(report.playedToday.contains).length + (report.sleepLoggedToday ? 1 : 0);
    final total = plan.length + 1;
    final next = nextCheckInGame(report);
    return GlassSurface(
      radius: Radii.xl,
      padding: EdgeInsets.all(titled ? Space.xl : Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titled) ...[
            Text('Today’s check-in', style: NTType.title2.copyWith(color: p.textPrimary)),
            const SizedBox(height: 2),
            Text('About four minutes · rotates daily', style: NTType.footnote.copyWith(color: p.textSecondary)),
            const SizedBox(height: Space.lg),
          ],
          Row(
            children: [
              Text('$done of $total done', style: NTType.subhead.copyWith(color: p.textSecondary)),
              const Spacer(),
              Text('${(done / total * 100).round()}%', style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: Space.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: done / total),
              duration: Motion.slower,
              curve: Motion.emphasized,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 7,
                backgroundColor: p.textPrimary.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation(NTColors.mist),
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          _CheckRow(
            icon: CupertinoIcons.moon_zzz_fill,
            gradient: NTColors.sleep,
            title: 'Sleep log',
            subtitle: 'How did last night go?',
            done: report.sleepLoggedToday,
            onTap: () => showSleepLogSheet(context),
          ),
          for (final g in plan)
            _CheckRow(
              icon: Games.of(g).icon,
              gradient: Games.of(g).gradient,
              title: Games.of(g).title,
              subtitle: '${Games.of(g).tagline} · ${Games.of(g).duration}',
              done: report.playedToday.contains(g),
              onTap: () => openGame(context, g),
            ),
          const SizedBox(height: Space.md),
          NTButton(
            label: next == null ? 'All done for today' : (done == 0 ? 'Start check-in' : 'Continue · ${Games.of(next).title}'),
            icon: next == null ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.play_fill,
            onPressed: next == null ? null : () => openGame(context, next),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      semanticLabel: '$title. ${done ? 'Done' : 'Not done yet'}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            GradientIcon(icon, gradient: gradient, size: 38),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: NTType.headline.copyWith(
                      color: done ? p.textSecondary : p.textPrimary,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: p.textTertiary,
                    ),
                  ),
                  Text(subtitle, style: NTType.footnote.copyWith(color: p.textTertiary)),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: Motion.normal,
              child: done
                  ? Icon(CupertinoIcons.checkmark_circle_fill, key: const ValueKey(1), color: p.ink(NTColors.emerald), size: 26)
                  : Icon(CupertinoIcons.circle, key: const ValueKey(0), color: p.textTertiary.withValues(alpha: 0.6), size: 26),
            ),
          ],
        ),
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

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.report});

  final BaselineReport report;

  @override
  Widget build(BuildContext context) {
    final items = [
      (CupertinoIcons.flame_fill, NTColors.tileWarm, '${report.streak}', report.streak == 1 ? 'day streak' : 'day streak'),
      (CupertinoIcons.bolt_fill, NTColors.tileSky, '${report.totalSessions}', 'tasks played'),
      (CupertinoIcons.calendar, NTColors.tileOcean, '${report.activeDays}', 'active days'),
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
