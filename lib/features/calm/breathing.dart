import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

enum BreathKind {
  inhale,

  /// A second, shorter sip of air on top of a full inhale (physiological sigh).
  topUp,
  hold,
  exhale,

  /// Resting with empty lungs before the next inhale.
  rest;

  String get label => switch (this) {
        BreathKind.inhale => 'Breathe in',
        BreathKind.topUp => 'A little more',
        BreathKind.hold => 'Hold',
        BreathKind.exhale => 'Breathe out',
        BreathKind.rest => 'Rest',
      };

  String get hint => switch (this) {
        BreathKind.inhale => 'Slowly, through your nose',
        BreathKind.topUp => 'One more short sip of air',
        BreathKind.hold => 'Soft shoulders, easy jaw',
        BreathKind.exhale => 'Long and slow, through your mouth',
        BreathKind.rest => 'Let the breath be empty',
      };
}

class BreathPhase {
  const BreathPhase(this.kind, this.seconds);

  final BreathKind kind;
  final double seconds;
}

/// Where a session is at a moment in time.
class BreathMoment {
  const BreathMoment({required this.cycle, required this.phase, required this.phaseIndex, required this.phaseT, required this.fill, required this.remaining});

  /// 0-based cycle number.
  final int cycle;
  final BreathPhase phase;
  final int phaseIndex;

  /// Progress through the current phase, 0…1.
  final double phaseT;

  /// How full the lungs are, 0 (empty) … 1 (full) — drives the orb.
  final double fill;

  /// Whole seconds left in this phase (for the countdown).
  final int remaining;
}

/// A guided breathing pattern.
class BreathPattern {
  const BreathPattern({
    required this.id,
    required this.name,
    required this.rhythm,
    required this.purpose,
    required this.about,
    required this.phases,
    required this.icon,
  });

  final String id;
  final String name;

  /// The counts, e.g. "4 · 7 · 8".
  final String rhythm;
  final String purpose;

  /// What it is and why people use it. Modest, sourced claims only.
  final String about;
  final List<BreathPhase> phases;
  final IconData icon;

  double get cycleSeconds => phases.fold(0, (s, p) => s + p.seconds);

  /// Whole cycles that fit (roughly) in [session].
  int cyclesFor(Duration session) => math.max(1, (session.inMilliseconds / 1000 / cycleSeconds).round());

  Duration lengthFor(int cycles) => Duration(milliseconds: (cycleSeconds * cycles * 1000).round());

  /// The breath at [seconds] since the start (wraps by cycle).
  BreathMoment at(double seconds) {
    final cycle = (seconds / cycleSeconds).floor();
    var t = seconds - cycle * cycleSeconds;
    var fill = 0.0;
    for (var i = 0; i < phases.length; i++) {
      final p = phases[i];
      if (t < p.seconds || i == phases.length - 1) {
        final k = (t / p.seconds).clamp(0.0, 1.0);
        final eased = Curves.easeInOutSine.transform(k);
        final start = fill;
        final end = switch (p.kind) {
          BreathKind.inhale => phases.any((q) => q.kind == BreathKind.topUp) ? 0.8 : 1.0,
          BreathKind.topUp => 1.0,
          BreathKind.hold => start,
          BreathKind.exhale => 0.0,
          BreathKind.rest => start,
        };
        return BreathMoment(
          cycle: cycle,
          phase: p,
          phaseIndex: i,
          phaseT: k,
          fill: start + (end - start) * eased,
          remaining: math.max(1, (p.seconds - t).ceil()),
        );
      }
      t -= p.seconds;
      fill = switch (p.kind) {
        BreathKind.inhale => phases.any((q) => q.kind == BreathKind.topUp) ? 0.8 : 1.0,
        BreathKind.topUp => 1.0,
        BreathKind.exhale => 0.0,
        BreathKind.hold || BreathKind.rest => fill,
      };
    }
    throw StateError('unreachable');
  }

  static const box = BreathPattern(
    id: 'box',
    name: 'Box breathing',
    rhythm: '4 · 4 · 4 · 4',
    purpose: 'Steady and focused',
    about: 'Equal counts in, hold, out and hold, like tracing the sides of a square. Slow, even breathing like this '
        'is widely used to settle the body before something demanding.',
    icon: CupertinoIcons.square,
    phases: [
      BreathPhase(BreathKind.inhale, 4),
      BreathPhase(BreathKind.hold, 4),
      BreathPhase(BreathKind.exhale, 4),
      BreathPhase(BreathKind.rest, 4),
    ],
  );

  static const fourSevenEight = BreathPattern(
    id: '478',
    name: '4-7-8 breathing',
    rhythm: '4 · 7 · 8',
    purpose: 'Winding down for sleep',
    about: 'In for four, hold for seven, out for eight. The long, slow exhale is what makes it calming — many people '
        'use it in bed to wind down. If holding feels uncomfortable, shorten it.',
    icon: CupertinoIcons.moon_stars_fill,
    phases: [
      BreathPhase(BreathKind.inhale, 4),
      BreathPhase(BreathKind.hold, 7),
      BreathPhase(BreathKind.exhale, 8),
    ],
  );

  static const sigh = BreathPattern(
    id: 'sigh',
    name: 'Physiological sigh',
    rhythm: 'In · a little more · long out',
    purpose: 'A quick reset',
    about: 'Two inhales through the nose, then a long, slow exhale. In a 2023 Stanford study (Balban et al., Cell '
        'Reports Medicine), five minutes a day of this “cyclic sighing” lifted mood more than mindfulness meditation.',
    icon: CupertinoIcons.wind,
    phases: [
      BreathPhase(BreathKind.inhale, 2.5),
      BreathPhase(BreathKind.topUp, 1),
      BreathPhase(BreathKind.exhale, 6.5),
    ],
  );

  static const resonance = BreathPattern(
    id: 'resonance',
    name: 'Resonance breathing',
    rhythm: '5 · 5',
    purpose: 'Slow and even',
    about: 'Six breaths a minute — five seconds in, five out. For most adults this is close to the pace at which '
        'heart-rate variability peaks, which is why it is used in HRV biofeedback (Lehrer & Gevirtz, 2014).',
    icon: CupertinoIcons.waveform_path,
    phases: [
      BreathPhase(BreathKind.inhale, 5),
      BreathPhase(BreathKind.exhale, 5),
    ],
  );

  static const all = [box, fourSevenEight, sigh, resonance];

  static BreathPattern byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => box);
}
