import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/charts/rings.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/game_info.dart';
import 'game_kit.dart';

/// Alternating two-finger tapping, ten seconds per hand.
class TapTempoGame extends ConsumerStatefulWidget {
  const TapTempoGame({super.key});

  @override
  ConsumerState<TapTempoGame> createState() => _TapTempoGameState();
}

enum _Phase { ready, countdown, playing }

class _TapTempoGameState extends ConsumerState<TapTempoGame> {
  static const _seconds = 10;
  final _game = Games.tapTempo;
  final _sw = Stopwatch();
  final _taps = [<(int, int)>[], <(int, int)>[]]; // (micros, pad) per hand
  final _sameSide = [0, 0];
  final _pulses = [0, 0];
  late final DateTime _startedAt = DateTime.now();
  _Phase _phase = _Phase.ready;
  int _hand = 0;
  double _remaining = _seconds.toDouble();
  Timer? _ticker;
  String? _retry;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _countdown() => setState(() {
        _phase = _Phase.countdown;
        _retry = null;
      });

  void _begin() {
    _taps[_hand].clear();
    _sameSide[_hand] = 0;
    _sw
      ..reset()
      ..start();
    setState(() {
      _phase = _Phase.playing;
      _remaining = _seconds.toDouble();
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final left = _seconds - _sw.elapsedMilliseconds / 1000;
      if (left <= 0) {
        _endRound();
      } else {
        setState(() => _remaining = left);
      }
    });
  }

  void _endRound() {
    _ticker?.cancel();
    _sw.stop();
    final n = _taps[_hand].length;
    if (n < 8) {
      setState(() {
        _phase = _Phase.ready;
        _retry = 'We only caught $n taps. Tap the two circles alternately, as fast as you can, for the full ten seconds.';
      });
      return;
    }
    if (_hand == 0) {
      setState(() {
        _hand = 1;
        _phase = _Phase.ready;
      });
    } else {
      _finish();
    }
  }

  void _onPad(int pad) {
    if (_phase != _Phase.playing) return;
    final list = _taps[_hand];
    if (list.isNotEmpty && list.last.$2 == pad) _sameSide[_hand]++;
    list.add((_sw.elapsedMicroseconds, pad));
    setState(() => _pulses[pad]++);
  }

  (double rate, double cv) _stats(List<(int, int)> taps) {
    final intervals = [
      for (var i = 1; i < taps.length; i++) (taps[i].$1 - taps[i - 1].$1) / 1000.0,
    ].where((ms) => ms > 0 && ms < 1500).toList();
    return (taps.length / _seconds, Stats.cv(intervals));
  }

  void _finish() {
    final (rateL, cvL) = _stats(_taps[0]);
    final (rateR, cvR) = _stats(_taps[1]);
    final mean = (rateL + rateR) / 2;
    finishGame(
      context,
      ref,
      game: _game,
      startedAt: _startedAt,
      features: {
        'tap_rate': mean,
        'tap_rhythm_cv': (cvL + cvR) / 2,
        'tap_asymmetry': mean == 0 ? 0 : (rateL - rateR).abs() / mean * 100,
      },
      meta: {
        'tapsLeft': _taps[0].length,
        'tapsRight': _taps[1].length,
        'rateLeft': rateL,
        'rateRight': rateR,
        'sameSideLeft': _sameSide[0],
        'sameSideRight': _sameSide[1],
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hand = _hand == 0 ? 'Left hand' : 'Right hand';
    final roundProgress = _phase == _Phase.playing ? 1 - _remaining / _seconds : 0.0;
    return GameFrame(
      game: _game,
      instruction: hand,
      status: _phase == _Phase.playing ? '${_remaining.ceil()}s' : '${_hand + 1}/2',
      progress: (_hand + roundProgress) / 2,
      child: switch (_phase) {
        _Phase.ready => _retry != null
            ? RetryCard(game: _game, message: _retry!, onRetry: _countdown)
            : ReadyCard(
                game: _game,
                icon: CupertinoIcons.hand_raised_fill,
                title: _hand == 0 ? 'Left hand first' : 'Now your right hand',
                body: 'Rest the phone on a table. Using your index and middle finger, tap the two circles '
                    'alternately — as fast and as evenly as you can — for 10 seconds.',
                onStart: _countdown,
              ),
        _Phase.countdown => Countdown(label: hand, onDone: _begin),
        _Phase.playing => _playArea(context),
      },
    );
  }

  Widget _playArea(BuildContext context) {
    final p = context.nt;
    return Column(
      children: [
        const Spacer(),
        ProgressRing(
          value: _remaining / _seconds,
          gradient: _game.gradient,
          size: 150,
          stroke: 11,
          animate: false,
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${_taps[_hand].length}', style: NTType.metric.copyWith(color: p.textPrimary, fontFeatures: NTType.tabular)),
              Text('taps', style: NTType.caption.copyWith(color: p.textSecondary)),
            ],
          ),
        ),
        const Spacer(),
        Text('Alternate between the two circles', style: NTType.subhead.copyWith(color: p.textSecondary)),
        const SizedBox(height: Space.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Pad(label: 'Left target', pulses: _pulses[0], gradient: _game.gradient, onDown: () => _onPad(0)),
            const SizedBox(width: Space.xxl + 4),
            _Pad(label: 'Right target', pulses: _pulses[1], gradient: _game.gradient, onDown: () => _onPad(1)),
          ],
        ),
        const SizedBox(height: Space.huge + 12),
      ],
    );
  }
}

/// Tap target: responds on pointer-down (lowest latency, multi-touch safe)
/// and emits a ripple per tap.
class _Pad extends StatefulWidget {
  const _Pad({required this.label, required this.pulses, required this.gradient, required this.onDown});

  final String label;
  final int pulses;
  final List<Color> gradient;
  final VoidCallback onDown;

  @override
  State<_Pad> createState() => _PadState();
}

class _PadState extends State<_Pad> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..value = 1;

  @override
  void didUpdateWidget(_Pad old) {
    super.didUpdateWidget(old);
    if (old.pulses != widget.pulses) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 126.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => widget.onDown(),
        child: SizedBox.square(
          dimension: size + 30,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = Curves.easeOut.transform(_c.value);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: size + 28 * t,
                    height: size + 28 * t,
                    decoration: ShapeDecoration(
                      shape: CircleBorder(side: BorderSide(color: widget.gradient.last.withValues(alpha: 0.6 * (1 - t)), width: 2)),
                    ),
                  ),
                  Transform.scale(
                    scale: 0.94 + 0.06 * t,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: ShapeDecoration(
                        shape: const CircleBorder(),
                        gradient: RadialGradient(
                          center: const Alignment(-0.3, -0.4),
                          colors: [Color.lerp(widget.gradient.last, Colors.white, 0.35)!, widget.gradient.first],
                        ),
                        shadows: [BoxShadow(color: widget.gradient.first.withValues(alpha: 0.5 * (1.2 - t)), blurRadius: 30, spreadRadius: -2)],
                      ),
                      child: CustomPaint(
                        painter: GlassRimPainter(
                          borderRadius: BorderRadius.circular(size / 2),
                          color: Colors.white.withValues(alpha: 0.8),
                          border: Colors.white.withValues(alpha: 0.2),
                          strokeWidth: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
