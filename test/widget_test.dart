// Layout smoke tests: one codebase, two experiences — the app on phones and
// a website on wide screens and in browsers.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/app.dart';
import 'package:neurotrack/core/widgets/capsule_nav_bar.dart';
import 'package:neurotrack/data/models/user_profile.dart';
import 'package:neurotrack/data/services/auth_service.dart';
import 'package:neurotrack/data/services/data_repository.dart';
import 'package:neurotrack/data/services/demo_seed.dart';
import 'package:neurotrack/features/auth/verify_email_screen.dart';
import 'package:neurotrack/features/auth/welcome_screen.dart';
import 'package:neurotrack/features/shell/main_shell.dart';
import 'package:neurotrack/features/shell/web_chrome.dart';
import 'package:neurotrack/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fonts.dart';

const _user = AppUser(uid: 'u1', email: 'volunteer@example.com', displayName: 'Asha Rao', providers: ['password']);

Future<void> _pumpApp(WidgetTester tester, {required Size size, bool signedIn = true, bool web = false, AppUser user = _user}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'onboardingSeen': true, 'themeMode': 'light'});
  final prefs = await SharedPreferences.getInstance();
  final demo = DemoSeed.generate(DateTime.now());
  final repo = LocalDataRepository(sessions: demo.sessions, sleep: demo.sleep, moods: demo.moods);
  await repo.saveProfile(const UserProfile(uid: 'u1', name: 'Asha Rao', consentScreening: true, complete: true));
  final container = ProviderContainer(overrides: [
    appConfigProvider.overrideWithValue(AppConfig(firebaseReady: false, web: web)),
    prefsProvider.overrideWithValue(prefs),
    authServiceProvider.overrideWithValue(PreviewAuthService(signedIn: signedIn ? user : null)),
    repositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);
  container.read(splashDoneProvider.notifier).finish();
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const NeuroTrackApp()));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('phones get the floating capsule tab bar', (tester) async {
    await _pumpApp(tester, size: const Size(393, 852));
    expect(find.byType(CapsuleNavBar), findsOneWidget);
    expect(find.byType(WebTopBar), findsNothing);
    expect(find.text('Today'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('wide screens get the website top bar', (tester) async {
    await _pumpApp(tester, size: const Size(1440, 900));
    expect(find.byType(WebTopBar), findsOneWidget);
    final capsule = tester.widget<CapsuleNavBar>(find.byType(CapsuleNavBar));
    expect(capsule.inline, isTrue, reason: 'the capsule lives inside the top bar on the website');
    await _unmount(tester);
  });

  testWidgets('browsers open on the sign-in page when signed out', (tester) async {
    await _pumpApp(tester, size: const Size(1440, 900), signedIn: false, web: true);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('an unverified email account must verify before entering the app', (tester) async {
    const unverified = AppUser(uid: 'u1', email: 'volunteer@example.com', displayName: 'Asha Rao', emailVerified: false, providers: ['password']);
    await _pumpApp(tester, size: const Size(393, 852), user: unverified);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing, reason: 'nothing past verification is reachable');
    expect(find.text('volunteer@example.com'), findsOneWidget);

    await tester.ensureVisible(find.text('I’ve verified'));
    await tester.tap(find.text('I’ve verified'));
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('leaving the verify page signs out', (tester) async {
    const unverified = AppUser(uid: 'u1', email: 'volunteer@example.com', emailVerified: false, providers: ['password']);
    await _pumpApp(tester, size: const Size(393, 852), user: unverified);
    await tester.ensureVisible(find.text('Use a different account'));
    await tester.tap(find.text('Use a different account'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await _unmount(tester);
  });
}
