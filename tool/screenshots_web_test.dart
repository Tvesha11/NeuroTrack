// Renders the website (desktop browser) layout to PNG for design review.
// Run: flutter test tool/screenshots_web_test.dart  → build/screenshots/web_*.png
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/app.dart';
import 'package:neurotrack/data/models/domain.dart';
import 'package:neurotrack/data/models/game_info.dart';
import 'package:neurotrack/features/auth/sign_up_screen.dart';
import 'package:neurotrack/features/games/game_intro_screen.dart';
import 'package:neurotrack/features/insights/domain_detail_screen.dart';
import 'package:neurotrack/state/providers.dart';

import 'shots.dart';

void main() {
  setUpAll(loadFonts);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    testWidgets('website tabs $mode', (tester) async {
      final c = await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, size: desktop, web: true, dark: dark));
      for (final (i, name) in [(0, 'home'), (1, 'play'), (2, 'sleep'), (3, 'insights'), (4, 'profile')]) {
        c.read(navIndexProvider.notifier).go(i);
        await settle(tester, 16);
        await shot(tester, 'web_${mode}_$name', pixelRatio: 1);
      }
      c.read(navIndexProvider.notifier).go(0);
      await settle(tester, 16);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -760));
      await settle(tester);
      await shot(tester, 'web_${mode}_home_scrolled', pixelRatio: 1);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -3000));
      await settle(tester);
      await shot(tester, 'web_${mode}_home_footer', pixelRatio: 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('landing $mode', (tester) async {
      await pumpApp(tester, Env(signedIn: false, onboardingSeen: true, size: desktop, web: true, dark: dark));
      await settle(tester, 10);
      await shot(tester, 'web_${mode}_landing_0', pixelRatio: 1);
      for (var i = 1; i <= 6; i++) {
        await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -820));
        await settle(tester, 10);
        await shot(tester, 'web_${mode}_landing_$i', pixelRatio: 1);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('website details', (tester) async {
    await pumpApp(tester, Env(signedIn: true, onboardingSeen: true, size: desktop, web: true, dark: false));
    final nav = rootNavigatorKey.currentState!;
    Future<void> open(Widget page, String name) async {
      nav.push(CupertinoPageRoute(builder: (_) => page));
      await settle(tester, 14);
      await shot(tester, name, pixelRatio: 1);
      nav.pop();
      await settle(tester, 6);
    }

    await open(const DomainDetailScreen(domain: Domain.movement), 'web_detail_domain');
    await open(GameIntroScreen(game: Games.sequenceRecall), 'web_detail_intro');
    await tester.pumpWidget(const SizedBox());

    await pumpApp(tester, Env(signedIn: false, onboardingSeen: true, size: desktop, web: true, dark: false));
    rootNavigatorKey.currentState!.push(CupertinoPageRoute(builder: (_) => const SignUpScreen()));
    await settle(tester, 14);
    await shot(tester, 'web_sign_up', pixelRatio: 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('mobile browser landing', (tester) async {
    await pumpApp(tester, Env(signedIn: false, onboardingSeen: true, web: true, dark: false));
    await settle(tester, 10);
    await shot(tester, 'web_mobile_landing_0');
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -700));
    await settle(tester, 10);
    await shot(tester, 'web_mobile_landing_1');
    await tester.pumpWidget(const SizedBox());
  });
}
