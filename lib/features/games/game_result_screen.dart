import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/feature.dart';
import '../../data/models/game_info.dart';
import '../../data/models/game_session.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../common/launch.dart';
import 'game_intro_screen.dart';
import 'game_kit.dart';

class GameResultScreen extends ConsumerStatefulWidget {
  const GameResultScreen({super.key, required this.session});

  final GameSession session;

  @override
  ConsumerState<GameResultScreen> createState() => _GameResultScreenState();
}

enum _Save { saving, saved, failed }

class _GameResultScreenState extends ConsumerState<GameResultScreen> {
  _Save _state = _Save.saving;

  @override
  void initState() {
    super.initState();
    _save();
  }

  Future<void> _save() async {
    setState(() => _state = _Save.saving);
    try {
      await ref.read(actionsProvider).saveSession(widget.session);
      if (mounted) setState(() => _state = _Save.saved);
    } catch (_) {
      if (mounted) setState(() => _state = _Save.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final game = Games.of(widget.session.game);
    final report = ref.watch(reportProvider);
    final byKey = {for (final f in report.domains[game.domain]!.features) f.def.key: f};
    final defs = Features.forGame(game.id).where((f) => widget.session.features.containsKey(f.key)).toList();
    final inPlan = BaselineEngine.planFor(report.now).contains(game.id);
    final next = inPlan ? nextCheckInGame(report) : null;
    final learning = defs.isNotEmpty && !(byKey[defs.first.key]?.ready ?? false);
    final safe = MediaQuery.paddingOf(context);
    // A focused, phone-width column on tablets and desktops.
    final side = math.max(Space.gutter, (MediaQuery.sizeOf(context).width - 560) / 2);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: AuroraBackground.custom(colors: [game.gradient.first, game.gradient.last, NTColors.violet])),
          ListView(
            padding: EdgeInsets.fromLTRB(side, safe.top + Space.xxxl, side, safe.bottom + 170),
            children: [
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Motion.spring,
                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: ShapeDecoration(
                      shape: const CircleBorder(),
                      gradient: LinearGradient(colors: game.gradient),
                      shadows: [BoxShadow(color: game.gradient.first.withValues(alpha: 0.5), blurRadius: 30, spreadRadius: -4)],
                    ),
                    child: const Icon(CupertinoIcons.checkmark_alt, color: Colors.white, size: 44),
                  ),
                ),
              ),
              const SizedBox(height: Space.xl),
              Text('Nice work', textAlign: TextAlign.center, style: NTType.largeTitle.copyWith(color: p.textPrimary)),
              const SizedBox(height: Space.xs),
              Text(
                '${game.title} · ${widget.session.duration.inSeconds} s',
                textAlign: TextAlign.center,
                style: NTType.callout.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: Space.md),
              Center(child: _SaveState(state: _state, onRetry: _save)),
              const SizedBox(height: Space.xxl),
              if (defs.isNotEmpty) _PrimaryMetric(def: defs.first, value: widget.session.features[defs.first.key]!, report: byKey[defs.first.key], gradient: game.gradient),
              const SizedBox(height: Space.md),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
                child: Column(
                  children: [
                    for (var i = 1; i < defs.length; i++) ...[
                      if (i > 1) Container(height: 0.6, color: p.hairline),
                      _MetricRow(def: defs[i], value: widget.session.features[defs[i].key]!, report: byKey[defs[i].key]),
                    ],
                  ],
                ),
              ),
              if (learning) ...[
                const SizedBox(height: Space.md),
                GlassCard(
                  tint: NTColors.learning,
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.hourglass, color: p.ink(NTColors.learning)),
                      const SizedBox(width: Space.md),
                      Expanded(
                        child: Text(
                          'Still learning your normal for ${game.title}. Comparisons appear once your baseline is set — usually after 5 plays across a week or two.',
                          style: NTType.footnote.copyWith(color: p.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          Positioned(
            left: side,
            right: side,
            bottom: safe.bottom + Space.lg,
            child: Column(
              children: [
                if (next != null) ...[
                  NTButton(
                    label: 'Next · ${Games.of(next).title}',
                    icon: CupertinoIcons.arrow_right,
                    gradient: Games.of(next).gradient,
                    onPressed: () => Navigator.of(context).pushReplacement(
                      CupertinoPageRoute(builder: (_) => GameIntroScreen(game: Games.of(next))),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  NTButton.glass(label: 'Done for now', onPressed: () => Navigator.of(context).pop()),
                ] else ...[
                  NTButton(label: 'Done', gradient: game.gradient, onPressed: () => Navigator.of(context).pop()),
                  const SizedBox(height: Space.md),
                  NTButton.glass(
                    label: 'Play again',
                    icon: CupertinoIcons.arrow_counterclockwise,
                    onPressed: () => Navigator.of(context).pushReplacement(gameRoute(gameScreenFor(game.id))),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveState extends StatelessWidget {
  const _SaveState({required this.state, required this.onRetry});

  final _Save state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final (IconData icon, String text, Color color) = switch (state) {
      _Save.saving => (CupertinoIcons.cloud_upload, 'Saving…', p.textSecondary),
      _Save.saved => (CupertinoIcons.checkmark_seal_fill, 'Saved to your record', p.ink(NTColors.emerald)),
      _Save.failed => (CupertinoIcons.exclamationmark_triangle_fill, 'Couldn’t save — tap to retry', p.ink(NTColors.rose)),
    };
    return GestureDetector(
      onTap: state == _Save.failed ? onRetry : null,
      child: GlassSurface(
        radius: Radii.pill,
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state == _Save.saving)
              const CupertinoActivityIndicator(radius: 7)
            else
              Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(text, style: NTType.caption.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

/// Compares one value with the personal baseline, in words.
(String, Color, IconData)? _comparison(BuildContext context, FeatureDef def, double value, FeatureReport? r) {
  if (r == null || !r.ready) return null;
  final p = context.nt;
  final a = r.adverseOf(value);
  if (a >= BaselineEngine.shiftZ) {
    return ('Outside your usual range', p.ink(NTColors.shift), CupertinoIcons.exclamationmark_circle_fill);
  }
  if (a <= -BaselineEngine.shiftZ && def.direction != Direction.twoSided) {
    return ('Better than usual', p.ink(NTColors.improved), CupertinoIcons.arrow_up_right_circle_fill);
  }
  return ('Typical for you', p.ink(NTColors.stable), CupertinoIcons.checkmark_seal_fill);
}

class _PrimaryMetric extends StatelessWidget {
  const _PrimaryMetric({required this.def, required this.value, required this.report, required this.gradient});

  final FeatureDef def;
  final double value;
  final FeatureReport? report;
  final List<Color> gradient;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final cmp = _comparison(context, def, value, report);
    final parts = def.format(value).split(' ');
    return GlassCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(def.label.toUpperCase(), style: NTType.overline.copyWith(color: p.ink(gradient.first))),
          const SizedBox(height: Space.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => LinearGradient(colors: [for (final c in gradient) p.isDark ? Color.lerp(c, Colors.white, 0.2)! : p.ink(c)]).createShader(r),
                child: Text(parts.first, style: NTType.metric.copyWith(fontSize: 52)),
              ),
              if (parts.length > 1) ...[
                const SizedBox(width: Space.sm),
                Text(parts.sublist(1).join(' '), style: NTType.title3.copyWith(color: p.textSecondary)),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          if (cmp != null)
            Row(
              children: [
                Icon(cmp.$3, size: 16, color: cmp.$2),
                const SizedBox(width: 6),
                Text(cmp.$1, style: NTType.subhead.copyWith(color: cmp.$2, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('Usual ${def.format(report!.median!)}', style: NTType.footnote.copyWith(color: p.textSecondary)),
              ],
            )
          else
            Text(def.description, style: NTType.footnote.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.def, required this.value, required this.report});

  final FeatureDef def;
  final double value;
  final FeatureReport? report;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final cmp = _comparison(context, def, value, report);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(def.label, style: NTType.callout.copyWith(color: p.textPrimary, fontWeight: FontWeight.w500)),
                if (cmp != null)
                  Text(cmp.$1, style: NTType.caption.copyWith(color: cmp.$2))
                else
                  Text('Learning', style: NTType.caption.copyWith(color: p.textTertiary)),
              ],
            ),
          ),
          Text(def.format(value), style: NTType.headline.copyWith(color: p.textPrimary, fontFeatures: NTType.tabular)),
        ],
      ),
    );
  }
}
