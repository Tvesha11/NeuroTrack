import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/charts/sleep_chart.dart';
import '../../core/widgets/charts/sparkline.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/domain.dart';
import '../../data/models/sleep_entry.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../calm/calm_corner.dart';
import 'bedside_mode_screen.dart';
import 'sleep_log_sheet.dart';

class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key});

  Future<void> _bedside(BuildContext context) async {
    final entry = await Navigator.of(context).push<SleepEntry>(
      CupertinoPageRoute(fullscreenDialog: true, builder: (_) => const BedsideModeScreen()),
    );
    if (entry != null && context.mounted) await showSleepLogSheet(context, initial: entry, fromBedside: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final nights = [...?ref.watch(sleepProvider).value]..sort((a, b) => b.wakeTime.compareTo(a.wakeTime));
    final report = ref.watch(reportProvider);
    final domain = report.domains[Domain.sleep]!;
    final now = DateTime.now();
    final last = nights.isEmpty ? null : nights.first;
    final recentLast = last != null && Dates.daysBetween(last.wakeTime, now) <= 1;
    final week = nights.where((n) => Dates.daysBetween(n.wakeTime, now) < 7).toList();

    final wide = Layout.isWide(context);
    final banner = NTBanner(
      gradient: NTColors.bannerSleep,
      eyebrow: recentLast ? Dates.relative(last.wakeTime, now) == 'Today' ? 'Last night' : 'Night before' : 'Sleep log',
      title: recentLast ? Dates.duration(last.duration) : 'How did you sleep?',
      body: recentLast
          ? '${Dates.time(last.bedtime)} → ${Dates.time(last.wakeTime)} · '
              '${last.awakenings} awakening${last.awakenings == 1 ? '' : 's'}'
          : 'A 20-second morning log keeps your sleep baseline accurate.',
      cta: report.sleepLoggedToday ? 'Edit' : 'Log last night',
      art: NightSkyArt(),
      minHeight: 200,
      textWidth: wide ? 0.6 : 0.7,
      footer: recentLast ? _QualityMoons(quality: last.quality) : null,
      onTap: () => showSleepLogSheet(context, initial: report.sleepLoggedToday ? last : null),
    );
    final logTile = _ActionTile(
      icon: CupertinoIcons.pencil_outline,
      gradient: NTColors.sleep,
      title: 'Log sleep',
      subtitle: wide ? 'A 20-second manual entry' : 'Manual entry',
      onTap: () => showSleepLogSheet(context),
    );
    final bedsideTile = _ActionTile(
      icon: CupertinoIcons.bed_double_fill,
      gradient: NTColors.tileSky,
      title: wide ? 'Bedside Mode' : 'Bedside',
      subtitle: wide ? 'Your phone’s motion sensor tracks the night' : 'Motion sensor',
      onTap: () => _bedside(context),
    );
    final weekCard = GlassCard(
      radius: Radii.xl,
      padding: EdgeInsets.all(wide ? Space.xl : Space.lg),
      child: Column(
        children: [
          SleepRangeChart(nights: nights, today: now),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              _Stat(
                label: 'Average',
                value: week.isEmpty ? '—' : Dates.duration(Duration(minutes: Stats.mean(week.map((n) => n.duration.inMinutes.toDouble())).round())),
              ),
              _Stat(
                label: 'Typical bedtime',
                value: week.isEmpty ? '—' : Dates.time(_typicalBedtime(week)),
              ),
              _Stat(label: 'Nights logged', value: '${week.length}/7'),
            ],
          ),
        ],
      ),
    );
    final windDown = SliverPadding(
      padding: EdgeInsets.fromLTRB(Space.gutter, wide ? Space.xl : Space.md, Space.gutter, 0),
      sliver: SliverToBoxAdapter(child: CalmRow(exercise: CalmExercise.byId('478'))),
    );
    const weekTitle = ('This week', 'Bedtime to wake time, last 7 nights');
    final signalsTitle = ('Your sleep signals', domain.signal == Signal.learning ? 'Learning — about five nights each' : domain.signal.label);

    return NTPage(
      title: 'Sleep',
      subtitle: 'Duration · schedule · movement · awakenings',
      slivers: [
        if (wide) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: banner),
                    const SizedBox(width: Space.xl),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: logTile),
                          const SizedBox(height: Space.lg),
                          Expanded(child: bedsideTile),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          windDown,
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [SectionHeader(weekTitle.$1, subtitle: weekTitle.$2, inset: 0), weekCard],
                    ),
                  ),
                  const SizedBox(width: Space.xl),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(signalsTitle.$1, subtitle: signalsTitle.$2, inset: 0),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          crossAxisCount: 2,
                          mainAxisSpacing: Space.md,
                          crossAxisSpacing: Space.md,
                          childAspectRatio: 1.45,
                          children: [for (final f in domain.features) _FeatureTile(report: f)],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(child: banner),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, 0),
            sliver: SliverToBoxAdapter(
              // Equal heights even when a label wraps at large text sizes.
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: logTile),
                    const SizedBox(width: Space.md),
                    Expanded(child: bedsideTile),
                  ],
                ),
              ),
            ),
          ),
          windDown,
          SliverToBoxAdapter(child: SectionHeader(weekTitle.$1, subtitle: weekTitle.$2)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(child: weekCard),
          ),
          SliverToBoxAdapter(child: SectionHeader(signalsTitle.$1, subtitle: signalsTitle.$2)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: Space.md,
              crossAxisSpacing: Space.md,
              childAspectRatio: 1.02,
              children: [for (final f in domain.features) _FeatureTile(report: f)],
            ),
          ),
        ],
        if (nights.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: Space.sm)),
          SliverToBoxAdapter(
            child: GroupedSection(
              header: 'History',
              footer: 'Tap a night to edit it. Sleep is self-reported unless Bedside Mode recorded it.',
              children: [
                for (final n in nights.take(14))
                  GroupedTile(
                    icon: n.source == SleepSource.bedside ? CupertinoIcons.bed_double_fill : CupertinoIcons.moon_fill,
                    gradient: n.source == SleepSource.bedside ? NTColors.tileSky : NTColors.sleep,
                    title: '${Dates.weekdayShort(n.wakeTime)}, ${Dates.shortDate(n.wakeTime)}',
                    subtitle: '${Dates.time(n.bedtime)} → ${Dates.time(n.wakeTime)} · ${n.awakenings} woke',
                    value: Dates.duration(n.duration),
                    onTap: () => showSleepLogSheet(context, initial: n),
                  ),
              ],
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
            child: Text(
              'Changes in sleep timing and fragmentation are among the earliest everyday signals studied in '
              'neurodegenerative research — which is why sleep is one of NeuroTrack’s three domains.',
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ),
        ),
      ],
    );
  }

  static DateTime _typicalBedtime(List<SleepEntry> week) {
    // Circular mean around midnight.
    final mins = week.map((n) {
      final m = n.bedtime.hour * 60 + n.bedtime.minute;
      return m < 12 * 60 ? m + 1440 : m;
    }).toList()
      ..sort();
    final median = mins[mins.length ~/ 2] % 1440;
    return DateTime(2000, 1, 1, median ~/ 60, median % 60);
  }
}

class _QualityMoons extends StatelessWidget {
  const _QualityMoons({required this.quality});

  final int quality;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Quality $quality of 5',
        child: Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  i <= quality ? CupertinoIcons.moon_fill : CupertinoIcons.moon,
                  size: 16,
                  color: Colors.white.withValues(alpha: i <= quality ? 0.95 : 0.45),
                ),
              ),
          ],
        ),
      );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.gradient, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      child: GlassSurface(
        radius: Radii.lg,
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            GradientIcon(icon, gradient: gradient, size: 38),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NTType.headline.copyWith(color: p.textPrimary, fontSize: 15.5)),
                  Text(subtitle, style: NTType.caption.copyWith(color: p.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: NTType.headline.copyWith(color: p.textPrimary, fontFeatures: NTType.tabular)),
          Text(label, style: NTType.caption.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.report});

  final FeatureReport report;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final f = report.def;
    final value = report.recentMedian ?? report.latest?.value;
    final series = report.series.length > 14 ? report.series.sublist(report.series.length - 14) : report.series;
    return GlassSurface(
      radius: Radii.lg,
      padding: const EdgeInsets.all(Space.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(f.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NTType.subhead.copyWith(color: p.textSecondary)),
          const SizedBox(height: Space.xs),
          Text(value == null ? '—' : f.format(value), style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 22)),
          const Spacer(),
          Sparkline(values: [for (final o in series) o.value], colors: NTColors.sleep, height: 30, strokeWidth: 2),
          const SizedBox(height: Space.sm),
          StatusPill(report.signal, short: true),
        ],
      ),
    );
  }
}
