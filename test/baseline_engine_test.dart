import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/utils/stats.dart';
import 'package:neurotrack/data/models/domain.dart';
import 'package:neurotrack/data/models/game_info.dart';
import 'package:neurotrack/data/models/game_session.dart';
import 'package:neurotrack/data/models/sleep_entry.dart';
import 'package:neurotrack/data/services/baseline_engine.dart';
import 'package:neurotrack/data/services/demo_seed.dart';

GameSession tap(DateTime t, double rate, {double cv = 12, double asym = 6}) => GameSession(
      id: '${t.millisecondsSinceEpoch}',
      game: GameId.tapTempo,
      startedAt: t,
      duration: const Duration(seconds: 40),
      features: {'tap_rate': rate, 'tap_rhythm_cv': cv, 'tap_asymmetry': asym},
    );

void main() {
  group('Stats', () {
    test('median and quantiles interpolate', () {
      expect(Stats.median([3, 1, 2]), 2);
      expect(Stats.median([1, 2, 3, 4]), 2.5);
      expect(Stats.quantile([0, 10], 0.25), 2.5);
    });

    test('robust spread ignores a single outlier', () {
      final values = [10.0, 10.2, 9.8, 10.1, 9.9, 50.0];
      expect(Stats.robustSpread(values), lessThan(1));
      expect(Stats.sd(values), greaterThan(10));
    });

    test('circular SD treats midnight as continuous', () {
      // 23:50 and 00:10 are 20 minutes apart (±10 min around midnight),
      // not 23 hours. Circular SD is population-scaled.
      expect(Stats.circularSdMinutes([1430, 10]), closeTo(10, 0.5));
    });

    test('coefficient of variation', () {
      expect(Stats.cv([10, 10, 10]), 0);
      expect(Stats.cv([9, 11]), closeTo(14.1, 0.1));
    });
  });

  group('BaselineEngine', () {
    final start = DateTime(2026, 9, 1, 19);

    test('empty history is learning with no drift', () {
      final r = BaselineEngine.compute(sessions: const [], sleep: const [], now: start);
      expect(r.isEmpty, isTrue);
      expect(r.signal, Signal.learning);
      expect(r.drift, isNull);
    });

    test('stays in learning during the first 14 days', () {
      final sessions = [for (var d = 0; d < 10; d++) tap(start.add(Duration(days: d)), 6 + (d.isEven ? 0.1 : -0.1))];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: start.add(const Duration(days: 9)));
      final f = r.domains[Domain.movement]!.features.firstWhere((f) => f.def.key == 'tap_rate');
      expect(f.ready, isTrue, reason: 'enough baseline plays');
      expect(f.signal, Signal.learning, reason: 'learning window not finished');
      expect(r.learningDay, 10);
    });

    test('first play is familiarisation and excluded from the baseline', () {
      final sessions = [
        tap(start, 2.0), // clumsy first attempt
        for (var d = 1; d < 8; d++) tap(start.add(Duration(days: d)), 6.0),
      ];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: start.add(const Duration(days: 8)));
      final f = r.domains[Domain.movement]!.features.firstWhere((f) => f.def.key == 'tap_rate');
      expect(f.median, 6.0);
      expect(f.baseline.length, 7);
    });

    test('stable performance after learning reads as steady', () {
      final sessions = [
        for (var d = 0; d < 24; d++) tap(start.add(Duration(days: d)), 6 + (d % 3 - 1) * 0.15),
      ];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: start.add(const Duration(days: 23)));
      expect(r.domains[Domain.movement]!.signal, Signal.steady);
    });

    test('a sustained slowdown is flagged worth monitoring, direction-aware', () {
      final sessions = [
        for (var d = 0; d < 16; d++) tap(start.add(Duration(days: d)), 6 + (d % 3 - 1) * 0.1),
        for (var d = 16; d < 24; d++) tap(start.add(Duration(days: d)), 4.8), // much slower
      ];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: start.add(const Duration(days: 23)));
      final f = r.domains[Domain.movement]!.features.firstWhere((f) => f.def.key == 'tap_rate');
      expect(f.z, lessThan(0), reason: 'rate went down');
      expect(f.adverse, greaterThan(BaselineEngine.monitorZ), reason: 'lower tapping speed is worse');
      expect(f.signal, Signal.monitor);
    });

    test('getting faster is improvement, not a warning', () {
      final sessions = [
        for (var d = 0; d < 16; d++) tap(start.add(Duration(days: d)), 6 + (d % 3 - 1) * 0.1),
        for (var d = 16; d < 24; d++) tap(start.add(Duration(days: d)), 7.2),
      ];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: start.add(const Duration(days: 23)));
      final f = r.domains[Domain.movement]!.features.firstWhere((f) => f.def.key == 'tap_rate');
      expect(f.signal, Signal.improved);
    });

    test('sleep duration is two-sided: oversleeping also counts as change', () {
      final nights = [
        for (var d = 1; d < 24; d++)
          SleepEntry(
            bedtime: DateTime(2026, 9, d, 23),
            wakeTime: DateTime(2026, 9, d + 1, d < 17 ? 6 : 10, d.isEven ? 0 : 15),
            awakenings: 1,
            restlessness: 2,
            quality: 3,
          ),
      ];
      final r = BaselineEngine.compute(sessions: const [], sleep: nights, now: DateTime(2026, 9, 24, 12));
      final f = r.domains[Domain.sleep]!.features.firstWhere((f) => f.def.key == 'sleep_duration');
      expect(f.z, greaterThan(0));
      expect(f.adverse, greaterThan(BaselineEngine.shiftZ));
    });

    test('daily plan rotates so every task is covered over two days', () {
      final a = BaselineEngine.planFor(DateTime(2026, 10, 10)).toSet();
      final b = BaselineEngine.planFor(DateTime(2026, 10, 11)).toSet();
      expect(a.union(b), containsAll(GameId.values));
    });

    test('streak counts consecutive active days', () {
      final now = DateTime(2026, 9, 20, 9);
      final sessions = [for (var d = 0; d < 4; d++) tap(DateTime(2026, 9, 17 + d, 8), 6)];
      final r = BaselineEngine.compute(sessions: sessions, sleep: const [], now: now);
      expect(r.streak, 4);
    });

    test('preview demo data exercises every state of the interface', () {
      final now = DateTime(2026, 10, 10, 12);
      final demo = DemoSeed.generate(now);
      final r = BaselineEngine.compute(sessions: demo.sessions, sleep: demo.sleep, now: now);
      expect(r.ready, isTrue);
      expect(r.domains[Domain.movement]!.signal.severity, greaterThanOrEqualTo(Signal.shift.severity));
      expect(r.domains[Domain.cognition]!.signal, anyOf(Signal.steady, Signal.improved));
      expect(r.noise['combined'], isNotNull);
      expect(r.detectability['movement'], isNotNull);
    });
  });
}
