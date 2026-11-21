import '../../core/utils/dates.dart';
import '../../core/widgets/companion.dart' show companionName;
import '../models/domain.dart';
import '../models/game_info.dart';
import '../models/game_session.dart';
import '../models/mood_entry.dart';
import '../models/sleep_entry.dart';
import 'baseline_engine.dart';

/// Today's three small things: check in with yourself, play today's tasks,
/// log last night's sleep. Finishing them clears the sky on the Today
/// screen. Nothing breaks if a day is missed — there are no streaks.
class DailyRituals {
  const DailyRituals({required this.mood, required this.tasksDone, required this.tasksTotal, required this.sleepLogged});

  final MoodEntry? mood;
  final int tasksDone;
  final int tasksTotal;
  final bool sleepLogged;

  static const total = 3;

  bool get checkedIn => mood != null;
  bool get tasksComplete => tasksTotal > 0 && tasksDone >= tasksTotal;
  int get done => (checkedIn ? 1 : 0) + (tasksComplete ? 1 : 0) + (sleepLogged ? 1 : 0);
  bool get allDone => done == total;

  /// 0…1 with partial credit for tasks — drives the progress bar and how
  /// far the clouds part.
  double get progress =>
      ((checkedIn ? 1 : 0) + (tasksTotal == 0 ? 0 : tasksDone / tasksTotal) + (sleepLogged ? 1 : 0)) / total;

  static DailyRituals of(BaselineReport report, MoodEntry? todayMood) {
    final plan = BaselineEngine.planFor(report.now);
    return DailyRituals(
      mood: todayMood,
      tasksDone: plan.where(report.playedToday.contains).length,
      tasksTotal: plan.length,
      sleepLogged: report.sleepLoggedToday,
    );
  }

  /// Gentle words for the progress card. Never guilt.
  String get encouragement => switch (done) {
        0 => 'Three small things for a clearer sky.',
        1 => 'The clouds are starting to part.',
        2 => 'Nearly clear — one more to go.',
        _ => 'Clear skies. That’s everything for today.',
      };
}

/// How Jugnu, the companion, describes the day's inner weather.
String companionFeeling(Weather? w) => switch (w) {
      null => '$companionName is waiting to hear about your day',
      Weather.sunny => '$companionName is feeling bright today',
      Weather.partly => '$companionName is feeling cheerful today',
      Weather.cloudy => '$companionName is feeling a little grey today',
      Weather.rainy => '$companionName is feeling drizzly today',
      Weather.stormy => '$companionName is weathering a storm today',
    };

/// The week in a few bold numbers, for Insights → Your week.
class WeekStory {
  const WeekStory({
    required this.daysThisWeek,
    required this.daysLastWeek,
    required this.sky,
    required this.goodThings,
    required this.tasksThisWeek,
    required this.steadiest,
    required this.favourite,
    required this.favouriteCount,
  });

  /// Distinct days with any check-in, task or sleep log (out of 7).
  final int daysThisWeek;
  final int daysLastWeek;

  /// The last seven days' inner weather, oldest first (null = no check-in).
  final List<MoodEntry?> sky;

  /// "One good thing" notes from the last seven days, newest first.
  final List<String> goodThings;
  final int tasksThisWeek;

  /// The domain with the least day-to-day noise while learning.
  final Domain? steadiest;

  /// The most-played task this week.
  final GameId? favourite;
  final int favouriteCount;

  int get checkIns => sky.whereType<MoodEntry>().length;

  /// The typical sky this week (rounded mean of check-ins).
  Weather? get usualWeather {
    final logged = sky.whereType<MoodEntry>().toList();
    if (logged.isEmpty) return null;
    final mean = logged.fold<int>(0, (n, m) => n + m.weather.score) / logged.length;
    return Weather.fromScore(mean);
  }

  static WeekStory compute({
    required List<GameSession> sessions,
    required List<SleepEntry> sleep,
    required List<MoodEntry> moods,
    required BaselineReport report,
    required DateTime now,
  }) {
    final today = Dates.day(now);
    int age(DateTime t) => Dates.daysBetween(t, today);
    final active = <int>{
      for (final s in sessions) age(s.startedAt),
      for (final n in sleep) age(n.wakeTime),
      for (final m in moods) age(m.at),
    };
    final byAge = {for (final m in moods) age(m.at): m};
    final thisWeek = [for (final s in sessions) if (age(s.startedAt) >= 0 && age(s.startedAt) < 7) s];
    final counts = <GameId, int>{};
    for (final s in thisWeek) {
      counts[s.game] = (counts[s.game] ?? 0) + 1;
    }
    final favourite = counts.entries.fold<MapEntry<GameId, int>?>(null, (best, e) => best == null || e.value > best.value ? e : best);

    Domain? steadiest;
    double? lowest;
    for (final d in Domain.values) {
      final n = report.noise[d.name];
      if (n != null && (lowest == null || n < lowest)) {
        lowest = n;
        steadiest = d;
      }
    }

    final recentMoods = [for (final m in moods) if (age(m.at) >= 0 && age(m.at) < 7) m]..sort((a, b) => b.at.compareTo(a.at));
    return WeekStory(
      daysThisWeek: active.where((a) => a >= 0 && a < 7).length,
      daysLastWeek: active.where((a) => a >= 7 && a < 14).length,
      sky: [for (var a = 6; a >= 0; a--) byAge[a]],
      goodThings: [for (final m in recentMoods) ?m.goodThing],
      tasksThisWeek: thisWeek.length,
      steadiest: steadiest,
      favourite: favourite?.key,
      favouriteCount: favourite?.value ?? 0,
    );
  }
}
