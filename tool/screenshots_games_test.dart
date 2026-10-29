// Renders onboarding pages, the splash and each task mid-play.
// Run: flutter test tool/screenshots_games_test.dart → build/screenshots/*.png
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/app.dart';
import 'package:neurotrack/features/games/color_clash_game.dart';
import 'package:neurotrack/features/games/game_kit.dart';
import 'package:neurotrack/features/games/key_rhythm_game.dart';
import 'package:neurotrack/features/games/path_tilt_game.dart';
import 'package:neurotrack/features/games/sequence_recall_game.dart';
import 'package:neurotrack/features/games/symbol_sprint_game.dart';
import 'package:neurotrack/features/games/tap_tempo_game.dart';
import 'package:neurotrack/features/sleep/bedside_mode_screen.dart';

import 'shots.dart' as base;

/// Simulates a device without a motion sensor (tasks fall back to touch).
void _mockSensors() {
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/sensors/method'), (_) async => null);
  messenger.setMockStreamHandler(
    const EventChannel('dev.fluttercommunity.plus/sensors/accelerometer'),
    MockStreamHandler.inline(onListen: (_, _) {}),
  );
  messenger.setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/wakelock_plus'), (_) async => null);
}

void main() {
  setUpAll(() async {
    await base.loadFonts();
    _mockSensors();
  });

  testWidgets('splash + onboarding', (tester) async {
    await base.pumpApp(tester, base.Env(signedIn: false, onboardingSeen: false, splash: true), settleFirst: false);
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await base.shot(tester, '5_splash');
    await tester.pump(const Duration(seconds: 3));
    await base.settle(tester);
    for (var page = 2; page <= 4; page++) {
      await tester.drag(find.byType(PageView), const Offset(-380, 0));
      await base.settle(tester, 10);
      await base.shot(tester, '5_onboarding_$page');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('games', (tester) async {
    await base.pumpApp(tester, base.Env(signedIn: true, onboardingSeen: true));
    final nav = rootNavigatorKey.currentState!;

    Future<void> play(Widget game, String name, {int playFrames = 6, Future<void> Function()? during}) async {
      nav.push(gameRoute(game));
      await base.settle(tester, 8);
      await base.shot(tester, '6_${name}_ready');
      for (final label in ['I’m ready', 'Start typing']) {
        final button = find.text(label).hitTestable();
        if (button.evaluate().isNotEmpty) await tester.tap(button.first);
      }
      for (var i = 0; i < 26; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (during != null) await during();
      for (var i = 0; i < playFrames; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await base.shot(tester, '6_$name');
      nav.pop();
      await base.settle(tester, 4);
    }

    await play(const TapTempoGame(), 'tap_tempo', during: () async {
      for (var i = 0; i < 9; i++) {
        await tester.tapAt(const Offset(393 / 2 - 90, 852 - 34 - 140));
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(const Offset(393 / 2 + 90, 852 - 34 - 140));
        await tester.pump(const Duration(milliseconds: 60));
      }
    });
    await play(const SequenceRecallGame(), 'sequence', playFrames: 12);
    await play(const SymbolSprintGame(), 'symbol_sprint', playFrames: 9);
    await play(const ColorClashGame(), 'colour_clash', playFrames: 6);
    await play(const PathTiltGame(), 'path_tilt', playFrames: 30);
    await play(const KeyRhythmGame(), 'key_rhythm', during: () async {
      for (final ch in 'the r'.split('')) {
        final key = ch == ' ' ? 'space' : ch;
        await tester.tap(find.text(key).last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 80));
      }
    });

    nav.push(CupertinoPageRoute(builder: (_) => const BedsideModeScreen()));
    await base.settle(tester, 12);
    await base.shot(tester, '6_bedside');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
