import 'domain.dart';
import 'game_info.dart';

/// Which direction of change counts as moving away from healthy performance.
enum Direction { higherBetter, lowerBetter, twoSided }

/// One measurable signal. Every game and the sleep log emit features keyed
/// by [key]; the baseline engine tracks each one against the person's normal.
class FeatureDef {
  const FeatureDef({
    required this.key,
    required this.label,
    required this.unit,
    required this.domain,
    required this.direction,
    required this.minSpread,
    required this.description,
    this.game,
    this.decimals = 0,
  });

  final String key;
  final String label;
  final String unit;
  final Domain domain;
  final GameId? game;
  final Direction direction;
  final int decimals;

  /// Floor for the personal spread, so a very consistent baseline does not
  /// turn trivial wobbles into large z-scores.
  final double minSpread;
  final String description;

  String format(double v) {
    final n = v.toStringAsFixed(decimals);
    if (unit.isEmpty) return n;
    if (unit == '%' || unit.startsWith('/')) return '$n$unit';
    return '$n $unit';
  }
}

abstract final class Features {
  // Movement — Tap Tempo
  static const tapRate = FeatureDef(
    key: 'tap_rate', label: 'Tapping speed', unit: 'taps/s', domain: Domain.movement, game: GameId.tapTempo,
    direction: Direction.higherBetter, decimals: 1, minSpread: 0.25,
    description: 'Average alternating taps per second across both hands.',
  );
  static const tapRhythm = FeatureDef(
    key: 'tap_rhythm_cv', label: 'Rhythm variability', unit: '%', domain: Domain.movement, game: GameId.tapTempo,
    direction: Direction.lowerBetter, decimals: 1, minSpread: 2,
    description: 'How uneven the gaps between taps are. Smoother movement gives a lower number.',
  );
  static const tapAsymmetry = FeatureDef(
    key: 'tap_asymmetry', label: 'Left–right difference', unit: '%', domain: Domain.movement, game: GameId.tapTempo,
    direction: Direction.lowerBetter, decimals: 1, minSpread: 3,
    description: 'Difference in tapping speed between your left and right hands.',
  );

  // Movement — Path Tilt
  static const tiltAccuracy = FeatureDef(
    key: 'tilt_accuracy', label: 'Path accuracy', unit: '%', domain: Domain.movement, game: GameId.pathTilt,
    direction: Direction.higherBetter, minSpread: 3,
    description: 'Share of time the ball stayed inside the path.',
  );
  static const tiltTremor = FeatureDef(
    key: 'tilt_tremor', label: 'Hand tremor', unit: 'mg', domain: Domain.movement, game: GameId.pathTilt,
    direction: Direction.lowerBetter, decimals: 1, minSpread: 1.5,
    description: 'Fine, fast shaking picked up by the motion sensor while you steer. Lower is steadier.',
  );
  static const tiltSymmetry = FeatureDef(
    key: 'tilt_symmetry', label: 'Left–right balance', unit: '%', domain: Domain.movement, game: GameId.pathTilt,
    direction: Direction.lowerBetter, minSpread: 5,
    description: 'Difference in steering error on left-hand versus right-hand bends.',
  );

  // Movement — Key Rhythm
  static const keyHold = FeatureDef(
    key: 'key_hold_ms', label: 'Key hold time', unit: 'ms', domain: Domain.movement, game: GameId.keyRhythm,
    direction: Direction.lowerBetter, minSpread: 6,
    description: 'Median time each key is held down — the core signal in the neuroQWERTY typing studies.',
  );
  static const keyHoldSpread = FeatureDef(
    key: 'key_hold_iqr_ms', label: 'Hold-time spread', unit: 'ms', domain: Domain.movement, game: GameId.keyRhythm,
    direction: Direction.lowerBetter, minSpread: 5,
    description: 'How much hold times vary from key to key.',
  );
  static const keyFlight = FeatureDef(
    key: 'key_flight_ms', label: 'Key-to-key time', unit: 'ms', domain: Domain.movement, game: GameId.keyRhythm,
    direction: Direction.lowerBetter, minSpread: 15,
    description: 'Median gap between releasing one key and pressing the next.',
  );

  // Cognition — Sequence Recall
  static const srSpan = FeatureDef(
    key: 'sr_span', label: 'Memory span', unit: 'tiles', domain: Domain.cognition, game: GameId.sequenceRecall,
    direction: Direction.higherBetter, minSpread: 0.5,
    description: 'Longest sequence you recalled correctly.',
  );
  static const srAccuracy = FeatureDef(
    key: 'sr_accuracy', label: 'Recall accuracy', unit: '%', domain: Domain.cognition, game: GameId.sequenceRecall,
    direction: Direction.higherBetter, minSpread: 4,
    description: 'Share of taps placed in the right order.',
  );

  // Cognition — Symbol Sprint
  static const ssRt = FeatureDef(
    key: 'ss_rt_ms', label: 'Reaction time', unit: 'ms', domain: Domain.cognition, game: GameId.symbolSprint,
    direction: Direction.lowerBetter, minSpread: 15,
    description: 'Average time to respond to a go shape.',
  );
  static const ssRtVar = FeatureDef(
    key: 'ss_rt_cv', label: 'Reaction variability', unit: '%', domain: Domain.cognition, game: GameId.symbolSprint,
    direction: Direction.lowerBetter, decimals: 1, minSpread: 2,
    description: 'How much your reaction times vary — a sensitive marker of attention.',
  );
  static const ssCommission = FeatureDef(
    key: 'ss_commission', label: 'Impulsive taps', unit: '%', domain: Domain.cognition, game: GameId.symbolSprint,
    direction: Direction.lowerBetter, minSpread: 4,
    description: 'Taps on the red cross — a measure of response control.',
  );

  // Cognition — Colour Clash
  static const ccInterference = FeatureDef(
    key: 'cc_interference_ms', label: 'Interference cost', unit: 'ms', domain: Domain.cognition, game: GameId.colorClash,
    direction: Direction.lowerBetter, minSpread: 20,
    description: 'Extra time needed when the word and the ink disagree (the Stroop effect).',
  );
  static const ccAccuracy = FeatureDef(
    key: 'cc_accuracy', label: 'Colour accuracy', unit: '%', domain: Domain.cognition, game: GameId.colorClash,
    direction: Direction.higherBetter, minSpread: 3,
    description: 'Share of correct colour choices.',
  );

  // Sleep — from the sleep log (optionally assisted by Bedside Mode)
  static const sleepDuration = FeatureDef(
    key: 'sleep_duration', label: 'Sleep duration', unit: 'h', domain: Domain.sleep,
    direction: Direction.twoSided, decimals: 1, minSpread: 0.35,
    description: 'Time from bedtime to wake time. Both much shorter and much longer than usual count as change.',
  );
  static const sleepRegularity = FeatureDef(
    key: 'sleep_regularity', label: 'Schedule variability', unit: 'min', domain: Domain.sleep,
    direction: Direction.lowerBetter, minSpread: 10,
    description: 'How much your bedtime and wake time shifted over the past week.',
  );
  static const sleepRestlessness = FeatureDef(
    key: 'sleep_restlessness', label: 'Night movement', unit: '/5', domain: Domain.sleep,
    direction: Direction.lowerBetter, decimals: 1, minSpread: 0.5,
    description: 'How restless the night was, from your rating or Bedside Mode’s motion sensor.',
  );
  static const sleepAwakenings = FeatureDef(
    key: 'sleep_fragmentation', label: 'Awakenings', unit: '', domain: Domain.sleep,
    direction: Direction.lowerBetter, minSpread: 0.7,
    description: 'Times you woke up during the night.',
  );

  static const all = [
    sleepDuration, sleepRegularity, sleepRestlessness, sleepAwakenings,
    tapRate, tapRhythm, tapAsymmetry, tiltAccuracy, tiltTremor, tiltSymmetry, keyHold, keyHoldSpread, keyFlight,
    srSpan, srAccuracy, ssRt, ssRtVar, ssCommission, ccInterference, ccAccuracy,
  ];

  static FeatureDef? byKey(String key) {
    for (final f in all) {
      if (f.key == key) return f;
    }
    return null;
  }

  static List<FeatureDef> forDomain(Domain d) => all.where((f) => f.domain == d).toList();
  static List<FeatureDef> forGame(GameId g) => all.where((f) => f.game == g).toList();
}
