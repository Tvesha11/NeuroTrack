import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../state/providers.dart';
import 'breathing.dart';

enum _Stage { ready, running, paused, done }

/// Guided breathing: a liquid-glass orb fills and empties with the breath,
/// Jugnu rests inside with eyes closed, and a ring traces each phase. A light
/// haptic marks every change of phase. Under reduced motion the orb stays
/// still and the ring, words and countdown carry the rhythm.
class BreatheScreen extends ConsumerStatefulWidget {
  const BreatheScreen({super.key, required this.pattern, this.minutes = 1});

  final BreathPattern pattern;
  final int minutes;

  @override
  ConsumerState<BreatheScreen> createState() => _BreatheScreenState();
}

class _BreatheScreenState extends ConsumerState<BreatheScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _elapsed = ValueNotifier<double>(0);
  double _banked = 0;
  double _lastTick = 0;
  late int _minutes = widget.minutes;
  _Stage _stage = _Stage.ready;
  int _phaseKey = -1;
  bool _showAbout = false;

  BreathPattern get _p => widget.pattern;
  int get _cycles => _p.cyclesFor(Duration(minutes: _minutes));
  double get _total => _p.cycleSeconds * _cycles;

  void _wake(bool on) {
    (on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((_) {});
  }

  void _start() {
    setState(() => _stage = _Stage.running);
    _banked = 0;
    _elapsed.value = 0;
    _phaseKey = -1;
    _wake(true);
    _ticker.start();
  }

  void _pause() {
    _banked += _lastTick;
    _lastTick = 0;
    _ticker.stop();
    _wake(false);
    setState(() => _stage = _Stage.paused);
  }

  void _resume() {
    _wake(true);
    _ticker.start();
    setState(() => _stage = _Stage.running);
  }

  void _onTick(Duration d) {
    _lastTick = d.inMicroseconds / 1e6;
    final secs = _banked + _lastTick;
    if (secs >= _total) {
      _finish(_total);
      return;
    }
    _elapsed.value = secs;
    final m = _p.at(secs);
    final key = m.cycle * 10 + m.phaseIndex;
    if (key != _phaseKey) {
      _phaseKey = key;
      switch (m.phase.kind) {
        case BreathKind.inhale || BreathKind.exhale:
          Haptics.light();
        case BreathKind.topUp || BreathKind.hold || BreathKind.rest:
          Haptics.selection();
      }
    }
  }

  void _finish(double seconds) {
    _ticker.stop();
    _wake(false);
    _log(seconds);
    Haptics.medium();
    _elapsed.value = _total;
    setState(() => _stage = _Stage.done);
  }

  void _log(double seconds) {
    if (seconds < 20) return;
    ref.read(calmLogProvider.notifier).add(CalmSession(at: DateTime.now(), exercise: _p.id, seconds: seconds.round()));
  }

  void _close() {
    if (_stage == _Stage.running || _stage == _Stage.paused) {
      _ticker.stop();
      _log(_banked + _lastTick);
    }
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsed.dispose();
    _wake(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final reduce = context.reduceMotion;
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(scheme: AuroraScheme.calm, animate: true)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  child: Column(
                    children: [
                      const SizedBox(height: Space.sm),
                      Row(
                        children: [
                          GlassIconButton(icon: CupertinoIcons.xmark, semanticLabel: 'Close', onPressed: _close),
                          Expanded(
                            child: Column(
                              children: [
                                Text(_p.name, style: NTType.headline.copyWith(color: p.textPrimary)),
                                Text(_p.rhythm, style: NTType.caption.copyWith(color: p.textSecondary)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final d = math.min(math.min(box.maxWidth * 0.78, box.maxHeight * 0.66), 340.0);
                            return Center(
                              child: ValueListenableBuilder<double>(
                                valueListenable: _elapsed,
                                builder: (context, secs, _) {
                                  final m = _stage == _Stage.ready || _stage == _Stage.done ? null : _p.at(secs);
                                  final fill = m?.fill ?? (_stage == _Stage.done ? 1.0 : 0.35);
                                  return _Orb(
                                    diameter: d,
                                    scale: reduce ? 0.85 : 0.52 + 0.48 * fill,
                                    ring: m?.phaseT ?? (_stage == _Stage.done ? 1 : 0),
                                    semantics: m == null ? null : '${m.phase.kind.label}, ${m.remaining}',
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      ValueListenableBuilder<double>(
                        valueListenable: _elapsed,
                        builder: (context, secs, _) => _Caption(stage: _stage, pattern: _p, seconds: secs, cycles: _cycles),
                      ),
                      const SizedBox(height: Space.xl),
                      _controls(p),
                      const SizedBox(height: Space.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls(NTPalette p) {
    switch (_stage) {
      case _Stage.ready:
        return Column(
          children: [
            NTSegmented<int>(
              segments: const {1: '1 min', 3: '3 min', 5: '5 min'},
              value: _minutes,
              onChanged: (v) => setState(() => _minutes = v),
            ),
            const SizedBox(height: Space.md),
            NTButton(label: 'Begin', icon: CupertinoIcons.play_fill, onPressed: _start),
            const SizedBox(height: Space.xs),
            NTButton.plain(
              label: _showAbout ? 'Hide' : 'Why it helps',
              onPressed: () => setState(() => _showAbout = !_showAbout),
            ),
            AnimatedSize(
              duration: Motion.normal,
              curve: Motion.emphasized,
              child: _showAbout
                  ? Padding(
                      padding: const EdgeInsets.only(top: Space.sm),
                      child: GlassCard(
                        child: Text(_p.about, style: NTType.footnote.copyWith(color: p.textSecondary)),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      case _Stage.running || _Stage.paused:
        final running = _stage == _Stage.running;
        return Row(
          children: [
            Expanded(
              child: NTButton.glass(
                label: running ? 'Pause' : 'Resume',
                icon: running ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                onPressed: running ? _pause : _resume,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(child: NTButton.glass(label: 'Finish', onPressed: () => _finish(_banked + _lastTick))),
          ],
        );
      case _Stage.done:
        return NTButton(label: 'Done', icon: CupertinoIcons.checkmark_alt, onPressed: () => Navigator.of(context).maybePop());
    }
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.stage, required this.pattern, required this.seconds, required this.cycles});

  final _Stage stage;
  final BreathPattern pattern;
  final double seconds;
  final int cycles;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final String title;
    final String body;
    String? count;
    switch (stage) {
      case _Stage.ready:
        title = pattern.purpose;
        body = 'Sit comfortably. Follow the orb — it fills as you breathe in and empties as you breathe out.';
      case _Stage.done:
        title = 'Nicely done';
        body = '${Dates.clock(Duration(seconds: seconds.round()))} of slow breathing. $companionName feels calmer too.';
      case _Stage.running || _Stage.paused:
        final m = pattern.at(seconds);
        title = stage == _Stage.paused ? 'Paused' : m.phase.kind.label;
        body = stage == _Stage.paused ? 'Take your time.' : m.phase.kind.hint;
        count = '${m.remaining}';
    }
    final cycle = stage == _Stage.running || stage == _Stage.paused ? math.min(pattern.at(seconds).cycle + 1, cycles) : null;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(child: Text(title, textAlign: TextAlign.center, style: NTType.title1.copyWith(color: p.textPrimary))),
              if (count != null) ...[
                const SizedBox(width: Space.md),
                Text(count, style: NTType.title1.copyWith(color: p.accent, fontFeatures: NTType.tabular)),
              ],
            ],
          ),
          const SizedBox(height: Space.xs),
          Text(body, textAlign: TextAlign.center, style: NTType.callout.copyWith(color: p.textSecondary)),
          if (cycle != null) ...[
            const SizedBox(height: Space.sm),
            Text('Breath $cycle of $cycles', style: NTType.caption.copyWith(color: p.textTertiary)),
          ],
        ],
      ),
    );
  }
}

/// The breathing orb: a glossy sky-to-meadow sphere with Jugnu resting inside
/// and a ring that traces the current phase.
class _Orb extends StatelessWidget {
  const _Orb({required this.diameter, required this.scale, required this.ring, this.semantics});

  final double diameter;
  final double scale;
  final double ring;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Semantics(
      label: semantics ?? 'Breathing guide',
      child: SizedBox.square(
        dimension: diameter + 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(diameter + 40),
              painter: _OrbPainter(scale: scale, ring: ring, dark: p.isDark, track: p.textPrimary.withValues(alpha: 0.12), progress: p.accent),
            ),
            Companion(size: diameter * 0.34, mood: CompanionMood.calm, growth: 1, lit: true, animate: false),
          ],
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.scale, required this.ring, required this.dark, required this.track, required this.progress});

  final double scale;
  final double ring;
  final bool dark;
  final Color track;
  final Color progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final full = size.width / 2 - 20;
    final r = full * scale;

    // Glow.
    canvas.drawCircle(
      c,
      r * 1.45,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xFF7FD8C0).withValues(alpha: dark ? 0.35 : 0.45), const Color(0x007FD8C0)])
            .createShader(Rect.fromCircle(center: c, radius: r * 1.45)),
    );
    // Sphere.
    final sphere = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [Color(0xFFEFFAFF), Color(0xFFA6DCF7), Color(0xFF63C3A8), Color(0xFF2E8F7A)],
          stops: [0, 0.38, 0.78, 1],
        ).createShader(sphere),
    );
    // Specular highlight and rim — liquid glass.
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-r * 0.32, -r * 0.46), width: r * 0.7, height: r * 0.34),
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: 0.75), Colors.white.withValues(alpha: 0)])
            .createShader(Rect.fromCenter(center: c + Offset(-r * 0.32, -r * 0.46), width: r * 0.7, height: r * 0.34)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.6),
    );

    // Phase ring.
    final ringR = full + 12;
    canvas.drawCircle(c, ringR, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = track);
    if (ring > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: ringR),
        -math.pi / 2,
        2 * math.pi * ring,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..color = progress,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.scale != scale || old.ring != ring || old.dark != dark || old.track != track || old.progress != progress;
}
