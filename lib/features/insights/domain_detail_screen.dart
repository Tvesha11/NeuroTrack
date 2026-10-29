import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/charts/trend_chart.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../common/copy.dart';
import '../games/game_intro_screen.dart';
import '../sleep/sleep_log_sheet.dart';

class DomainDetailScreen extends ConsumerWidget {
  const DomainDetailScreen({super.key, required this.domain});

  final Domain domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final d = report.domains[domain]!;
    final games = Games.all.where((g) => g.domain == domain).toList();

    return DetailScaffold(
      eyebrow: 'Domain',
      title: domain.label,
      subtitle: domain.blurb,
      scheme: switch (domain) {
        Domain.sleep => AuroraScheme.sleep,
        Domain.movement => AuroraScheme.play,
        Domain.cognition => AuroraScheme.home,
      },
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: GlassCard(
              radius: Radii.xl,
              tint: domain.gradient.first,
              padding: const EdgeInsets.all(Space.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GradientIcon(domain.icon, gradient: domain.gradient, size: 48),
                      const SizedBox(width: Space.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill(d.signal),
                            const SizedBox(height: Space.xs),
                            Text(
                              d.lastActivity == null ? 'No data yet' : 'Last measured ${Dates.relative(d.lastActivity!, report.now).toLowerCase()}',
                              style: NTType.footnote.copyWith(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      if (d.match != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${d.match!.round()}%', style: NTType.metricSmall.copyWith(color: p.textPrimary)),
                            Text('match', style: NTType.caption.copyWith(color: p.textSecondary)),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.xl),
                  TrendChart(
                    points: d.trend,
                    colors: domain.gradient,
                    band: (-1, 1),
                    bandLabel: 'Your normal range',
                    threshold: BaselineEngine.monitorZ,
                    thresholdLabel: 'Worth monitoring',
                    learningEnd: report.learningEnd,
                    minY: -2,
                    describe: (o) => describeDrift(o.value),
                    emptyMessage: 'Play a few sessions to see your ${domain.label.toLowerCase()} trend.',
                  ),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('Signals', subtitle: 'Each one compared with your own baseline')),
        for (final f in d.features)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, Space.md),
            sliver: SliverToBoxAdapter(child: _FeatureCard(report: f, colors: domain.gradient, now: report.now)),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, 0),
          sliver: SliverToBoxAdapter(
            child: domain == Domain.sleep
                ? NTButton(label: 'Log sleep', icon: CupertinoIcons.moon_zzz_fill, gradient: domain.gradient, onPressed: () => showSleepLogSheet(context))
                : Column(
                    children: [
                      for (final g in games)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.md),
                          child: NTButton.glass(
                            label: 'Play ${g.title}',
                            icon: g.icon,
                            onPressed: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => GameIntroScreen(game: g))),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.report, required this.colors, required this.now});

  final FeatureReport report;
  final List<Color> colors;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final f = report.def;
    final change = report.changePct;
    return GlassCard(
      radius: Radii.xl,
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
                    Text(f.label, style: NTType.headline.copyWith(color: p.textPrimary)),
                    const SizedBox(height: 2),
                    Text(f.description, style: NTType.footnote.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              StatusPill(report.signal, short: true),
            ],
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              _Figure(label: 'Your normal', value: report.median == null ? '—' : f.format(report.median!)),
              _Figure(label: 'This week', value: report.recentMedian == null ? '—' : f.format(report.recentMedian!)),
              _Figure(
                label: 'Change',
                value: change == null ? '—' : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%',
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          TrendChart(
            points: report.series,
            colors: colors,
            height: 160,
            band: report.median == null ? null : (report.median! - report.spread!, report.median! + report.spread!),
            bandLabel: report.median == null ? null : 'Your normal',
            centerLine: report.median,
            learningEnd: report.baselineEnd,
            describe: (o) => f.format(o.value),
            emptyMessage: report.series.isEmpty ? 'No measurements yet.' : 'One measurement so far — keep going.',
          ),
          if (!report.ready)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Text(
                'Learning: ${report.baseline.length} of ${BaselineEngine.minBaseline} baseline measurements.',
                style: NTType.footnote.copyWith(color: p.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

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
