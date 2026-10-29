import 'dart:math' as math;

import '../../data/services/baseline_engine.dart';

/// Plain-language headline and explanation for the overall signal.
/// Wording is deliberately non-diagnostic and suggests ordinary causes first.
(String, String) heroCopy(BaselineReport r) {
  if (r.isEmpty) {
    return (
      'Let’s begin',
      'Your first check-in takes about four minutes. Play daily for two weeks and NeuroTrack will learn your normal.',
    );
  }
  final changed = r.mostChanged?.domain.label.toLowerCase() ?? 'results';
  return switch (r.signal) {
    Signal.learning => (
        'Learning your normal',
        'Day ${math.min(r.learningDay, BaselineEngine.learningDays)} of ${BaselineEngine.learningDays}. '
            'Each task needs a handful of plays before NeuroTrack knows what’s typical for you.',
      ),
    Signal.needsData => (
        'Time for a check-in',
        'Your baseline is ready. Play today’s tasks to compare this week with your normal.',
      ),
    Signal.steady => (
        'Within your normal',
        'Recent results sit close to your personal baseline across your signals.',
      ),
    Signal.improved => (
        'Above your normal',
        'Recent results are better than your baseline — often practice, rest or a good week.',
      ),
    Signal.shift => (
        'A slight shift',
        'Your $changed moved a little from your usual range this week. Sleep, stress and illness often explain this.',
      ),
    Signal.monitor => (
        'Worth monitoring',
        'Your $changed has been consistently different from your normal. This is not a diagnosis — if it '
            'continues for a few weeks, consider talking to a doctor.',
      ),
  };
}

/// Describes an adverse z-score in words (for chart tooltips).
String describeDrift(double adverse) {
  if (adverse >= BaselineEngine.monitorZ) return 'Well outside your usual range';
  if (adverse >= BaselineEngine.shiftZ) return 'A little outside your usual range';
  if (adverse <= -BaselineEngine.shiftZ) return 'Better than your usual range';
  return 'Within your normal range';
}
