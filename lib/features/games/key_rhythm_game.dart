import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/game_info.dart';
import 'game_kit.dart';

const _phrases = [
  'the river flows past the old stone bridge',
  'a gentle breeze moves the tall green grass',
  'bright stars shine over the quiet village',
  'she walks to the market every morning',
  'warm tea and fresh bread make a good start',
  'the little boat sails across the calm lake',
  'birds sing softly in the mango tree',
  'we planted new seeds in the garden today',
];

const _backspace = '⌫';

/// Typing-timing task on NeuroTrack's own keyboard. Raw pointer down/up
/// events give true key hold times (the neuroQWERTY signal), which the
/// system keyboard never exposes to apps. Only timings are stored — the
/// phrases are fixed, so nothing personal is ever typed or saved.
class KeyRhythmGame extends ConsumerStatefulWidget {
  const KeyRhythmGame({super.key});

  @override
  ConsumerState<KeyRhythmGame> createState() => _KeyRhythmGameState();
}

enum _Phase { ready, typing }

class _KeyRhythmGameState extends ConsumerState<KeyRhythmGame> {
  static const _limitSeconds = 90;
  final _game = Games.keyRhythm;
  final _sw = Stopwatch();
  late final DateTime _startedAt = DateTime.now();
  late final List<String> _picked = ([..._phrases]..shuffle(math.Random())).take(2).toList();

  _Phase _phase = _Phase.ready;
  int _p = 0;
  String _typed = '';
  final _down = <int, (String, int)>{}; // pointer → (key, down micros)
  final _holds = <double>[];
  final _flights = <double>[];
  int _lastUp = -1;
  int _keystrokes = 0;
  int _backspaces = 0;
  int _errors = 0;
  Timer? _limit;
  Timer? _finishTimer;
  bool _advancing = false;

  @override
  void dispose() {
    _limit?.cancel();
    _finishTimer?.cancel();
    super.dispose();
  }

  void _start() {
    _sw.start();
    _limit = Timer(const Duration(seconds: _limitSeconds), _finish);
    setState(() => _phase = _Phase.typing);
  }

  String get _phrase => _picked[_p];

  void _keyDown(int pointer, String key) {
    if (_phase != _Phase.typing || _finishTimer != null || _advancing) return;
    final t = _sw.elapsedMicroseconds;
    _down[pointer] = (key, t);
    if (_lastUp >= 0) _flights.add((t - _lastUp) / 1000);
    _keystrokes++;
    setState(() {
      if (key == _backspace) {
        _backspaces++;
        if (_typed.isNotEmpty) _typed = _typed.substring(0, _typed.length - 1);
      } else {
        final ch = key == 'space' ? ' ' : key;
        if (_typed.length < _phrase.length && _phrase[_typed.length] != ch) _errors++;
        _typed += ch;
      }
    });
    if (_typed.length >= _phrase.length) {
      if (_p == _picked.length - 1) {
        // Let the final key-up arrive before scoring.
        _finishTimer = Timer(const Duration(milliseconds: 300), _finish);
      } else {
        // Ignore keys until the next phrase is on screen, so it advances once.
        _advancing = true;
        Timer(const Duration(milliseconds: 250), () {
          if (mounted) {
            setState(() {
              _p++;
              _typed = '';
              _advancing = false;
            });
          }
        });
      }
    }
  }

  void _keyUp(int pointer) {
    final d = _down.remove(pointer);
    if (d == null) return;
    final t = _sw.elapsedMicroseconds;
    _lastUp = t;
    final hold = (t - d.$2) / 1000;
    if (d.$1 != _backspace && hold >= 15 && hold <= 1000) _holds.add(hold);
    setState(() {});
  }

  void _finish() {
    _limit?.cancel();
    if (!mounted) return;
    if (_holds.length < 20) {
      setState(() {
        _phase = _Phase.ready;
        _p = 0;
        _typed = '';
        _holds.clear();
        _flights.clear();
        _lastUp = -1;
        _finishTimer = null;
        _sw
          ..stop()
          ..reset();
      });
      return;
    }
    final flights = _flights.where((f) => f > -300 && f < 2000).toList();
    final minutes = _sw.elapsedMilliseconds / 60000;
    final chars = _picked.take(_p + 1).fold<int>(0, (n, s) => n + s.length);
    finishGame(
      context,
      ref,
      game: _game,
      startedAt: _startedAt,
      features: {
        'key_hold_ms': Stats.median(_holds),
        'key_hold_iqr_ms': Stats.iqr(_holds),
        'key_flight_ms': Stats.median(flights),
      },
      meta: {
        'keystrokes': _keystrokes,
        'backspaces': _backspaces,
        'errors': _errors,
        'wpm': minutes == 0 ? 0 : chars / 5 / minutes,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      game: _game,
      instruction: 'Type the phrase at your natural pace',
      status: _phase == _Phase.typing ? '${_p + 1}/${_picked.length}' : null,
      progress: _phase == _Phase.typing ? (_p + _typed.length / _phrase.length) / _picked.length : 0,
      child: switch (_phase) {
        _Phase.ready => ReadyCard(
            game: _game,
            title: 'Type two short phrases',
            body: 'Use NeuroTrack’s keyboard below. Type at your normal pace — speed isn’t the goal, '
                'your natural rhythm is. Only key timings are recorded.',
            buttonLabel: 'Start typing',
            onStart: _start,
          ),
        _Phase.typing => Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(Space.gutter),
                  child: Center(
                    child: GlassSurface(
                      radius: Radii.xl,
                      padding: const EdgeInsets.all(Space.xl),
                      child: _PhraseView(phrase: _phrase, typed: _typed),
                    ),
                  ),
                ),
              ),
              _Keyboard(
                pressed: {for (final d in _down.values) d.$1},
                onDown: _keyDown,
                onUp: _keyUp,
                accent: _game.stage,
              ),
            ],
          ),
      },
    );
  }
}

class _PhraseView extends StatelessWidget {
  const _PhraseView({required this.phrase, required this.typed});

  final String phrase;
  final String typed;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final base = TaskType.title3.copyWith(fontSize: 23, height: 1.55, letterSpacing: 0.2, fontWeight: FontWeight.w500);
    final spans = <TextSpan>[];
    for (var i = 0; i < phrase.length; i++) {
      final ch = phrase[i];
      if (i < typed.length) {
        final ok = typed[i] == ch;
        spans.add(TextSpan(
          text: ok ? ch : (typed[i] == ' ' ? '·' : typed[i]),
          style: base.copyWith(
            color: ok ? p.textPrimary : NTColors.coral,
            decoration: ok ? null : TextDecoration.underline,
            decorationColor: NTColors.coral,
          ),
        ));
      } else if (i == typed.length) {
        spans.add(TextSpan(text: ch, style: base.copyWith(color: p.textPrimary, backgroundColor: p.accent.withValues(alpha: 0.35))));
      } else {
        spans.add(TextSpan(text: ch, style: base.copyWith(color: p.textTertiary)));
      }
    }
    return Semantics(
      label: 'Type: $phrase',
      child: Text.rich(TextSpan(children: spans), textAlign: TextAlign.center),
    );
  }
}

class _Keyboard extends StatelessWidget {
  const _Keyboard({required this.pressed, required this.onDown, required this.onUp, required this.accent});

  final Set<String> pressed;
  final void Function(int pointer, String key) onDown;
  final void Function(int pointer) onUp;
  final List<Color> accent;

  static const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return GlassSurface(
      radius: Radii.xl,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      blur: 20,
      strong: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(4, Space.md, 4, math.max(safe, Space.md)),
        child: LayoutBuilder(
          builder: (context, c) {
            final keyW = (c.maxWidth - 10 * 6) / 10;
            Widget key(String k, {double? width, IconData? icon, String? label}) => _Key(
                  value: k,
                  label: label ?? k,
                  icon: icon,
                  width: width ?? keyW,
                  pressed: pressed.contains(k),
                  accent: accent,
                  onDown: onDown,
                  onUp: onUp,
                );
            return Column(
              children: [
                for (var r = 0; r < _rows.length; r++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final ch in _rows[r].split('')) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: key(ch)),
                        if (r == 2)
                          Padding(
                            padding: const EdgeInsets.only(left: 9),
                            child: key(_backspace, width: keyW * 1.5, icon: CupertinoIcons.delete_left, label: 'Delete'),
                          ),
                      ],
                    ),
                  ),
                key('space', width: keyW * 6.2, label: 'space'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.value,
    required this.label,
    required this.width,
    required this.pressed,
    required this.accent,
    required this.onDown,
    required this.onUp,
    this.icon,
  });

  final String value;
  final String label;
  final double width;
  final bool pressed;
  final List<Color> accent;
  final IconData? icon;
  final void Function(int pointer, String key) onDown;
  final void Function(int pointer) onUp;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Semantics(
      button: true,
      label: label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => onDown(e.pointer, value),
        onPointerUp: (e) => onUp(e.pointer),
        onPointerCancel: (e) => onUp(e.pointer),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          width: width,
          height: 46,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(9)),
            gradient: pressed ? LinearGradient(colors: accent) : solidGradient(Colors.white.withValues(alpha: 0.14)),
            shadows: pressed ? [BoxShadow(color: accent.last.withValues(alpha: 0.5), blurRadius: 12)] : const [],
          ),
          child: icon != null
              ? Icon(icon, size: 20, color: p.textPrimary)
              : Text(
                  value == 'space' ? 'space' : value,
                  style: (value == 'space' ? TaskType.subhead : TaskType.title3).copyWith(color: p.textPrimary, fontWeight: FontWeight.w500),
                ),
        ),
      ),
    );
  }
}
