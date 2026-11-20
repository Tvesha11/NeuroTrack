import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/stats.dart';
import '../../data/models/game_info.dart';
import 'game_kit.dart';

/// Corsi-style spatial span: two attempts per length, length grows on success.
class SequenceRecallGame extends ConsumerStatefulWidget {
  const SequenceRecallGame({super.key});

  @override
  ConsumerState<SequenceRecallGame> createState() => _SequenceRecallGameState();
}

enum _Phase { ready, countdown, watch, recall, feedback }

class _SequenceRecallGameState extends ConsumerState<SequenceRecallGame> {
  static const _startSpan = 3;
  static const _maxSpanCap = 9;
  final _game = Games.sequenceRecall;
  final _rnd = math.Random();
  final _sw = Stopwatch();
  late final DateTime _startedAt = DateTime.now();

  _Phase _phase = _Phase.ready;
  int _span = _startSpan;
  int _attempt = 0;
  int _maxSpan = 0;
  List<int> _seq = const [];
  final _input = <int>[];
  int? _lit;
  int? _flash;
  bool _flashOk = true;
  bool? _trialOk;
  int _trials = 0;
  int _correctItems = 0;
  int _totalItems = 0;
  final _tapGaps = <double>[];

  List<int> _makeSequence(int n) {
    final out = <int>[];
    while (out.length < n) {
      final i = _rnd.nextInt(9);
      if (out.isEmpty || out.last != i) out.add(i);
    }
    return out;
  }

  Future<void> _runTrial() async {
    _seq = _makeSequence(_span);
    _input.clear();
    setState(() {
      _phase = _Phase.watch;
      _lit = null;
      _trialOk = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 650));
    for (final i in _seq) {
      if (!mounted) return;
      setState(() => _lit = i);
      await Future<void>.delayed(const Duration(milliseconds: 560));
      if (!mounted) return;
      setState(() => _lit = null);
      await Future<void>.delayed(const Duration(milliseconds: 260));
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.recall);
    _sw
      ..reset()
      ..start();
  }

  void _onTile(int i) {
    if (_phase != _Phase.recall) return;
    _tapGaps.add(_sw.elapsedMilliseconds.toDouble());
    _sw
      ..reset()
      ..start();
    final pos = _input.length;
    _input.add(i);
    final ok = _seq[pos] == i;
    setState(() {
      _flash = i;
      _flashOk = ok;
    });
    Timer(const Duration(milliseconds: 200), () {
      if (mounted && _flash == i) setState(() => _flash = null);
    });
    if (!ok) {
      _endTrial(false, pos);
    } else if (_input.length == _seq.length) {
      _endTrial(true, _seq.length);
    } else {
      Haptics.selection();
    }
  }

  void _endTrial(bool ok, int correctPrefix) {
    _trials++;
    _totalItems += _span;
    _correctItems += correctPrefix;
    ok ? Haptics.medium() : Haptics.heavy();
    setState(() {
      _phase = _Phase.feedback;
      _trialOk = ok;
    });
    Timer(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      if (ok) {
        _maxSpan = math.max(_maxSpan, _span);
        _attempt = 0;
        if (_span >= _maxSpanCap) return _finish();
        _span++;
      } else if (_attempt == 0) {
        _attempt = 1;
      } else {
        return _finish();
      }
      _runTrial();
    });
  }

  void _finish() {
    finishGame(
      context,
      ref,
      game: _game,
      startedAt: _startedAt,
      features: {
        'sr_span': (_maxSpan == 0 ? _startSpan - 1 : _maxSpan).toDouble(),
        'sr_accuracy': _totalItems == 0 ? 0 : _correctItems / _totalItems * 100,
      },
      meta: {'trials': _trials, 'medianTapGapMs': Stats.median(_tapGaps)},
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final String headline = switch (_phase) {
      _Phase.watch => 'Watch carefully',
      _Phase.recall => 'Your turn',
      _Phase.feedback => _trialOk == true ? 'Correct' : 'Not quite',
      _ => '',
    };
    return GameFrame(
      game: _game,
      instruction: 'Repeat the order the tiles light up',
      status: _phase.index >= _Phase.watch.index ? 'Len $_span' : null,
      child: switch (_phase) {
        _Phase.ready => ReadyCard(
            game: _game,
            title: 'Watch, then repeat',
            body: 'Tiles will light up one at a time. When they stop, tap them in the same order. '
                'Each success adds one more tile.',
            onStart: () => setState(() => _phase = _Phase.countdown),
          ),
        _Phase.countdown => Countdown(onDone: _runTrial),
        _ => Padding(
            padding: const EdgeInsets.all(Space.gutter),
            child: Column(
              children: [
                const Spacer(),
                AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Text(
                    headline,
                    key: ValueKey(headline),
                    style: TaskType.title1.copyWith(
                      color: _phase == _Phase.feedback
                          ? (_trialOk == true ? NTColors.emerald : NTColors.coral)
                          : p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: Space.sm),
                Text(
                  _phase == _Phase.recall ? '${_input.length} of $_span' : 'Sequence of $_span',
                  style: TaskType.subhead.copyWith(color: p.textSecondary, fontFeatures: TaskType.tabular),
                ),
                const SizedBox(height: Space.xxl),
                _Shake(
                  trigger: _trialOk == false ? _trials : -1,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: Space.md,
                      crossAxisSpacing: Space.md,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < 9; i++)
                          _Tile(
                            index: i,
                            lit: _lit == i,
                            flash: _flash == i ? _flashOk : null,
                            success: _phase == _Phase.feedback && _trialOk == true && _seq.contains(i),
                            gradient: _game.stage,
                            enabled: _phase == _Phase.recall,
                            onTap: () => _onTile(i),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.xxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var a = 0; a < 2; a++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 10,
                        height: 10,
                        decoration: ShapeDecoration(
                          shape: const CircleBorder(),
                          color: a < _attempt ? NTColors.coral : Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.index,
    required this.lit,
    required this.flash,
    required this.success,
    required this.gradient,
    required this.enabled,
    required this.onTap,
  });

  final int index;
  final bool lit;
  final bool? flash;
  final bool success;
  final List<Color> gradient;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.md);
    final Color? solid = flash == null ? (success ? NTColors.emerald : null) : (flash! ? Colors.white : NTColors.coral);
    final active = lit || solid != null;
    return Semantics(
      button: true,
      label: 'Tile ${index + 1}',
      enabled: enabled,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: enabled ? (_) => onTap() : null,
        child: AnimatedContainer(
          duration: Duration(milliseconds: active ? 90 : 260),
          curve: Curves.easeOut,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: br,
              side: BorderSide(color: Colors.white.withValues(alpha: active ? 0.7 : 0.14)),
            ),
            gradient: lit
                ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradient)
                : solidGradient(solid?.withValues(alpha: 0.85) ?? Colors.white.withValues(alpha: 0.07)),
            shadows: active
                ? [BoxShadow(color: (solid ?? gradient.last).withValues(alpha: 0.6), blurRadius: 26, spreadRadius: -2)]
                : const [],
          ),
        ),
      ),
    );
  }
}

/// Brief horizontal shake when [trigger] changes to a non-negative value.
class _Shake extends StatelessWidget {
  const _Shake({required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (trigger < 0) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(trigger),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(math.sin(t * math.pi * 6) * 10 * (1 - t), 0),
        child: child,
      ),
      child: child,
    );
  }
}
