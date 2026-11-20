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
import '../../state/providers.dart';
import 'game_kit.dart';

/// Colour words (red, blue, green, yellow) in the languages offered at setup.
/// Please have a native reader confirm any new language before a study.
const stroopWords = {
  'en': ['RED', 'BLUE', 'GREEN', 'YELLOW'],
  'hi': ['लाल', 'नीला', 'हरा', 'पीला'],
  'kn': ['ಕೆಂಪು', 'ನೀಲಿ', 'ಹಸಿರು', 'ಹಳದಿ'],
  'ta': ['சிவப்பு', 'நீலம்', 'பச்சை', 'மஞ்சள்'],
  'te': ['ఎరుపు', 'నీలం', 'ఆకుపచ్చ', 'పసుపు'],
  'bn': ['লাল', 'নীল', 'সবুজ', 'হলুদ'],
  'mr': ['लाल', 'निळा', 'हिरवा', 'पिवळा'],
};

const _inks = [NTColors.stroopRed, NTColors.stroopBlue, NTColors.stroopGreen, NTColors.stroopYellow];

/// Stroop task: tap the ink colour, ignoring the word.
class ColorClashGame extends ConsumerStatefulWidget {
  const ColorClashGame({super.key});

  @override
  ConsumerState<ColorClashGame> createState() => _ColorClashGameState();
}

enum _Phase { ready, countdown, running }

class _Trial {
  _Trial(this.word, this.ink);
  final int word;
  final int ink;
  int? answer;
  double? rt;
  bool get congruent => word == ink;
  bool get correct => answer == ink;
}

class _ColorClashGameState extends ConsumerState<ColorClashGame> {
  static const _timeoutMs = 3000;
  final _game = Games.colorClash;
  final _rnd = math.Random();
  final _sw = Stopwatch()..start();
  late final DateTime _startedAt = DateTime.now();
  late final List<String> _words;
  late final String _language;
  late final List<_Trial> _trials = _makeTrials();
  _Phase _phase = _Phase.ready;
  int _i = -1;
  bool _visible = false;
  int? _shownAt;
  Timer? _timer;
  int? _pressed;
  bool? _lastCorrect;

  @override
  void initState() {
    super.initState();
    _language = ref.read(profileProvider).value?.stroopLanguage ?? 'en';
    _words = stroopWords[_language] ?? stroopWords['en']!;
  }

  List<_Trial> _makeTrials() {
    final list = <_Trial>[
      for (var c = 0; c < 4; c++)
        for (var k = 0; k < 4; k++) _Trial(c, c),
      for (var c = 0; c < 4; c++)
        for (var k = 0; k < 4; k++) _Trial(c, (c + 1 + _rnd.nextInt(3)) % 4),
    ]..shuffle(_rnd);
    return list;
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
    _timer = Timer(const Duration(milliseconds: 420), _show);
  }

  void _show() {
    if (!mounted) return;
    setState(() => _visible = true);
    SchedulerBinding.instance.addPostFrameCallback((_) => _shownAt = _sw.elapsedMicroseconds);
    _timer = Timer(const Duration(milliseconds: _timeoutMs), () {
      if (!mounted) return;
      _shownAt = null;
      _next();
    });
  }

  void _answer(int color) {
    if (_phase != _Phase.running || !_visible || _shownAt == null) return;
    final t = _trials[_i];
    t.answer = color;
    t.rt = (_sw.elapsedMicroseconds - _shownAt!) / 1000;
    _timer?.cancel();
    _shownAt = null;
    t.correct ? Haptics.selection() : Haptics.heavy();
    setState(() {
      _pressed = color;
      _lastCorrect = t.correct;
    });
    Timer(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _pressed = null);
    });
    _next();
  }

  void _finish() {
    _timer?.cancel();
    final correct = _trials.where((t) => t.correct).toList();
    final cong = [for (final t in correct) if (t.congruent) t.rt!];
    final inc = [for (final t in correct) if (!t.congruent) t.rt!];
    if (cong.length < 4 || inc.length < 4) {
      setState(() {
        _phase = _Phase.ready;
        _i = -1;
        for (final t in _trials) {
          t.answer = null;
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
        'cc_interference_ms': Stats.mean(inc) - Stats.mean(cong),
        'cc_accuracy': correct.length / _trials.length * 100,
      },
      meta: {
        'rtCongruentMs': Stats.mean(cong),
        'rtIncongruentMs': Stats.mean(inc),
        'timeouts': _trials.where((t) => t.answer == null).length,
        'language': _language,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final total = _trials.length;
    return GameFrame(
      game: _game,
      instruction: 'Tap the colour of the ink',
      status: _phase == _Phase.running ? '${math.min(_i + 1, total)}/$total' : null,
      progress: _phase == _Phase.running ? (_i + 1) / total : 0,
      child: switch (_phase) {
        _Phase.ready => ReadyCard(
            game: _game,
            title: 'Ink, not word',
            body: 'A colour word appears in coloured ink. Tap the swatch matching the INK. '
                'If “${_words[1]}” is written in red, tap red.',
            onStart: () => setState(() => _phase = _Phase.countdown),
          ),
        _Phase.countdown => Countdown(onDone: _start),
        _Phase.running => Padding(
            padding: const EdgeInsets.all(Space.gutter),
            child: Column(
              children: [
                const Spacer(),
                SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: GlassSurface(
                    radius: Radii.xl,
                    child: Center(
                      child: _visible && _i < total
                          ? Text(
                              _words[_trials[_i].word],
                              style: TextStyle(
                                fontFamily: TaskType.displayFamily,
                                fontSize: 54,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: _inks[_trials[_i].ink],
                              ),
                            )
                          : Text('+', style: TaskType.display.copyWith(color: p.textTertiary)),
                    ),
                  ),
                ),
                const SizedBox(height: Space.md),
                SizedBox(
                  height: 22,
                  child: _lastCorrect == null
                      ? null
                      : Text(
                          _lastCorrect! ? 'Correct' : 'Look at the ink',
                          style: TaskType.subhead.copyWith(color: _lastCorrect! ? NTColors.emerald : NTColors.coral),
                        ),
                ),
                const Spacer(),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  mainAxisSpacing: Space.md,
                  crossAxisSpacing: Space.md,
                  childAspectRatio: 2.3,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var c = 0; c < 4; c++)
                      _Swatch(color: _inks[c], label: _words[c], pressed: _pressed == c, onDown: () => _answer(c)),
                  ],
                ),
                const SizedBox(height: Space.xl),
              ],
            ),
          ),
      },
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.label, required this.pressed, required this.onDown});

  final Color color;
  final String label;
  final bool pressed;
  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) {
    final dark = color.computeLuminance() > 0.5;
    return Semantics(
      button: true,
      label: label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onDown(),
        child: AnimatedScale(
          scale: pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(Radii.md)),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(color, Colors.white, 0.18)!, color]),
              shadows: [BoxShadow(color: color.withValues(alpha: pressed ? 0.7 : 0.35), blurRadius: pressed ? 26 : 16, spreadRadius: -4)],
            ),
            child: Text(
              label,
              style: TaskType.headline.copyWith(color: dark ? const Color(0xFF1F1F1F) : Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}
