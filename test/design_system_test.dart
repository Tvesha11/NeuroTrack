// Guards the "Meadow" palette's accessibility guarantees (WCAG AA) and the
// frozen measurement stage.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/theme/palette.dart';
import 'package:neurotrack/core/theme/typography.dart';
import 'package:neurotrack/core/widgets/buttons.dart';
import 'package:neurotrack/core/widgets/meadow_scene.dart';
import 'package:neurotrack/data/models/game_info.dart';
import 'package:neurotrack/data/models/mood_entry.dart';
import 'package:neurotrack/features/calm/calm_corner.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  const themes = {'light': NTPalette.light, 'dark': NTPalette.dark};

  test('text tokens reach 4.5:1 on the background, on glass and on sheets', () {
    for (final MapEntry(key: name, value: p) in themes.entries) {
      final glass = Color.alphaBlend(p.glassFill, p.bg);
      final sheet = Color.alphaBlend(p.sheet, p.bg);
      final inks = {'primary': p.textPrimary, 'secondary': p.textSecondary, 'tertiary': p.textTertiary, 'accent': p.accent};
      for (final MapEntry(key: role, value: ink) in inks.entries) {
        expect(contrast(ink, p.bg), greaterThanOrEqualTo(4.5), reason: '$name $role on background');
        expect(contrast(ink, p.bgDeep), greaterThanOrEqualTo(4.5), reason: '$name $role on the meadow end of the page');
        expect(contrast(ink, glass), greaterThanOrEqualTo(4.5), reason: '$name $role on glass');
        expect(contrast(ink, sheet), greaterThanOrEqualTo(4.5), reason: '$name $role on sheets');
      }
    }
  });

  test('status inks stay legible on their tinted pills', () {
    const statuses = [
      NTColors.stable, NTColors.improved, NTColors.shift, NTColors.monitor, NTColors.learning, NTColors.rose, //
      NTColors.meadow, NTColors.sun, NTColors.blossom, NTColors.sky,
    ];
    for (final MapEntry(key: name, value: p) in themes.entries) {
      final glass = Color.alphaBlend(p.glassFill, p.bg);
      for (final c in statuses) {
        final pill = Color.alphaBlend(c.withValues(alpha: 0.16), glass);
        expect(contrast(p.ink(c), pill), greaterThanOrEqualTo(4.5), reason: '$name ink for $c');
      }
    }
  });

  test('white labels are legible on buttons, banners, story blocks and tiles', () {
    for (final g in [NTColors.brandButton, for (final game in Games.all) game.gradient]) {
      final fixed = legibleGradient(g);
      expect(contrast(Colors.white, Color.lerp(fixed.first, fixed.last, 0.5)!), greaterThanOrEqualTo(4.5), reason: 'button $g');
    }
    expect(contrast(Colors.white, Color.lerp(NTColors.brandButton.first, NTColors.brandButton.last, 0.5)!), greaterThanOrEqualTo(4.5),
        reason: 'the primary button is legible as designed, without correction');
    const banners = [
      NTColors.bannerCheckIn,
      NTColors.bannerExperiment,
      NTColors.bannerScience,
      NTColors.bannerSleep,
      NTColors.bannerInsights,
      NTColors.bannerNight,
      NTColors.bannerCalm,
    ];
    for (final b in banners) {
      expect(contrast(Colors.white, b.first), greaterThanOrEqualTo(4.5), reason: 'text sits on the first stop of $b');
    }
    for (final block in [NTColors.blockSky, NTColors.blockMeadow, NTColors.blockBlossom]) {
      for (final c in block) {
        expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5), reason: 'story-block text spans every stop of $block');
      }
    }
    for (final e in CalmExercise.all) {
      for (final c in e.colors) {
        expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5), reason: '${e.title} pill');
      }
    }
    for (final game in Games.all) {
      expect(contrast(Colors.white, game.gradient.last), greaterThanOrEqualTo(4.5), reason: '${game.title} tile title sits on the deep stop');
    }
  });

  test('the sunshine block carries dark ink on both stops', () {
    for (final c in NTColors.blockSun) {
      expect(contrast(NTColors.sunInk, c), greaterThanOrEqualTo(4.5), reason: 'sun ink on $c');
    }
  });

  test('large text on the meadow sky reaches 3:1 for every sky and progress', () {
    for (final night in [false, true]) {
      for (final w in [null, ...Weather.values]) {
        for (var k = 0; k <= 10; k++) {
          final clearing = k / 10;
          final sky = MeadowPainter.skyTop(w, clearing, night: night);
          final ink = MeadowScene.inkOn(w, clearing, night: night);
          expect(contrast(ink, sky), greaterThanOrEqualTo(3), reason: 'greeting on $w sky, clearing $clearing, night $night');
        }
      }
    }
  });

  test('the measurement stage is frozen', () {
    // Tasks must look identical across sessions and app versions. These are
    // the values the tasks were validated with — do not change them.
    const task = NTPalette.task;
    expect(task.bg, const Color(0xFF0C1015));
    expect(task.bgDeep, const Color(0xFF07090D));
    expect(task.textPrimary, const Color(0xFFF5F5F7));
    expect(task.textSecondary, const Color(0xFFAEB4BE));
    expect(task.accent, const Color(0xFF64B0FF));
    expect(task.glassFill, const Color(0x12FFFFFF));
    expect(TaskType.displayFamily, 'Outfit');
    expect(TaskType.display.fontWeight, FontWeight.w700);
    expect(NTColors.emerald, const Color(0xFF34C38F));
    expect(NTColors.coral, const Color(0xFFF2928A));
    expect(NTColors.rose, const Color(0xFFEC6F86));
    expect([NTColors.stroopRed, NTColors.stroopBlue, NTColors.stroopGreen, NTColors.stroopYellow],
        const [Color(0xFFFF453A), Color(0xFF0A84FF), Color(0xFF30D158), Color(0xFFFFD60A)]);
    const stages = {
      GameId.tapTempo: [Color(0xFF62C6F5), Color(0xFF2F6FD6)],
      GameId.pathTilt: [Color(0xFF64DDC4), Color(0xFF1B7A80)],
      GameId.keyRhythm: [Color(0xFF8CC0F7), Color(0xFF2F62C4)],
      GameId.sequenceRecall: [Color(0xFFFFC48A), Color(0xFFC2553A)],
      GameId.symbolSprint: [Color(0xFFFFA3BC), Color(0xFFB9436A)],
      GameId.colorClash: [Color(0xFFFFB592), Color(0xFFB0506A)],
    };
    for (final MapEntry(key: id, value: colors) in stages.entries) {
      expect(Games.of(id).stage, colors, reason: '${Games.of(id).title} stage colours');
    }
  });
}
