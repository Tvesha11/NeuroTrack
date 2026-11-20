// Inner weather, Today's three, Your week and the breathing patterns.
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/utils/dates.dart';
import 'package:neurotrack/data/models/domain.dart';
import 'package:neurotrack/data/models/game_info.dart';
import 'package:neurotrack/data/models/game_session.dart';
import 'package:neurotrack/data/models/mood_entry.dart';
import 'package:neurotrack/data/models/sleep_entry.dart';
import 'package:neurotrack/data/services/baseline_engine.dart';
import 'package:neurotrack/data/services/demo_seed.dart';
import 'package:neurotrack/data/services/rituals.dart';
import 'package:neurotrack/features/calm/breathing.dart';

GameSession _session(DateTime t, GameId game) => GameSession(
      id: '${game.name}-${t.millisecondsSinceEpoch}',
      game: game,
      startedAt: t,
      duration: const Duration(seconds: 40),
      features: const {},
    );

SleepEntry _night(DateTime wake) => SleepEntry(
      bedtime: wake.subtract(const Duration(hours: 7)),
      wakeTime: wake,
      awakenings: 1,
      restlessness: 2,
      quality: 4,
    );

void main() {
  final now = DateTime(2026, 11, 20, 19, 30);

  group('MoodEntry', () {
    test('round-trips through a map and keeps one entry per day', () {
      final m = MoodEntry(
        at: DateTime(2026, 11, 20, 8, 45),
        weather: Weather.rainy,
        energy: 2,
        stress: 4,
        tags: [DayTag.tired.key, DayTag.caffeine.key],
        goodThing: '  Chai with Amma  ',
      );
      final back = MoodEntry.fromMap(m.toMap())!;
      expect(back.id, '2026-11-20');
      expect(back.weather, Weather.rainy);
      expect((back.energy, back.stress), (2, 4));
      expect(back.dayTags, [DayTag.tired, DayTag.caffeine]);
      expect(back.goodThing, 'Chai with Amma', reason: 'notes are trimmed');
    });

    test('rejects unknown skies and clamps out-of-range scales', () {
      expect(MoodEntry.fromMap({'at': now, 'weather': 'hail'}), isNull);
      final m = MoodEntry.fromMap({'at': now, 'weather': 'sunny', 'energy': 9, 'stress': -1, 'tags': ['tired', 3], 'goodThing': '   '})!;
      expect((m.energy, m.stress), (5, 1));
      expect(m.tags, ['tired']);
      expect(m.goodThing, isNull, reason: 'a blank note is no note');
    });

    test('weather scores map back to skies', () {
      for (final w in Weather.values) {
        expect(Weather.fromScore(w.score.toDouble()), w);
      }
      expect(Weather.fromScore(4.4), Weather.partly);
      expect(Weather.rainy.heavy && Weather.stormy.heavy, isTrue);
      expect(Weather.cloudy.heavy, isFalse);
    });
  });

  group('Today’s three', () {
    test('progress gives partial credit for tasks; done counts whole rituals', () {
      final plan = BaselineEngine.planFor(now);
      final report = BaselineEngine.compute(
        sessions: [_session(now.subtract(const Duration(hours: 1)), plan.first)],
        sleep: [_night(DateTime(now.year, now.month, now.day, 6, 30))],
        now: now,
      );
      final none = DailyRituals.of(report, null);
      expect(none.sleepLogged, isTrue);
      expect(none.tasksDone, 1);
      expect(none.done, 1);
      expect(none.progress, closeTo((1 + 1 / plan.length) / 3, 1e-9));
      expect(none.allDone, isFalse);

      final checkedIn = DailyRituals.of(report, MoodEntry(at: now, weather: Weather.sunny));
      expect(checkedIn.done, 2);
      expect(checkedIn.encouragement, contains('one more'));
    });

    test('all three done clears the sky', () {
      const r = DailyRituals(mood: null, tasksDone: 4, tasksTotal: 4, sleepLogged: true);
      expect(r.done, 2);
      final all = DailyRituals(mood: MoodEntry(at: now, weather: Weather.stormy), tasksDone: 4, tasksTotal: 4, sleepLogged: true);
      expect(all.allDone, isTrue);
      expect(all.progress, 1);
    });
  });

  group('Your week', () {
    test('counts days shown up, orders the sky and keeps good things', () {
      final today = Dates.day(now);
      DateTime daysAgo(int d, [int hour = 9]) => DateTime(today.year, today.month, today.day - d, hour);
      final moods = [
        MoodEntry(at: daysAgo(0), weather: Weather.sunny, goodThing: 'Mangoes!'),
        MoodEntry(at: daysAgo(2), weather: Weather.partly),
        MoodEntry(at: daysAgo(3), weather: Weather.cloudy, goodThing: 'A long walk'),
        MoodEntry(at: daysAgo(9), weather: Weather.rainy),
      ];
      final sessions = [
        _session(daysAgo(1, 19), GameId.tapTempo),
        _session(daysAgo(1, 20), GameId.tapTempo),
        _session(daysAgo(4), GameId.colorClash),
        _session(daysAgo(10), GameId.colorClash),
      ];
      final sleep = [_night(daysAgo(5, 7)), _night(daysAgo(12, 7))];
      final report = BaselineEngine.compute(sessions: sessions, sleep: sleep, now: now);
      final story = WeekStory.compute(sessions: sessions, sleep: sleep, moods: moods, report: report, now: now);

      expect(story.daysThisWeek, 6, reason: 'days 0–5 have something; day 6 has nothing');
      expect(story.daysLastWeek, 3, reason: 'days 9, 10 and 12');
      expect(story.sky.length, 7);
      expect(story.sky.last?.weather, Weather.sunny, reason: 'today is last');
      expect(story.sky[6 - 2]?.weather, Weather.partly);
      expect(story.sky[0], isNull);
      expect(story.checkIns, 3);
      expect(story.goodThings, ['Mangoes!', 'A long walk'], reason: 'newest first');
      expect(story.usualWeather, Weather.partly, reason: 'mean of 5, 4 and 3');
      expect(story.favourite, GameId.tapTempo);
      expect(story.favouriteCount, 2);
      expect(story.tasksThisWeek, 3);
    });

    test('the demo week has a story to tell', () {
      final demoNow = DateTime.now();
      final demo = DemoSeed.generate(demoNow);
      final report = BaselineEngine.compute(sessions: demo.sessions, sleep: demo.sleep, now: demoNow);
      final story = WeekStory.compute(sessions: demo.sessions, sleep: demo.sleep, moods: demo.moods, report: report, now: demoNow);
      expect(story.daysThisWeek, 7);
      expect(story.checkIns, greaterThan(3));
      expect(story.sky.last, isNull, reason: 'the demo leaves today’s check-in for the viewer');
      expect(story.steadiest, isIn(Domain.values));
    });
  });

  group('Breathing', () {
    test('a cycle fills and empties the lungs in order', () {
      const p = BreathPattern.box;
      expect(p.cycleSeconds, 16);
      expect(p.at(0).phase.kind, BreathKind.inhale);
      expect(p.at(0).fill, closeTo(0, 1e-9));
      expect(p.at(4.0).phase.kind, BreathKind.hold);
      expect(p.at(5).fill, closeTo(1, 1e-9));
      expect(p.at(10).phase.kind, BreathKind.exhale);
      expect(p.at(14).phase.kind, BreathKind.rest);
      expect(p.at(14).fill, closeTo(0, 1e-9));
      expect(p.at(17).cycle, 1);
      expect(p.at(1).remaining, 3);
    });

    test('the physiological sigh tops up before its long exhale', () {
      const p = BreathPattern.sigh;
      expect(p.at(2.5 - 1e-6).fill, closeTo(0.8, 1e-3));
      expect(p.at(2.5).phase.kind, BreathKind.topUp);
      expect(p.at(3.5 - 1e-6).fill, closeTo(1, 1e-3));
      expect(p.at(9.9).phase.kind, BreathKind.exhale);
      expect(p.at(9.9).fill, lessThan(0.05));
    });

    test('session length rounds to whole breaths', () {
      expect(BreathPattern.resonance.cyclesFor(const Duration(minutes: 1)), 6, reason: 'six breaths a minute');
      expect(BreathPattern.fourSevenEight.cyclesFor(const Duration(minutes: 1)), 3);
      expect(BreathPattern.box.lengthFor(4), const Duration(seconds: 64));
      expect(BreathPattern.byId('nope'), BreathPattern.box);
    });
  });
}
