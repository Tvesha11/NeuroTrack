import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/charts/bars.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../data/models/domain.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';

/// The research question, answered with this person's own data:
/// is the combined signal steadier, and does real change stand out more
/// clearly in it, than in any single domain?
class ExperimentScreen extends ConsumerWidget {
  const ExperimentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final keys = [...Domain.values.map((d) => d.name), 'combined'];
    List<Color> colorsFor(String k) => k == 'combined' ? NTColors.aurora : Domain.values.byName(k).gradient;
    String labelFor(String k) => k == 'combined' ? 'Combined' : Domain.values.byName(k).label;

    final noise = report.noise;
    final noiseValues = [for (final k in keys) noise[k]].whereType<double>().toList();
    final steadiest = noiseValues.isEmpty ? null : keys.firstWhere((k) => noise[k] == noiseValues.reduce((a, b) => a < b ? a : b));

    final detect = {for (final k in keys) k: report.detectability[k]?.abs()};
    final detectValues = detect.values.whereType<double>().toList();
    final clearest = detectValues.isEmpty ? null : keys.firstWhere((k) => detect[k] == detectValues.reduce((a, b) => a > b ? a : b));

    return DetailScaffold(
      eyebrow: 'Research',
      title: 'The experiment',
      subtitle: 'One signal or three? Tested on your own data.',
      scheme: AuroraScheme.insights,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: NTBanner(
              gradient: NTColors.bannerExperiment,
              eyebrow: 'Hypothesis',
              title: 'Together, sleep, movement and cognition track change better than any one alone.',
              art: VennArt(anchor: const Alignment(0.7, 0.1), scale: 0.95),
              textWidth: 0.68,
              minHeight: 210,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('Day-to-day noise', subtitle: 'How much each signal wobbles during your learning period')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: GlassCard(
              radius: Radii.xl,
              child: noiseValues.isEmpty
                  ? _Pending(text: 'Appears after about a week of check-ins.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ComparisonBars(
                          items: [for (final k in keys) BarItem(labelFor(k), noise[k], colorsFor(k), best: k == steadiest)],
                          format: (v) => v.toStringAsFixed(2),
                          bestLabel: 'Steadiest',
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          steadiest == 'combined'
                              ? 'Your combined signal is the steadiest — consistent with the hypothesis.'
                              : 'Right now ${labelFor(steadiest!).toLowerCase()} is steadiest. Lower is better; this can change as data grows.',
                          style: NTType.footnote.copyWith(color: p.textSecondary),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('Change detectability', subtitle: 'Recent shift ÷ everyday noise — higher stands out more')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: GlassCard(
              radius: Radii.xl,
              child: detectValues.isEmpty
                  ? _Pending(text: 'Available after your 14-day learning period.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ComparisonBars(
                          items: [for (final k in keys) BarItem(labelFor(k), detect[k], colorsFor(k), best: k == clearest)],
                          format: (v) => '${v.toStringAsFixed(1)}×',
                          bestLabel: 'Clearest',
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          'A value near 0× means this week looks like your normal. Values above 2× mean the change '
                          'is large compared with your usual day-to-day variation.',
                          style: NTType.footnote.copyWith(color: p.textSecondary),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('How the baseline works')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: GlassCard(
              radius: Radii.xl,
              child: Column(
                children: [
                  for (final (i, title, body) in [
                    (1, 'Learn', 'For ${BaselineEngine.learningDays} days, each measure’s typical value (median) and spread (MAD) are learned. The very first play of each task is practice and is left out.'),
                    (2, 'Compare', 'Each week, the median of your last ${BaselineEngine.recentDays} days is compared with your normal and expressed in units of your own spread.'),
                    (3, 'Combine', 'Measures are oriented so “away from healthy” is always positive, averaged into Sleep, Movement and Cognition, then into one combined signal.'),
                    (4, 'Flag gently', 'Beyond ${BaselineEngine.shiftZ.toStringAsFixed(0)} spread is a slight shift; beyond ${BaselineEngine.monitorZ.toStringAsFixed(0)} is “worth monitoring”. Never a diagnosis.'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: const ShapeDecoration(shape: CircleBorder(), gradient: LinearGradient(colors: NTColors.aurora)),
                            child: Text('$i', style: NTType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: Space.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: NTType.headline.copyWith(color: p.textPrimary)),
                                Text(body, style: NTType.footnote.copyWith(color: p.textSecondary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('One signature, or many?')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: GlassCard(
              radius: Radii.xl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The study also asks whether one combined model works across Parkinson’s, Alzheimer’s and MS, '
                    'or whether each needs its own signature. NeuroTrack’s typing and movement results are '
                    'compared against published accuracy from labelled public data:',
                    style: NTType.callout.copyWith(color: p.textPrimary),
                  ),
                  const SizedBox(height: Space.md),
                  for (final (icon, text) in const [
                    (CupertinoIcons.keyboard, 'Parkinson’s typing — PhysioNet neuroQWERTY (key hold times)'),
                    (CupertinoIcons.hand_draw_fill, 'Alzheimer’s walking — published accelerometer gait studies'),
                    (CupertinoIcons.globe, 'Indian norms — mindLAMP pilots (Bangalore, Bhopal) and LASI'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 17, color: p.accent),
                          const SizedBox(width: Space.md),
                          Expanded(child: Text(text, style: NTType.subhead.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
            child: Text(
              'These numbers describe one person’s data and are for research. They are not a diagnosis and '
              'should not be used to make medical decisions.',
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pending extends StatelessWidget {
  const _Pending({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Row(
      children: [
        Icon(CupertinoIcons.hourglass, color: p.ink(NTColors.learning)),
        const SizedBox(width: Space.md),
        Expanded(child: Text(text, style: NTType.callout.copyWith(color: p.textSecondary))),
      ],
    );
  }
}
