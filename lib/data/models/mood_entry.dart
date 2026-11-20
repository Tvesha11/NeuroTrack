import 'package:flutter/cupertino.dart';

import '../../core/utils/dates.dart';

/// "Inner weather": how someone feels today, as a sky. A friendlier way to
/// ask about mood — and it doubles as context for the baseline, because
/// low mood, stress and tiredness all nudge reaction times and sleep.
enum Weather {
  sunny,
  partly,
  cloudy,
  rainy,
  stormy;

  /// The sky, for the picker and the Today scene.
  String get label => switch (this) {
        Weather.sunny => 'Sunny',
        Weather.partly => 'Partly sunny',
        Weather.cloudy => 'Cloudy',
        Weather.rainy => 'Rainy',
        Weather.stormy => 'Stormy',
      };

  /// What it means, in plain words.
  String get feeling => switch (this) {
        Weather.sunny => 'Bright and light',
        Weather.partly => 'Pretty good',
        Weather.cloudy => 'Somewhere in between',
        Weather.rainy => 'A bit low',
        Weather.stormy => 'Heavy or overwhelmed',
      };

  /// The week's typical sky, as a phrase ("Mostly sunny").
  String get mostly => switch (this) {
        Weather.sunny => 'Mostly sunny',
        Weather.partly => 'Sunny spells',
        Weather.cloudy => 'Mostly cloudy',
        Weather.rainy => 'Mostly rainy',
        Weather.stormy => 'A stormy week',
      };

  IconData get icon => switch (this) {
        Weather.sunny => CupertinoIcons.sun_max_fill,
        Weather.partly => CupertinoIcons.cloud_sun_fill,
        Weather.cloudy => CupertinoIcons.cloud_fill,
        Weather.rainy => CupertinoIcons.cloud_rain_fill,
        Weather.stormy => CupertinoIcons.cloud_bolt_rain_fill,
      };

  /// Picker and chip colours: bright stop first, deep stop last.
  List<Color> get colors => switch (this) {
        Weather.sunny => const [Color(0xFFFFD27A), Color(0xFFF08A2C)],
        Weather.partly => const [Color(0xFF8CCBF5), Color(0xFF3A8DDE)],
        Weather.cloudy => const [Color(0xFFB8C6D8), Color(0xFF6F819C)],
        Weather.rainy => const [Color(0xFF8FB0D6), Color(0xFF4A6A9A)],
        Weather.stormy => const [Color(0xFF8E9AB8), Color(0xFF46506E)],
      };

  /// 5 (sunny) … 1 (stormy), for charts and averages.
  int get score => 5 - index;

  /// A heavy day: the app gently offers a calm minute and support.
  bool get heavy => this == Weather.rainy || this == Weather.stormy;

  static Weather fromScore(double score) => Weather.values[(5 - score.round()).clamp(0, 4)];
}

/// Optional context for the day. Stored by [key] so research data stays
/// stable if the wording changes.
enum DayTag {
  tired('tired', 'Tired', CupertinoIcons.zzz),
  unwell('unwell', 'Unwell', CupertinoIcons.bandage_fill),
  pain('pain', 'In pain', CupertinoIcons.exclamationmark_circle_fill),
  busy('busy', 'Busy day', CupertinoIcons.briefcase_fill),
  caffeine('caffeine', 'Caffeine', CupertinoIcons.flame_fill),
  alcohol('alcohol', 'Alcohol', CupertinoIcons.drop_fill),
  exercise('exercise', 'Exercised', CupertinoIcons.sportscourt_fill),
  travel('travel', 'Travelling', CupertinoIcons.airplane),
  medication('medication', 'New medication', CupertinoIcons.capsule_fill);

  const DayTag(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static DayTag? byKey(String key) => values.where((t) => t.key == key).firstOrNull;
}

/// One check-in per calendar day (document id `yyyy-MM-dd`); checking in
/// again the same day replaces it.
class MoodEntry {
  const MoodEntry({
    required this.at,
    required this.weather,
    this.energy = 3,
    this.stress = 2,
    this.tags = const [],
    this.goodThing,
  });

  final DateTime at;
  final Weather weather;

  /// 1 (running on empty) … 5 (full of energy).
  final int energy;

  /// 1 (calm) … 5 (very stressed).
  final int stress;

  /// [DayTag] keys.
  final List<String> tags;

  /// "One good thing today" — a tiny gratitude note. Private to the user.
  final String? goodThing;

  static const maxGoodThing = 140;

  String get id => Dates.key(at);

  List<DayTag> get dayTags => [for (final k in tags) ?DayTag.byKey(k)];

  MoodEntry copyWith({DateTime? at, Weather? weather, int? energy, int? stress, List<String>? tags, String? goodThing}) =>
      MoodEntry(
        at: at ?? this.at,
        weather: weather ?? this.weather,
        energy: energy ?? this.energy,
        stress: stress ?? this.stress,
        tags: tags ?? this.tags,
        goodThing: goodThing ?? this.goodThing,
      );

  Map<String, Object?> toMap() => {
        'at': at,
        'weather': weather.name,
        'energy': energy,
        'stress': stress,
        'tags': tags,
        'goodThing': goodThing,
      };

  static MoodEntry? fromMap(Map<String, Object?> m) {
    final at = m['at'];
    final weather = Weather.values.where((w) => w.name == m['weather']).firstOrNull;
    if (at is! DateTime || weather == null) return null;
    final note = (m['goodThing'] as String?)?.trim();
    return MoodEntry(
      at: at,
      weather: weather,
      energy: ((m['energy'] as num?)?.toInt() ?? 3).clamp(1, 5),
      stress: ((m['stress'] as num?)?.toInt() ?? 2).clamp(1, 5),
      tags: [for (final t in (m['tags'] as List?) ?? const []) if (t is String) t],
      goodThing: note == null || note.isEmpty ? null : note,
    );
  }
}
