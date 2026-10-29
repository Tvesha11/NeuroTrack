import 'domain.dart';
import 'game_info.dart';

/// One completed play of a task and the features it produced.
class GameSession {
  const GameSession({
    required this.id,
    required this.game,
    required this.startedAt,
    required this.duration,
    required this.features,
    this.meta = const {},
  });

  final String id;
  final GameId game;
  final DateTime startedAt;
  final Duration duration;
  final Map<String, double> features;
  final Map<String, Object?> meta;

  Domain get domain => Games.of(game).domain;

  Map<String, Object?> toMap() => {
        'game': game.name,
        'domain': domain.name,
        'startedAt': startedAt,
        'durationMs': duration.inMilliseconds,
        'features': features,
        'meta': meta,
      };

  /// Expects timestamps already converted to [DateTime] by the repository.
  static GameSession? fromMap(String id, Map<String, Object?> m) {
    final game = GameId.values.where((g) => g.name == m['game']).firstOrNull;
    final started = m['startedAt'];
    if (game == null || started is! DateTime) return null;
    final raw = (m['features'] as Map?) ?? const {};
    return GameSession(
      id: id,
      game: game,
      startedAt: started,
      duration: Duration(milliseconds: (m['durationMs'] as num?)?.toInt() ?? 0),
      features: {
        for (final e in raw.entries)
          if (e.value is num) e.key.toString(): (e.value as num).toDouble(),
      },
      meta: Map<String, Object?>.from((m['meta'] as Map?) ?? const {}),
    );
  }
}
