// Renders key phone screens to PNG for design review (demo data).
// Run: flutter test tool/screenshots_test.dart  → build/screenshots/*.png
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/app.dart';
import 'package:neurotrack/data/models/domain.dart';
import 'package:neurotrack/data/models/game_info.dart';
import 'package:neurotrack/data/models/game_session.dart';
import 'package:neurotrack/features/auth/sign_in_screen.dart';
import 'package:neurotrack/features/calm/breathe_screen.dart';
import 'package:neurotrack/features/calm/breathing.dart';
import 'package:neurotrack/features/calm/grounding_screen.dart';
import 'package:neurotrack/features/games/game_intro_screen.dart';
import 'package:neurotrack/features/games/game_result_screen.dart';
import 'package:neurotrack/features/insights/domain_detail_screen.dart';
import 'package:neurotrack/features/insights/experiment_screen.dart';
import 'package:neurotrack/features/mood/mood_check_in_sheet.dart';
import 'package:neurotrack/features/profile/about_screen.dart';
import 'package:neurotrack/features/sleep/sleep_log_sheet.dart';
import 'package:neurotrack/state/providers.dart';

import 'shots.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('tabs', (tester) async {
    final c = await pumpApp(tester, Env(signedIn: true, onboardingSeen: true));
    for (final (i, name) in [(0, 'home'), (1, 'play'), (2, 'sleep'), (3, 'insights'), (4, 'profile')]) {
      c.read(navIndexProvider.notifier).go(i);
      await settle(tester, 16);
      await shot(tester, '1_$name');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home scrolled + light', (tester) async {
    final c = await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, dark: false));
    await shot(tester, '2_home_light');
    for (final (i, name) in [(1, 'play'), (2, 'sleep'), (3, 'insights'), (4, 'profile')]) {
      c.read(navIndexProvider.notifier).go(i);
      await settle(tester, 16);
      await shot(tester, '2_${name}_light');
    }
    c.read(navIndexProvider.notifier).go(0);
    await settle(tester, 16);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
    await settle(tester);
    await shot(tester, '2_home_light_scrolled');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('capsule over content', (tester) async {
    // Light only for now; add true back along with dark mode.
    for (final dark in [false]) {
      final c = await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, dark: dark));
      c.read(navIndexProvider.notifier).go(1);
      await settle(tester, 16);
      await tester.drag(find.byType(CustomScrollView).at(1), const Offset(0, -330));
      await settle(tester);
      await shot(tester, '2_capsule_${dark ? 'dark' : 'light'}');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('entry flow', (tester) async {
    await pumpApp(tester, Env(signedIn: false, onboardingSeen: false, splash: true), settleFirst: false);
    for (var i = 0; i < 18; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await shot(tester, '3_splash');
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    await shot(tester, '3_welcome');
    rootNavigatorKey.currentState!.push(CupertinoPageRoute(builder: (_) => const SignInScreen()));
    await settle(tester);
    await shot(tester, '3_sign_in');
    await tester.pumpWidget(const SizedBox());

    await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, emailVerified: false));
    await shot(tester, '3_verify_email');
    await tester.pumpWidget(const SizedBox());

    await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, profileComplete: false));
    await shot(tester, '3_setup');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('details', (tester) async {
    await pumpApp(tester, Env(signedIn: true, onboardingSeen: true));
    final nav = rootNavigatorKey.currentState!;
    Future<void> open(Widget page, String name) async {
      nav.push(CupertinoPageRoute(builder: (_) => page));
      await settle(tester, 14);
      await shot(tester, name);
      nav.pop();
      await settle(tester, 6);
    }

    await open(GameIntroScreen(game: Games.tapTempo), '4_intro_tap');
    await open(const DomainDetailScreen(domain: Domain.movement), '4_domain_movement');
    await open(const ExperimentScreen(), '4_experiment');
    await open(const AboutScreen(), '4_about');
    await open(
      GameResultScreen(
        session: GameSession(
          id: 'x',
          game: GameId.symbolSprint,
          startedAt: DateTime.now(),
          duration: const Duration(seconds: 58),
          features: const {'ss_rt_ms': 371, 'ss_rt_cv': 16.2, 'ss_commission': 10},
        ),
      ),
      '4_result',
    );
    showSleepLogSheet(rootNavigatorKey.currentContext!);
    await settle(tester, 14);
    await shot(tester, '4_sleep_sheet');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('companion features', (tester) async {
    // Light only for now; add true back along with dark mode.
    for (final dark in [false]) {
      final mode = dark ? 'dark' : 'light';
      final c = await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, dark: dark));
      final nav = rootNavigatorKey.currentState!;

      showMoodCheckIn(rootNavigatorKey.currentContext!);
      await settle(tester, 14);
      await shot(tester, '5_mood_$mode');
      await tester.tap(find.text('Rainy'));
      await settle(tester, 10);
      await tester.drag(find.text('Energy'), const Offset(0, -620));
      await settle(tester, 10);
      await shot(tester, '5_mood_heavy_$mode');
      nav.pop();
      await settle(tester, 8);

      nav.push(CupertinoPageRoute(builder: (_) => const BreatheScreen(pattern: BreathPattern.sigh)));
      await settle(tester, 12);
      await shot(tester, '5_breathe_ready_$mode');
      await tester.tap(find.text('Begin'));
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot(tester, '5_breathe_in_$mode');
      await tester.tap(find.text('Finish'));
      await settle(tester, 8);
      nav.pop();
      await settle(tester, 8);

      nav.push(CupertinoPageRoute(builder: (_) => const GroundingScreen()));
      await settle(tester, 12);
      await tester.tap(find.byType(AnimatedContainer).first);
      await tester.tap(find.byType(AnimatedContainer).at(1));
      await settle(tester, 6);
      await shot(tester, '5_grounding_$mode');
      nav.pop();
      await settle(tester, 8);

      c.read(navIndexProvider.notifier).go(3);
      await settle(tester, 16);
      await shot(tester, '5_insights_week_$mode');
      c.read(navIndexProvider.notifier).go(1);
      await settle(tester, 16);
      await tester.drag(find.byType(CustomScrollView).at(1), const Offset(0, -900));
      await settle(tester);
      await shot(tester, '5_play_calm_$mode');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
