import 'dart:math' as math;

/// Small, dependency-free statistics helpers. Robust estimators (median, MAD)
/// are preferred throughout because personal data is small and noisy.
abstract final class Stats {
  static double mean(Iterable<double> xs) {
    var n = 0;
    var sum = 0.0;
    for (final x in xs) {
      sum += x;
      n++;
    }
    return n == 0 ? double.nan : sum / n;
  }

  static double median(Iterable<double> xs) => quantile(xs, 0.5);

  /// Linear-interpolated quantile, q in [0, 1].
  static double quantile(Iterable<double> xs, double q) {
    final sorted = xs.where((x) => x.isFinite).toList()..sort();
    if (sorted.isEmpty) return double.nan;
    if (sorted.length == 1) return sorted.first;
    final pos = (sorted.length - 1) * q.clamp(0.0, 1.0);
    final lo = pos.floor();
    final hi = pos.ceil();
    return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
  }

  /// Sample standard deviation (n − 1).
  static double sd(Iterable<double> xs) {
    final list = xs.where((x) => x.isFinite).toList();
    if (list.length < 2) return 0;
    final m = mean(list);
    var ss = 0.0;
    for (final x in list) {
      ss += (x - m) * (x - m);
    }
    return math.sqrt(ss / (list.length - 1));
  }

  /// Median absolute deviation (unscaled).
  static double mad(Iterable<double> xs) {
    final list = xs.where((x) => x.isFinite).toList();
    if (list.isEmpty) return double.nan;
    final m = median(list);
    return median(list.map((x) => (x - m).abs()));
  }

  /// Robust spread: MAD scaled to be consistent with the SD of a normal
  /// distribution, falling back to the SD when the MAD collapses to zero.
  static double robustSpread(Iterable<double> xs) {
    final list = xs.where((x) => x.isFinite).toList();
    if (list.length < 2) return 0;
    final scaled = 1.4826 * mad(list);
    return scaled > 0 ? scaled : sd(list);
  }

  /// Coefficient of variation in percent.
  static double cv(Iterable<double> xs) {
    final list = xs.where((x) => x.isFinite).toList();
    final m = mean(list);
    if (list.length < 2 || m == 0 || m.isNaN) return 0;
    return sd(list) / m.abs() * 100;
  }

  static double iqr(Iterable<double> xs) => quantile(xs, 0.75) - quantile(xs, 0.25);

  /// Circular standard deviation, in minutes, for clock times expressed as
  /// minutes after midnight (so 23:50 and 00:10 are 20 minutes apart).
  static double circularSdMinutes(Iterable<double> minutesOfDay) {
    final list = minutesOfDay.toList();
    if (list.length < 2) return 0;
    var s = 0.0;
    var c = 0.0;
    for (final m in list) {
      final a = m / 1440 * 2 * math.pi;
      s += math.sin(a);
      c += math.cos(a);
    }
    final r = math.sqrt(s * s + c * c) / list.length;
    if (r >= 1) return 0;
    final sdRad = math.sqrt(-2 * math.log(r));
    return sdRad / (2 * math.pi) * 1440;
  }
}
