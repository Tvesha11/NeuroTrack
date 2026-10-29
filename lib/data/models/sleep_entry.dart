import '../../core/utils/dates.dart';

enum SleepSource { log, bedside }

/// One night of sleep. Identified by the calendar date of waking.
class SleepEntry {
  const SleepEntry({
    required this.bedtime,
    required this.wakeTime,
    required this.awakenings,
    required this.restlessness,
    required this.quality,
    this.source = SleepSource.log,
    this.movementIndex,
    this.note,
  });

  final DateTime bedtime;
  final DateTime wakeTime;
  final int awakenings;

  /// 1 (very still) … 5 (very restless).
  final int restlessness;

  /// 1 (poor) … 5 (excellent).
  final int quality;
  final SleepSource source;

  /// Share of minutes with movement, measured by Bedside Mode (0–100).
  final double? movementIndex;
  final String? note;

  String get id => Dates.key(wakeTime);
  Duration get duration => wakeTime.difference(bedtime);
  double get hours => duration.inMinutes / 60;

  Map<String, Object?> toMap() => {
        'bedtime': bedtime,
        'wakeTime': wakeTime,
        'awakenings': awakenings,
        'restlessness': restlessness,
        'quality': quality,
        'source': source.name,
        'movementIndex': movementIndex,
        'note': note,
      };

  static SleepEntry? fromMap(Map<String, Object?> m) {
    final bed = m['bedtime'];
    final wake = m['wakeTime'];
    if (bed is! DateTime || wake is! DateTime) return null;
    return SleepEntry(
      bedtime: bed,
      wakeTime: wake,
      awakenings: (m['awakenings'] as num?)?.toInt() ?? 0,
      restlessness: (m['restlessness'] as num?)?.toInt() ?? 2,
      quality: (m['quality'] as num?)?.toInt() ?? 3,
      source: m['source'] == 'bedside' ? SleepSource.bedside : SleepSource.log,
      movementIndex: (m['movementIndex'] as num?)?.toDouble(),
      note: m['note'] as String?,
    );
  }
}
