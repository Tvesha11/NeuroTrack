import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/theme/palette.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/stats.dart';
import '../models/domain.dart';
import '../models/feature.dart';
import '../models/game_info.dart';
import '../models/game_session.dart';
import '../models/sleep_entry.dart';

/// Where a measurement sits relative to the person's own normal.
/// Deliberately non-diagnostic language throughout.
enum Signal {
  learning,
  needsData,
  steady,
  improved,
  shift,
  monitor;

  String get label => switch (this) {
        Signal.learning => 'Learning',
        Signal.needsData => 'Needs a check-in',
        Signal.steady => 'Within your normal',
        Signal.improved => 'Above your normal',
        Signal.shift => 'Slight shift',
        Signal.monitor => 'Worth monitoring',
      };

  String get short => switch (this) {
        Signal.learning => 'Learning',
        Signal.needsData => 'No recent data',
        Signal.steady => 'Steady',
        Signal.improved => 'Better',
        Signal.shift => 'Shifted',
        Signal.monitor => 'Monitor',
      };

  IconData get icon => switch (this) {
        Signal.learning => CupertinoIcons.hourglass,
        Signal.needsData => CupertinoIcons.clock_fill,
        Signal.steady => CupertinoIcons.checkmark_seal_fill,
        Signal.improved => CupertinoIcons.arrow_up_right_circle_fill,
        Signal.shift => CupertinoIcons.exclamationmark_circle_fill,
        Signal.monitor => CupertinoIcons.flag_fill,
      };

  Color get color => switch (this) {
        Signal.learning => NTColors.learning,
        Signal.needsData => const Color(0xFF94A3B8),
        Signal.steady => NTColors.stable,
        Signal.improved => NTColors.improved,
        Signal.shift => NTColors.shift,
        Signal.monitor => NTColors.monitor,
      };

  int get severity => switch (this) {
        Signal.learning || Signal.needsData => 0,
        Signal.improved || Signal.steady => 1,
        Signal.shift => 2,
        Signal.monitor => 3,
      };
}

class Observation {
  const Observation(this.time, this.value);
  final DateTime time;
  final double value;
}

class FeatureReport {
  const FeatureReport({
    required this.def,
    required this.series,
    required this.signal,
    this.baseline = const [],
    this.baselineEnd,
    this.median,
    this.spread,
    this.recent = const [],
    this.recentMedian,
    this.z,
    this.adverse,
  });

  final FeatureDef def;
  final List<Observation> series;
  final List<Observation> baseline;
  final DateTime? baselineEnd;
  final double? median;
  final double? spread;
  final List<Observation> recent;
  final double? recentMedian;

  /// Signed robust z of the recent median against the baseline.
  final double? z;

  /// z re-oriented so that positive always means "away from healthy".
  final double? adverse;
  final Signal signal;

  bool get ready => median != null;
  Observation? get latest => series.isEmpty ? null : series.last;
  double get countProgress => (baseline.length / BaselineEngine.minBaseline).clamp(0.0, 1.0);

  double? get changePct {
    if (median == null || recentMedian == null || median == 0) return null;
    return (recentMedian! - median!) / median!.abs() * 100;
  }

  /// Adverse z for an individual value, used for daily trend lines.
  double adverseOf(double value) {
    if (median == null || spread == null || spread == 0) return 0;
    final zz = (value - median!) / spread!;
    return switch (def.direction) {
      Direction.higherBetter => -zz,
      Direction.lowerBetter => zz,
      Direction.twoSided => zz.abs(),
    };
  }
}

class DomainReport {
  const DomainReport({
    required this.domain,
    required this.features,
    required this.signal,
    required this.countProgress,
    required this.trend,
    this.drift,
    this.lastActivity,
  });

  final Domain domain;
  final List<FeatureReport> features;
  final double? drift;
  final Signal signal;
  final double countProgress;
  final List<Observation> trend;
  final DateTime? lastActivity;

  bool get ready => features.any((f) => f.ready);
  double? get match => drift == null ? null : BaselineEngine.matchFromDrift(drift!);
  int get observations => features.fold(0, (n, f) => math.max(n, f.series.length));
}

class BaselineReport {
  const BaselineReport({
    required this.now,
    required this.domains,
    required this.signal,
    required this.trend,
    required this.progress,
    required this.learningDay,
    required this.ready,
    required this.noise,
    required this.detectability,
    required this.totalSessions,
    required this.activeDays,
    required this.streak,
    required this.playedToday,
    required this.sleepLoggedToday,
    this.firstActivity,
    this.learningEnd,
    this.drift,
  });

  final DateTime now;
  final DateTime? firstActivity;
  final DateTime? learningEnd;
  final Map<Domain, DomainReport> domains;
  final double? drift;
  final Signal signal;
  final List<Observation> trend;
  final double progress;
  final int learningDay;
  final bool ready;

  /// Day-to-day variability of each signal during the learning period
  /// (keys: sleep, movement, cognition, combined). Lower is steadier.
  final Map<String, double?> noise;

  /// Recent change divided by that variability. Higher means a change
  /// stands out more clearly from everyday noise.
  final Map<String, double?> detectability;
  final int totalSessions;
  final int activeDays;
  final int streak;
  final Set<GameId> playedToday;
  final bool sleepLoggedToday;

  double? get match => drift == null ? null : BaselineEngine.matchFromDrift(drift!);
  bool get isEmpty => firstActivity == null;

  DomainReport? get mostChanged {
    DomainReport? worst;
    for (final d in domains.values) {
      if (d.drift == null) continue;
      if (worst == null || d.drift! > worst.drift!) worst = d;
    }
    return worst;
  }

  static BaselineReport empty(DateTime now) => BaselineEngine.compute(sessions: const [], sleep: const [], now: now);
}

abstract final class BaselineEngine {
  static const learningDays = 14;
  static const minBaseline = 4;
  static const recentDays = 7;
  static const shiftZ = 1.0;
  static const monitorZ = 2.0;

  /// Maps drift (adverse z) to a friendly 0–100 "baseline match".
  static double matchFromDrift(double drift) {
    final d = math.max(0.0, drift);
    return 100 * math.exp(-d * d / 5);
  }

  static Signal signalFor(double adverse, {bool twoSided = false}) {
    if (adverse >= monitorZ) return Signal.monitor;
    if (adverse >= shiftZ) return Signal.shift;
    if (!twoSided && adverse <= -shiftZ) return Signal.improved;
    return Signal.steady;
  }

  /// Daily check-in: two short core tasks every day, plus an alternating
  /// pair, so every task collects a baseline within the learning period.
  static List<GameId> planFor(DateTime day) {
    final even = Dates.daysBetween(DateTime(2024), day).isEven;
    return even
        ? const [GameId.tapTempo, GameId.symbolSprint, GameId.colorClash, GameId.pathTilt]
        : const [GameId.tapTempo, GameId.symbolSprint, GameId.sequenceRecall, GameId.keyRhythm];
  }

  static BaselineReport compute({
    required List<GameSession> sessions,
    required List<SleepEntry> sleep,
    required DateTime now,
  }) {
    final ordered = [...sessions]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final nights = sleep.where((n) => n.hours > 0 && n.hours < 20).toList()
      ..sort((a, b) => a.wakeTime.compareTo(b.wakeTime));

    final series = <String, List<Observation>>{};
    void add(String key, DateTime t, double v) {
      if (v.isFinite) (series[key] ??= []).add(Observation(t, v));
    }

    for (final s in ordered) {
      for (final e in s.features.entries) {
        add(e.key, s.startedAt, e.value);
      }
    }
    double minutes(DateTime d) => d.hour * 60 + d.minute + d.second / 60;
    for (final n in nights) {
      add(Features.sleepDuration.key, n.wakeTime, n.hours);
      add(Features.sleepRestlessness.key, n.wakeTime, n.restlessness.toDouble());
      add(Features.sleepAwakenings.key, n.wakeTime, n.awakenings.toDouble());
      final week = nights
          .where((o) => !o.wakeTime.isAfter(n.wakeTime) && n.wakeTime.difference(o.wakeTime).inHours < 7 * 24)
          .toList();
      if (week.length >= 3) {
        final bed = Stats.circularSdMinutes(week.map((o) => minutes(o.bedtime)));
        final wake = Stats.circularSdMinutes(week.map((o) => minutes(o.wakeTime)));
        add(Features.sleepRegularity.key, n.wakeTime, (bed + wake) / 2);
      }
    }

    DateTime? first;
    for (final list in series.values) {
      if (list.isNotEmpty && (first == null || list.first.time.isBefore(first))) first = list.first.time;
    }
    final learningEnd = first == null ? null : Dates.day(first).add(const Duration(days: learningDays));

    final features = {for (final def in Features.all) def.key: _feature(def, series[def.key] ?? const [], now)};
    final domains = {
      for (final d in Domain.values) d: _domain(d, [for (final f in Features.forDomain(d)) features[f.key]!]),
    };

    final byDay = <DateTime, List<double>>{};
    for (final dr in domains.values) {
      for (final o in dr.trend) {
        (byDay[Dates.day(o.time)] ??= []).add(o.value);
      }
    }
    final trend = [for (final e in byDay.entries) Observation(e.key, Stats.mean(e.value))]
      ..sort((a, b) => a.time.compareTo(b.time));

    final since = now.subtract(const Duration(days: recentDays));
    double? noiseOf(List<Observation> t) {
      if (learningEnd == null) return null;
      final v = [for (final o in t) if (o.time.isBefore(learningEnd)) o.value];
      return v.length >= 4 ? Stats.sd(v) : null;
    }

    double? detectOf(List<Observation> t) {
      if (learningEnd == null) return null;
      final base = [for (final o in t) if (o.time.isBefore(learningEnd)) o.value];
      final recent = [for (final o in t) if (!o.time.isBefore(learningEnd) && o.time.isAfter(since)) o.value];
      if (base.length < 4 || recent.isEmpty) return null;
      final sd = Stats.sd(base);
      if (sd <= 0) return null;
      return (Stats.mean(recent) - Stats.mean(base)) / sd;
    }

    final drifts = [for (final d in domains.values) if (d.drift != null) d.drift!];
    final drift = drifts.isEmpty ? null : Stats.mean(drifts);
    final learningDay = first == null ? 0 : Dates.daysBetween(first, now) + 1;
    final timeProgress = first == null ? 0.0 : (Dates.daysBetween(first, now) / learningDays).clamp(0.0, 1.0);
    final progress = 0.5 * timeProgress + 0.5 * Stats.mean(domains.values.map((d) => d.countProgress));
    final ready = learningDay > learningDays && domains.values.where((d) => d.ready).length >= 2;

    var signal = drift == null ? (ready ? Signal.needsData : Signal.learning) : signalFor(drift);
    // The combined signal should never hide one domain that clearly moved.
    final worst = domains.values.fold(0, (m, d) => math.max(m, d.signal.severity));
    if (drift != null && signal.severity < Signal.shift.severity && worst >= Signal.monitor.severity) {
      signal = Signal.shift;
    }

    final activeDays = <DateTime>{
      for (final s in ordered) Dates.day(s.startedAt),
      for (final n in nights) Dates.day(n.wakeTime),
    };
    var streak = 0;
    var cursor = Dates.day(now);
    if (!activeDays.contains(cursor)) cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    return BaselineReport(
      now: now,
      firstActivity: first,
      learningEnd: learningEnd,
      domains: domains,
      drift: drift,
      signal: signal,
      trend: trend,
      progress: progress.clamp(0.0, 1.0),
      learningDay: learningDay,
      ready: ready,
      noise: {
        for (final d in domains.values) d.domain.name: noiseOf(d.trend),
        'combined': noiseOf(trend),
      },
      detectability: {
        for (final d in domains.values) d.domain.name: detectOf(d.trend),
        'combined': detectOf(trend),
      },
      totalSessions: ordered.length,
      activeDays: activeDays.length,
      streak: streak,
      playedToday: {for (final s in ordered) if (Dates.sameDay(s.startedAt, now)) s.game},
      sleepLoggedToday: nights.any((n) => Dates.sameDay(n.wakeTime, now)),
    );
  }

  static FeatureReport _feature(FeatureDef def, List<Observation> obs, DateTime now) {
    if (obs.isEmpty) return FeatureReport(def: def, series: const [], signal: Signal.learning);

    // The very first play of a game is treated as familiarisation (practice
    // effects are largest there) and kept out of the baseline.
    final candidates = def.game == null ? obs : obs.skip(1).toList();
    var windowEnd = Dates.day(obs.first.time).add(const Duration(days: learningDays));
    var baseline = [for (final o in candidates) if (o.time.isBefore(windowEnd)) o];
    if (baseline.length < minBaseline && candidates.length >= minBaseline) {
      // Sparse use: extend the learning window until enough data exists.
      baseline = candidates.take(minBaseline).toList();
      final last = baseline.last.time;
      if (!last.isBefore(windowEnd)) windowEnd = last.add(const Duration(milliseconds: 1));
    }

    if (baseline.length < minBaseline) {
      return FeatureReport(def: def, series: obs, baseline: baseline, baselineEnd: windowEnd, signal: Signal.learning);
    }

    final values = baseline.map((o) => o.value).toList();
    final median = Stats.median(values);
    final spread = math.max(Stats.robustSpread(values), math.max(def.minSpread, median.abs() * 0.03));
    final since = now.subtract(const Duration(days: recentDays));
    final recent = [for (final o in obs) if (!o.time.isBefore(windowEnd) && o.time.isAfter(since)) o];

    double? recentMedian;
    double? z;
    double? adverse;
    if (recent.isNotEmpty) {
      recentMedian = Stats.median(recent.map((o) => o.value));
      z = (recentMedian - median) / spread;
      adverse = switch (def.direction) {
        Direction.higherBetter => -z,
        Direction.lowerBetter => z,
        Direction.twoSided => z.abs(),
      };
    }

    final Signal signal;
    if (adverse != null) {
      signal = signalFor(adverse, twoSided: def.direction == Direction.twoSided);
    } else {
      signal = now.isBefore(windowEnd) ? Signal.learning : Signal.needsData;
    }

    return FeatureReport(
      def: def,
      series: obs,
      baseline: baseline,
      baselineEnd: windowEnd,
      median: median,
      spread: spread,
      recent: recent,
      recentMedian: recentMedian,
      z: z,
      adverse: adverse,
      signal: signal,
    );
  }

  static DomainReport _domain(Domain domain, List<FeatureReport> features) {
    final scored = [for (final f in features) if (f.adverse != null) f.adverse!.clamp(-1.0, 4.0)];
    final drift = scored.isEmpty ? null : Stats.mean(scored);
    final ready = features.where((f) => f.ready).toList();

    final Signal signal;
    if (drift != null) {
      signal = signalFor(drift);
    } else if (ready.isNotEmpty && ready.every((f) => f.signal == Signal.needsData)) {
      signal = Signal.needsData;
    } else {
      signal = Signal.learning;
    }

    final perDay = <DateTime, Map<String, List<double>>>{};
    for (final f in ready) {
      for (final o in f.series) {
        perDay.putIfAbsent(Dates.day(o.time), () => {}).putIfAbsent(f.def.key, () => []).add(
              f.adverseOf(o.value).clamp(-4.0, 6.0),
            );
      }
    }
    final trend = [
      for (final e in perDay.entries) Observation(e.key, Stats.mean(e.value.values.map(Stats.mean))),
    ]..sort((a, b) => a.time.compareTo(b.time));

    DateTime? last;
    for (final f in features) {
      final t = f.latest?.time;
      if (t != null && (last == null || t.isAfter(last))) last = t;
    }

    return DomainReport(
      domain: domain,
      features: features,
      drift: drift,
      signal: signal,
      countProgress: Stats.mean(features.map((f) => f.countProgress)),
      trend: trend,
      lastActivity: last,
    );
  }
}
