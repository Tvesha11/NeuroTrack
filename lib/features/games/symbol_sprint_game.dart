import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/haptics.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/game_info.dart';
import 'game_kit.dart';

/// Go / no-go: respond to every shape except the red cross.
class SymbolSprintGame extends ConsumerStatefulWidget {
  const SymbolSprintGame({super.key});

  @override
  ConsumerState<SymbolSprintGame> createState() => _SymbolSprintGameState();
}

enum _Phase { ready, countdown, running }

enum _Shape { circle, square, triangle, diamond, cross }

class _Trial {
  _Trial(this.shape, this.color);
  final _Shape shape;
  final Color color;
  bool responded = false;
  double? rt;
  bool get go => shape != _Shape.cross;
}

class _SymbolSprintGameState extends ConsumerState<SymbolSprintGame> {
  static const _goCount = 30;
  static const _stopCount = 10;
  static const _stimulusMs = 900;
  static const _colors = [Color(0xFF22D3EE), Color(0xFFFBBF24), Color(0xFFF9A8C0), Color(0xFF34D399), Color(0xFF60A5FA)];

  final _game = Games.symbolSprint;
  final _rnd = math.Random();
  final _sw = Stopwatch()..start();
  late final DateTime _startedAt = DateTime.now();
  late final List<_Trial> _trials = _makeTrials();
  _Phase _phase = _Phase.ready;
  int _i = -1;
  bool _visible = false;
  int? _shownAt;
  Timer? _timer;
  Color? _flash;
  int _premature = 0;

  List<_Trial> _makeTrials() {
    const goShapes = [_Shape.circle, _Shape.square, _Shape.triangle, _Shape.diamond];
    for (var attempt = 0; attempt < 200; attempt++) {
      final list = [
        for (var i = 0; i < _goCount; i++) _Trial(goShapes[_rnd.nextInt(4)], _colors[_rnd.nextInt(_colors.length)]),
        for (var i = 0; i < _stopCount; i++) _Trial(_Shape.cross, NTColors.rose),
      ]..shuffle(_rnd);
      var ok = list.take(3).every((t) => t.go);
      for (var i = 2; ok && i < list.length; i++) {
        if (!list[i].go && !list[i - 1].go && !list[i - 2].go) ok = false;
      }
      if (ok) return list;
    }
    return [for (var i = 0; i < _goCount + _stopCount; i++) _Trial(i % 4 == 3 ? _Shape.cross : _Shape.circle, _colors.first)];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() => _phase = _Phase.running);
    _next();
  }

  void _next() {
    _i++;
    if (_i >= _trials.length) return _finish();
    setState(() => _visible = false);
    _timer = Timer(Duration(milliseconds: 450 + _rnd.nextInt(600)), _show);
  }

  void _show() {
    if (!mounted) return;
    setState(() => _visible = true);
    // Time from the frame the stimulus actually reaches the screen.
    SchedulerBinding.instance.addPostFrameCallback((_) => _shownAt = _sw.elapsedMicroseconds);
    _timer = Timer(const Duration(milliseconds: _stimulusMs), () {
      if (!mounted) return;
      _shownAt = null;
      _next();
    });
  }

  void _onTap() {
    if (_phase != _Phase.running) return;
    if (!_visible || _shownAt == null) {
      _premature++;
      return;
    }
    final t = _trials[_i];
    if (t.responded) return;
    t.responded = true;
    t.rt = (_sw.elapsedMicroseconds - _shownAt!) / 1000;
    if (t.go) {
      Haptics.selection();
    } else {
      Haptics.heavy();
    }
    _timer?.cancel();
    _shownAt = null;
    setState(() => _flash = t.go ? NTColors.emerald : NTColors.rose);
    Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _flash = null);
    });
    _next();
  }

  void _finish() {
    _timer?.cancel();
    final go = _trials.where((t) => t.go).toList();
    final stop = _trials.where((t) => !t.go).toList();
    final rts = [for (final t in go) if (t.responded && t.rt! >= 120) t.rt!];
    if (rts.length < 10) {
      setState(() {
        _phase = _Phase.ready;
        _i = -1;
        for (final t in _trials) {
          t.responded = false;
          t.rt = null;
        }
      });
      return;
    }
    finishGame(
      context,
      ref,
      game: _game,
      startedAt: _startedAt,
      features: {
        'ss_rt_ms': Stats.mean(rts),
        'ss_rt_cv': Stats.cv(rts),
        'ss_commission': stop.where((t) => t.responded).length / stop.length * 100,
      },
      meta: {
        'omissionPct': go.where((t) => !t.responded).length / go.length * 100,
        'premature': _premature,
        'trials': _trials.length,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final total = _trials.length;
    return GameFrame(
      game: _game,
      instruction: 'Tap every shape — except the red cross',
      status: _phase == _Phase.running ? '${math.min(_i + 1, total)}/$total' : null,
      progress: _phase == _Phase.running ? (_i + 1) / total : 0,
      child: switch (_phase) {
        _Phase.ready => ReadyCard(
            game: _game,
            title: 'Fast, but careful',
            body: 'Shapes flash one at a time. Tap anywhere as quickly as you can — but do nothing when you see '
                'the red cross. About a minute.',
            onStart: () => setState(() => _phase = _Phase.countdown),
          ),
        _Phase.countdown => Countdown(onDone: _start),
        _Phase.running => Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _onTap(),
            child: Column(
              children: [
                const Spacer(),
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    decoration: ShapeDecoration(
                      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(Radii.xl + 8)),
                      shadows: _flash == null ? const [] : [BoxShadow(color: _flash!.withValues(alpha: 0.6), blurRadius: 40)],
                    ),
                    child: SizedBox.square(
                      dimension: 236,
                      child: GlassSurface(
                        radius: Radii.xl + 8,
                        child: Center(
                          child: AnimatedScale(
                            scale: _visible ? 1 : 0.6,
                            duration: const Duration(milliseconds: 90),
                            child: AnimatedOpacity(
                              opacity: _visible ? 1 : 0,
                              duration: const Duration(milliseconds: 60),
                              child: _i >= 0 && _i < total
                                  ? CustomPaint(size: const Size.square(132), painter: _ShapePainter(_trials[_i]))
                                  : const SizedBox.square(dimension: 132),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text('Tap anywhere', style: TaskType.subhead.copyWith(color: p.textSecondary)),
                const SizedBox(height: Space.huge),
              ],
            ),
          ),
      },
    );
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.trial);

  final _Trial trial;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.82;
    final fill = Paint()
      ..shader = RadialGradient(center: const Alignment(-0.3, -0.4), colors: [Color.lerp(trial.color, Colors.white, 0.35)!, trial.color])
          .createShader(Rect.fromCircle(center: c, radius: r));
    switch (trial.shape) {
      case _Shape.circle:
        canvas.drawCircle(c, r, fill);
      case _Shape.square:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r * 0.86), Radius.circular(r * 0.22)), fill);
      case _Shape.triangle:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r * 0.95, c.dy + r * 0.72)
            ..lineTo(c.dx - r * 0.95, c.dy + r * 0.72)
            ..close(),
          fill,
        );
      case _Shape.diamond:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r * 0.8, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r * 0.8, c.dy)
            ..close(),
          fill,
        );
      case _Shape.cross:
        final paint = Paint()
          ..color = trial.color
          ..strokeWidth = r * 0.34
          ..strokeCap = StrokeCap.round;
        final a = r * 0.68;
        canvas.drawLine(c + Offset(-a, -a), c + Offset(a, a), paint);
        canvas.drawLine(c + Offset(a, -a), c + Offset(-a, a), paint);
    }
  }

  @override
  bool shouldRepaint(_ShapePainter old) => old.trial != trial;
}
