import 'package:flutter/cupertino.dart';

import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/services/baseline_engine.dart';
import '../games/game_intro_screen.dart';
import '../insights/domain_detail_screen.dart';

Future<void> openGame(BuildContext context, GameId id) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => GameIntroScreen(game: Games.of(id))));

Future<void> openDomain(BuildContext context, Domain d) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => DomainDetailScreen(domain: d)));

/// The next unfinished task in today's check-in, if any.
GameId? nextCheckInGame(BaselineReport r) {
  for (final g in BaselineEngine.planFor(r.now)) {
    if (!r.playedToday.contains(g)) return g;
  }
  return null;
}
