import 'dart:math' as math;

import '../../core/utils/dates.dart';
import '../models/game_info.dart';
import '../models/game_session.dart';
import '../models/mood_entry.dart';
import '../models/sleep_entry.dart';
import 'baseline_engine.dart';

/// Synthetic history for Preview mode: 24 days of check-ins following the
/// daily plan. Movement drifts in the final ten days so every state of the
/// interface (learning, steady, shift, monitor) can be seen. Inner-weather
/// check-ins follow most days (none yet today, so the prompt shows), from a
/// separate random stream so task and sleep data stay unchanged. Never
/// written to Firestore.
abstract final class DemoSeed {
  static const days = 24;

  static const _goodThings = [
    'Chai with Amma on the balcony',
    'A long walk after dinner',
    'Finished a chapter of my book',
    'Called an old friend',
    'The smell of rain',
    'Cooked something new',
    'A quiet morning',
    'Laughed at a silly video',
    'Mangoes!',
    'Fixed the leaky tap',
  ];

  static ({List<GameSession> sessions, List<SleepEntry> sleep, List<MoodEntry> moods}) generate(DateTime now) {
    final rnd = math.Random(42);
    double noise(double sd) {
      // Box–Muller for roughly normal noise.
      final u = 1 - rnd.nextDouble();
      final v = rnd.nextDouble();
      return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v) * sd;
    }

    final sessions = <GameSession>[];
    final sleep = <SleepEntry>[];
    final start = Dates.day(now).subtract(const Duration(days: days - 1));
    final counts = <GameId, int>{};

    for (var d = 0; d < days; d++) {
      final day = DateTime(start.year, start.month, start.day + d);
      final isToday = d == days - 1;
      // 0 → 1 over the last ten days: a gradual movement change.
      final drift = ((d - (days - 10)) / 9).clamp(0.0, 1.0);

      // Sleep for the night ending this morning.
      if (d > 0) {
        final bed = DateTime(day.year, day.month, day.day - 1, 23, 10).add(Duration(minutes: noise(22).round()));
        final hours = 7.2 - drift * 0.4 + noise(0.45);
        sleep.add(SleepEntry(
          bedtime: bed,
          wakeTime: bed.add(Duration(minutes: (hours * 60).round())),
          awakenings: (1 + drift + noise(0.8)).round().clamp(0, 6),
          restlessness: (2 + drift * 0.6 + noise(0.7)).round().clamp(1, 5),
          quality: (4 - drift * 0.5 + noise(0.7)).round().clamp(1, 5),
        ));
      }

      final plan = BaselineEngine.planFor(day);
      final played = isToday ? plan.take(2) : plan;
      var minute = 0;
      for (final game in played) {
        final n = counts[game] = (counts[game] ?? 0) + 1;
        final practice = n <= 2 ? 1.0 : 0.0;
        final t = DateTime(day.year, day.month, day.day, isToday ? 8 : 19, 5 + minute + rnd.nextInt(4));
        minute += 3;
        final f = switch (game) {
          GameId.tapTempo => {
              'tap_rate': 6.1 - drift * 1.1 - practice * 0.3 + noise(0.2),
              'tap_rhythm_cv': 11.5 + drift * 4.5 + noise(1.8),
              'tap_asymmetry': (6 + drift * 6 + noise(2.5)).abs(),
            },
          GameId.pathTilt => {
              'tilt_accuracy': (87 - drift * 8 - practice * 6 + noise(3.5)).clamp(0, 100).toDouble(),
              'tilt_tremor': 8.8 + drift * 3.6 + noise(1.2),
              'tilt_symmetry': (14 + drift * 7 + noise(5)).abs(),
            },
          GameId.keyRhythm => {
              'key_hold_ms': 97 + drift * 13 + noise(5),
              'key_hold_iqr_ms': 27 + drift * 6 + noise(3.5),
              'key_flight_ms': 212 + drift * 22 - practice * 15 + noise(22),
            },
          GameId.sequenceRecall => {
              'sr_span': (6 + noise(0.8) - practice).roundToDouble().clamp(3, 9).toDouble(),
              'sr_accuracy': (83 + noise(5) - practice * 6).clamp(0, 100).toDouble(),
            },
          GameId.symbolSprint => {
              'ss_rt_ms': 384 + practice * 28 + noise(17),
              'ss_rt_cv': 17 + noise(2.2),
              'ss_commission': ((8 + noise(5)).clamp(0, 40) / 9).round() * 9.0,
            },
          GameId.colorClash => {
              'cc_interference_ms': 112 + practice * 25 + noise(22),
              'cc_accuracy': (95 + noise(2.5)).clamp(0, 100).toDouble(),
            },
        };
        sessions.add(GameSession(
          id: 'demo-${game.name}-$d',
          game: game,
          startedAt: t,
          duration: const Duration(seconds: 50),
          features: f,
          meta: const {'demo': true},
        ));
      }
    }
    return (sessions: sessions, sleep: sleep, moods: _moods(start));
  }

  static List<MoodEntry> _moods(DateTime start) {
    final rnd = math.Random(7);
    double noise(double sd) {
      final u = 1 - rnd.nextDouble();
      final v = rnd.nextDouble();
      return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v) * sd;
    }

    final moods = <MoodEntry>[];
    for (var d = 0; d < days - 1; d++) {
      // Some days are skipped — that's fine, nothing breaks.
      if (rnd.nextDouble() < 0.14) continue;
      final day = DateTime(start.year, start.month, start.day + d);
      final drift = ((d - (days - 10)) / 9).clamp(0.0, 1.0);
      final tags = [
        if (rnd.nextDouble() < 0.4) DayTag.caffeine.key,
        if (rnd.nextDouble() < 0.3) DayTag.exercise.key,
        if (rnd.nextDouble() < 0.22) DayTag.busy.key,
        if (rnd.nextDouble() < 0.12 + drift * 0.3) DayTag.tired.key,
      ];
      moods.add(MoodEntry(
        at: DateTime(day.year, day.month, day.day, 8, 40 + rnd.nextInt(15)),
        weather: Weather.fromScore((4.1 - drift * 0.9 + noise(0.8)).clamp(1.0, 5.0)),
        energy: (3.6 - drift * 0.6 + noise(0.7)).round().clamp(1, 5),
        stress: (2.2 + drift * 0.5 + noise(0.8)).round().clamp(1, 5),
        tags: tags,
        goodThing: rnd.nextDouble() < 0.55 ? _goodThings[rnd.nextInt(_goodThings.length)] : null,
      ));
    }
    return moods;
  }
}
