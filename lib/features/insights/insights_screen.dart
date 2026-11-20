import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/charts/trend_chart.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/domain.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../common/copy.dart';
import '../common/launch.dart';
import 'experiment_screen.dart';
import 'week_story_section.dart';

List<Observation> _window(List<Observation> points, int? days, DateTime now) =>
    days == null ? points : points.where((o) => Dates.daysBetween(o.time, now) < days).toList();

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _range = 30;

  int? get _days => _range == 0 ? null : _range;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final trend = _window(report.trend, _days, report.now);

    final wide = Layout.isWide(context);
    final range = NTSegmented<int>(
      segments: const {14: '2 weeks', 30: 'Month', 0: 'All'},
      value: _range,
      onChanged: (v) => setState(() => _range = v),
    );
    final combined = GlassCard(
      radius: Radii.xl,
      padding: EdgeInsets.all(wide ? Space.xxl : Space.xl),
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
                    Text('COMBINED SIGNAL', style: NTType.overline.copyWith(color: p.accent)),
                    const SizedBox(height: Space.xs),
                    Text(heroCopy(report).$1, style: (wide ? NTType.title1 : NTType.title2).copyWith(color: p.textPrimary)),
                  ],
                ),
              ),
              if (report.match != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${report.match!.round()}%', style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: wide ? 36 : 28)),
                    Text('baseline match', style: NTType.caption.copyWith(color: p.textSecondary)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: Space.sm),
          StatusPill(report.isEmpty ? Signal.learning : report.signal, short: true),
          const SizedBox(height: Space.xl),
          TrendChart(
            points: trend,
            colors: NTColors.aurora,
            height: wide ? 280 : 196,
            band: (-1, 1),
            bandLabel: 'Your normal range',
            threshold: BaselineEngine.monitorZ,
            thresholdLabel: 'Worth monitoring',
            learningEnd: report.learningEnd,
            minY: -2,
            describe: (o) => describeDrift(o.value),
          ),
          const SizedBox(height: Space.sm),
          Text(
            wide ? 'Higher means further from your normal. Hover or drag across the chart to explore.' : 'Higher means further from your normal. Touch and drag to explore.',
            style: NTType.footnote.copyWith(color: p.textTertiary),
          ),
        ],
      ),
    );
    final experiment = NTBanner(
      gradient: NTColors.bannerInsights,
      eyebrow: 'The experiment',
      title: 'Combined vs. single signals',
      body: 'Is your combined signal steadier — and quicker to show real change — than any one domain?',
      cta: 'See your results',
      art: VennArt(anchor: const Alignment(0.6, -0.05)),
      onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const ExperimentScreen())),
    );
    const howToRead = [
      GroupedTile(
        icon: CupertinoIcons.hourglass,
        gradient: NTColors.tileOcean,
        title: 'Learning period',
        subtitle: 'Your first 14 days set your personal baseline.',
        chevron: false,
      ),
      GroupedTile(
        icon: CupertinoIcons.checkmark_seal_fill,
        gradient: NTColors.tileMint,
        title: 'Your normal range',
        subtitle: 'Where your results usually fall, day to day.',
        chevron: false,
      ),
      GroupedTile(
        icon: CupertinoIcons.flag_fill,
        gradient: NTColors.tileWarm,
        title: 'Worth monitoring',
        subtitle: 'A sustained move well outside your range. Not a diagnosis.',
        chevron: false,
      ),
    ];

    return NTPage(
      title: 'Insights',
      subtitle: 'You, compared with your own normal',
      trailing: wide ? SizedBox(width: 360, child: range) : null,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(child: WeekStorySection(wide: wide)),
        ),
        SliverToBoxAdapter(
          child: SectionHeader('Your signals', subtitle: wide ? 'The combined signal and each domain, against your normal' : 'Against your normal'),
        ),
        if (!wide)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(child: range),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(Space.gutter, wide ? 0 : Space.lg, Space.gutter, 0),
          sliver: SliverToBoxAdapter(child: combined),
        ),
        const SliverToBoxAdapter(child: SectionHeader('By domain')),
        if (wide)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, d) in Domain.values.indexed) ...[
                      if (i > 0) const SizedBox(width: Space.lg),
                      Expanded(child: _DomainTrendCard(report: report.domains[d]!, days: _days, now: report.now)),
                    ],
                  ],
                ),
              ),
            ),
          )
        else
          for (final d in Domain.values)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, Space.md),
              sliver: SliverToBoxAdapter(child: _DomainTrendCard(report: report.domains[d]!, days: _days, now: report.now)),
            ),
        if (wide)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.huge, Space.gutter, 0),
            sliver: SliverToBoxAdapter(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: experiment),
                    const SizedBox(width: Space.xl),
                    Expanded(
                      child: GlassSurface(
                        radius: Radii.xl,
                        padding: const EdgeInsets.symmetric(vertical: Space.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xs),
                              child: Text('How to read this', style: NTType.title3.copyWith(color: p.textPrimary)),
                            ),
                            ...howToRead,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, 0),
            sliver: SliverToBoxAdapter(child: experiment),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: Space.sm)),
          const SliverToBoxAdapter(child: GroupedSection(header: 'How to read this', children: howToRead)),
        ],
      ],
    );
  }
}

class _DomainTrendCard extends StatelessWidget {
  const _DomainTrendCard({required this.report, required this.days, required this.now});

  final DomainReport report;
  final int? days;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final d = report.domain;
    return Pressable(
      onTap: () => openDomain(context, d),
      scale: 0.985,
      semanticLabel: '${d.label} details. ${report.signal.label}.',
      child: GlassCard(
        radius: Radii.xl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GradientIcon(d.icon, gradient: d.gradient, size: 36),
                const SizedBox(width: Space.md),
                Expanded(child: Text(d.label, style: NTType.headline.copyWith(color: p.textPrimary))),
                StatusPill(report.signal, short: true),
                const SizedBox(width: Space.xs),
                Icon(CupertinoIcons.chevron_right, size: 16, color: p.textTertiary),
              ],
            ),
            const SizedBox(height: Space.md),
            TrendChart(
              points: _window(report.trend, days, now),
              colors: d.gradient,
              height: 150,
              band: (-1, 1),
              threshold: BaselineEngine.monitorZ,
              minY: -2,
              describe: (o) => describeDrift(o.value),
              emptyMessage: report.ready ? 'No recent data in this range.' : 'Building your ${d.label.toLowerCase()} baseline…',
            ),
          ],
        ),
      ),
    );
  }
}
