import 'package:flutter/cupertino.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../data/models/domain.dart';
import '../../data/models/feature.dart';
import '../../data/models/game_info.dart';

/// Why NeuroTrack exists, how it works and where its evidence comes from.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    Widget pad(Widget child) => SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(child: child),
        );
    Widget para(String text) => Padding(
          padding: const EdgeInsets.only(bottom: Space.md),
          child: Text(text, style: NTType.callout.copyWith(color: p.textPrimary)),
        );

    return DetailScaffold(
      eyebrow: 'About',
      title: 'The science',
      subtitle: 'Why NeuroTrack exists and how it works.',
      scheme: AuroraScheme.brand,
      slivers: [
        pad(NTBanner(
          gradient: NTColors.bannerScience,
          eyebrow: 'The problem',
          title: 'Damage begins years before a diagnosis',
          body: 'By the time Parkinson’s, Alzheimer’s or MS is obvious, much of the change is permanent.',
          art: NeuralNetArt(seed: 11, density: 22),
          minHeight: 200,
        )),
        const SliverToBoxAdapter(child: SectionHeader('What’s missing')),
        pad(GlassCard(
          radius: Radii.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              para('Researchers have found early warning signs in sleep, movement, typing and memory — but almost '
                  'every study looks at one disease and one signal at a time, and very few include Indian populations.'),
              para('Disease-modifying drug trials also struggle to recruit people early enough. A reliable way to flag '
                  'who is showing early behavioural change, and when, is a necessary first step.'),
              Text('NeuroTrack builds and tests that underlying detection method. It does not make treatment decisions.',
                  style: NTType.callout.copyWith(color: p.textSecondary, fontStyle: FontStyle.italic)),
            ],
          ),
        )),
        const SliverToBoxAdapter(child: SectionHeader('Three domains, one person')),
        for (final d in Domain.values)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, Space.md),
            sliver: SliverToBoxAdapter(
              child: GlassCard(
                radius: Radii.xl,
                tint: d.gradient.first,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientIcon(d.icon, gradient: d.gradient, size: 44),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.label, style: NTType.headline.copyWith(color: p.textPrimary)),
                          const SizedBox(height: 2),
                          Text(d.blurb, style: NTType.footnote.copyWith(color: p.textSecondary)),
                          const SizedBox(height: Space.sm),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [for (final f in Features.forDomain(d)) _Pill(f.label)],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: GroupedSection(
            header: 'Tasks → signals',
            children: [
              for (final g in Games.all)
                GroupedTile(
                  icon: g.icon,
                  gradient: g.gradient,
                  title: g.title,
                  subtitle: '${g.domain.label} · ${Features.forGame(g.id).map((f) => f.label.toLowerCase()).join(', ')}',
                  chevron: false,
                ),
              const GroupedTile(
                icon: CupertinoIcons.moon_zzz_fill,
                gradient: NTColors.sleep,
                title: 'Sleep log & Bedside Mode',
                subtitle: 'Sleep · duration, schedule, night movement, awakenings',
                chevron: false,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('Grounded in real data')),
        for (final (icon, gradient, title, body) in const [
          (CupertinoIcons.keyboard, NTColors.tileSky, 'neuroQWERTY · PhysioNet',
              'Typing from people with early Parkinson’s and controls. Key hold times let us compare Key Rhythm with published accuracy.'),
          (CupertinoIcons.hand_draw_fill, NTColors.tileMint, 'Accelerometer gait studies',
              'Published walking data from people with Alzheimer’s disease, used to benchmark movement measures.'),
          (CupertinoIcons.device_phone_portrait, NTColors.tileWarm, 'mindLAMP · Bangalore & Bhopal',
              'Phone-based cognitive testing already piloted in India, informing task design and expectations.'),
          (CupertinoIcons.globe, NTColors.tileBlush, 'LASI · Longitudinal Ageing Study in India',
              'India’s national ageing and cognition study — a reference for education, language and age effects.'),
        ])
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, Space.md),
            sliver: SliverToBoxAdapter(
              child: GlassCard(
                radius: Radii.lg,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientIcon(icon, gradient: gradient, size: 38),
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
            ),
          ),
        const SliverToBoxAdapter(child: SectionHeader('External validation')),
        pad(GlassCard(
          radius: Radii.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              para('Typing and movement results are compared against published sensitivity and accuracy from the '
                  'Parkinson’s and Alzheimer’s studies above.'),
              para('A neurologist — ideally at NIMHANS, Bangalore — reviews whether the tasks and the '
                  '“worth monitoring” language make clinical sense.'),
              Text(
                'Feedback is sought from groups working on cross-disease digital biomarkers, including at Imperial '
                'College London, whose aim of earlier biomarkers for neuroprotective treatment matches ours.',
                style: NTType.callout.copyWith(color: p.textPrimary),
              ),
            ],
          ),
        )),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        pad(NTBanner(
          gradient: NTColors.bannerInsights,
          eyebrow: 'The goal',
          title: 'Earlier intervention, better trials',
          body: 'Identify change before irreversible damage — so therapies that alter disease progression can be '
              'tested and used while they can still help.',
          art: MeadowTrailArt(),
          minHeight: 200,
        )),
        const SliverToBoxAdapter(child: SizedBox(height: Space.lg)),
        pad(NTBanner(
          gradient: NTColors.bannerNight,
          eyebrow: 'Privacy',
          title: 'Your data stays yours',
          body: 'Stored in your own account, readable only by you. Only task timings — never what you type elsewhere.',
          art: ShieldArt(anchor: const Alignment(0.72, 0)),
          minHeight: 180,
        )),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
            child: Text(
              'NeuroTrack is a research screening tool. It never says “you have a disease”, and it is not a '
              'substitute for professional medical advice.',
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.textPrimary.withValues(alpha: 0.07)),
      child: Text(text, style: NTType.caption.copyWith(color: p.textSecondary)),
    );
  }
}
