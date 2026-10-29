import 'package:flutter/cupertino.dart';

import '../../core/theme/palette.dart';

/// The three measurement domains NeuroTrack combines.
enum Domain {
  sleep,
  movement,
  cognition;

  String get label => switch (this) {
        Domain.sleep => 'Sleep',
        Domain.movement => 'Movement',
        Domain.cognition => 'Cognition',
      };

  String get blurb => switch (this) {
        Domain.sleep => 'Duration, schedule consistency, night movement and awakenings.',
        Domain.movement => 'Tapping speed and rhythm, steadiness, left–right symmetry and typing timing.',
        Domain.cognition => 'Working memory, sustained attention, reaction time and interference control.',
      };

  List<Color> get gradient => switch (this) {
        Domain.sleep => NTColors.sleep,
        Domain.movement => NTColors.movement,
        Domain.cognition => NTColors.cognition,
      };

  IconData get icon => switch (this) {
        Domain.sleep => CupertinoIcons.moon_stars_fill,
        Domain.movement => CupertinoIcons.hand_draw_fill,
        Domain.cognition => CupertinoIcons.lightbulb_fill,
      };
}
