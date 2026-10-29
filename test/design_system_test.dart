// Guards the "Serene Glass" palette's accessibility guarantees (WCAG AA).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/theme/palette.dart';
import 'package:neurotrack/core/widgets/buttons.dart';
import 'package:neurotrack/data/models/game_info.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  const themes = {'light': NTPalette.light, 'dark': NTPalette.dark};

  test('text tokens reach 4.5:1 on the background and on glass', () {
    for (final MapEntry(key: name, value: p) in themes.entries) {
      final glass = Color.alphaBlend(p.glassFill, p.bg);
      final inks = {'primary': p.textPrimary, 'secondary': p.textSecondary, 'tertiary': p.textTertiary, 'accent': p.accent};
      for (final MapEntry(key: role, value: ink) in inks.entries) {
        expect(contrast(ink, p.bg), greaterThanOrEqualTo(4.5), reason: '$name $role on background');
        expect(contrast(ink, glass), greaterThanOrEqualTo(4.5), reason: '$name $role on glass');
      }
    }
  });

  test('status inks stay legible on their tinted pills', () {
    const statuses = [NTColors.stable, NTColors.improved, NTColors.shift, NTColors.monitor, NTColors.learning, NTColors.rose];
    for (final MapEntry(key: name, value: p) in themes.entries) {
      final glass = Color.alphaBlend(p.glassFill, p.bg);
      for (final c in statuses) {
        final pill = Color.alphaBlend(c.withValues(alpha: 0.16), glass);
        expect(contrast(p.ink(c), pill), greaterThanOrEqualTo(4.5), reason: '$name ink for $c');
      }
    }
  });

  test('white labels are legible on buttons, banners and task tiles', () {
    for (final g in [NTColors.brandButton, for (final game in Games.all) game.gradient]) {
      final fixed = legibleGradient(g);
      expect(contrast(Colors.white, Color.lerp(fixed.first, fixed.last, 0.5)!), greaterThanOrEqualTo(4.5), reason: 'button $g');
    }
    const banners = [
      NTColors.bannerCheckIn,
      NTColors.bannerExperiment,
      NTColors.bannerScience,
      NTColors.bannerSleep,
      NTColors.bannerInsights,
      NTColors.bannerNight,
    ];
    for (final b in banners) {
      expect(contrast(Colors.white, b.first), greaterThanOrEqualTo(4.5), reason: 'banner text sits on the first stop of $b');
    }
    for (final game in Games.all) {
      expect(contrast(Colors.white, game.gradient.last), greaterThanOrEqualTo(4.5), reason: '${game.title} tile title sits on the deep stop');
    }
  });
}
