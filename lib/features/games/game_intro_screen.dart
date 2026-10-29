import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/art/game_art.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/edge_blur.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/page.dart';
import '../../data/models/feature.dart';
import '../../data/models/game_info.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import 'color_clash_game.dart';
import 'game_kit.dart';
import 'key_rhythm_game.dart';
import 'path_tilt_game.dart';
import 'sequence_recall_game.dart';
import 'symbol_sprint_game.dart';
import 'tap_tempo_game.dart';

Widget gameScreenFor(GameId id) => switch (id) {
  GameId.tapTempo => const TapTempoGame(),
  GameId.pathTilt => const PathTiltGame(),
  GameId.keyRhythm => const KeyRhythmGame(),
  GameId.sequenceRecall => const SequenceRecallGame(),
  GameId.symbolSprint => const SymbolSprintGame(),
  GameId.colorClash => const ColorClashGame(),
};

class GameIntroScreen extends ConsumerWidget {
  const GameIntroScreen({super.key, required this.game});

  final GameInfo game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final keys = Features.forGame(game.id).map((f) => f.key).toSet();
    final features = report.domains[game.domain]!.features.where((f) => keys.contains(f.def.key)).toList();
    final plays = features.isEmpty ? 0 : features.first.series.length;
    final last = features.isEmpty ? null : features.first.latest?.time;
    final safe = MediaQuery.paddingOf(context);
    final wide = Layout.isWide(context);

    final chips = Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        _Chip(icon: game.domain.icon, text: game.domain.label, color: game.domain.gradient.first),
        _Chip(icon: CupertinoIcons.timer, text: game.duration, color: p.accent),
        _Chip(
          icon: CupertinoIcons.repeat,
          text: plays == 0 ? 'First time' : 'Played $plays× · ${Dates.relative(last!, report.now).toLowerCase()}',
          color: NTColors.emerald,
        ),
      ],
    );
    final start = NTButton(
      label: 'Start · ${game.duration}',
      icon: CupertinoIcons.play_fill,
      gradient: game.gradient,
      onPressed: () => Navigator.of(context).pushReplacement(gameRoute(gameScreenFor(game.id))),
    );
    final note = game.id == GameId.colorClash || game.id == GameId.pathTilt
        ? Text(
            game.id == GameId.colorClash
                ? 'If you have a colour-vision difference, this task may be less meaningful for you — your other signals still count.'
                : 'No motion sensor (for example on a computer)? You can steer with your finger instead; tremor is then not measured.',
            style: NTType.footnote.copyWith(color: p.textTertiary),
          )
        : null;
    final details = <Widget>[
      Text(game.summary, style: NTType.body.copyWith(color: p.textPrimary)),
      _heading(context, 'How to play'),
      GlassCard(
        child: Column(
          children: [
            for (var i = 0; i < game.steps.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == game.steps.length - 1 ? 0 : Space.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        shape: const CircleBorder(),
                        gradient: LinearGradient(colors: game.gradient),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: NTType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Text(game.steps[i], style: NTType.callout.copyWith(color: p.textPrimary)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      _heading(context, 'What it measures'),
      GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
        child: Column(
          children: [
            for (var i = 0; i < features.length; i++) ...[
              if (i > 0) Container(height: 0.6, color: p.hairline),
              _FeatureRow(report: features[i], gradient: game.gradient),
            ],
          ],
        ),
      ),
      _heading(context, 'The science'),
      GlassCard(
        tint: game.gradient.first,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(CupertinoIcons.lab_flask_solid, color: p.ink(game.gradient.first)),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(game.science, style: NTType.callout.copyWith(color: p.textPrimary)),
            ),
          ],
        ),
      ),
    ];

    if (wide) {
      final inset = Layout.sideInset(context);
      final topBar = WebChrome.maybeOf(context)?.topBar(context);
      return Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AuroraBackground(scheme: AuroraScheme.play)),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(inset, safe.top + Chrome.webBarHeight + Space.xxl, inset, Space.huge * 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BackPill(onTap: () => Navigator.of(context).maybePop()),
                    const SizedBox(height: Space.xxl),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Hero(game: game, card: true),
                              const SizedBox(height: Space.xl),
                              chips,
                              const SizedBox(height: Space.xl),
                              start,
                              if (note != null) ...[const SizedBox(height: Space.md), note],
                            ],
                          ),
                        ),
                        const SizedBox(width: Space.huge),
                        Expanded(
                          flex: 6,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: details),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (topBar != null) Positioned(top: 0, left: 0, right: 0, child: topBar),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(scheme: AuroraScheme.play)),
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Hero(game: game)),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(Space.gutter, Space.xl, Space.gutter, safe.bottom + 120),
                sliver: SliverList.list(
                  children: [
                    chips,
                    const SizedBox(height: Space.xl),
                    ...details,
                    if (note != null) ...[const SizedBox(height: Space.md), note],
                  ],
                ),
              ),
            ],
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: EdgeBlur.bottom(height: safe.bottom + 110, fade: 0.7)),
          Positioned(left: Space.gutter, right: Space.gutter, bottom: safe.bottom + Space.lg, child: start),
          Positioned(
            top: safe.top + Space.sm,
            left: Space.lg,
            child: GlassIconButton(icon: CupertinoIcons.chevron_back, semanticLabel: 'Back', onPressed: () => Navigator.of(context).maybePop()),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.xxl, 0, Space.md),
    child: Semantics(
      header: true,
      child: Text(text, style: NTType.title3.copyWith(color: context.nt.textPrimary)),
    ),
  );
}

/// The task's artwork. Full-bleed under the status bar on phones; a
/// rounded card on the website.
class _Hero extends StatelessWidget {
  const _Hero({required this.game, this.card = false});

  final GameInfo game;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final top = card ? 0.0 : MediaQuery.paddingOf(context).top;
    final br = card ? BorderRadius.circular(Radii.xl + 4) : const BorderRadius.vertical(bottom: Radius.circular(Radii.xl + 8));
    final hero = ClipRSuperellipse(
      borderRadius: br,
      child: SizedBox(
        height: top + (card ? 360 : 300),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: game.gradient),
              ),
            ),
            Transform.translate(
              offset: const Offset(-20, 10),
              child: Transform.scale(scale: 1.25, child: CustomPaint(painter: gameArt(game.id))),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent, Colors.black.withValues(alpha: 0.25)],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
            if (card)
              CustomPaint(
                painter: GlassRimPainter(borderRadius: br, color: Colors.white.withValues(alpha: 0.65), border: Colors.white.withValues(alpha: 0.14)),
              ),
            Positioned(
              left: Space.gutter,
              right: Space.gutter,
              bottom: Space.xl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassTag(game.tagline, icon: game.icon),
                  const SizedBox(height: Space.md),
                  Semantics(
                    header: true,
                    child: Text(
                      game.title,
                      style: NTType.largeTitle.copyWith(color: Colors.white, fontSize: card ? 42 : 38),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!card) return hero;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: br),
        shadows: [BoxShadow(color: game.gradient.last.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 20), spreadRadius: -16)],
      ),
      child: hero,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return GlassSurface(
      radius: Radii.pill,
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: p.ink(color)),
          const SizedBox(width: 6),
          Text(
            text,
            style: NTType.caption.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.report, required this.gradient});

  final FeatureReport report;
  final List<Color> gradient;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final f = report.def;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 8,
              height: 8,
              decoration: ShapeDecoration(
                shape: const CircleBorder(),
                gradient: LinearGradient(colors: gradient),
              ),
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.label, style: NTType.headline.copyWith(color: p.textPrimary, fontSize: 16)),
                const SizedBox(height: 2),
                Text(f.description, style: NTType.footnote.copyWith(color: p.textSecondary)),
                if (report.ready)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Your normal: ${f.format(report.median!)}',
                      style: NTType.footnote.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          report.ready
              ? StatusPill(report.signal, short: true)
              : Text(
                  '${report.baseline.length}/${BaselineEngine.minBaseline}',
                  style: NTType.caption.copyWith(color: p.textTertiary, fontFeatures: NTType.tabular),
                ),
        ],
      ),
    );
  }
}
