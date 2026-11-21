// Shared helpers for the design-review screenshot suites.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/app.dart';
import 'package:neurotrack/data/models/user_profile.dart';
import 'package:neurotrack/data/services/auth_service.dart';
import 'package:neurotrack/data/services/data_repository.dart';
import 'package:neurotrack/data/services/demo_seed.dart';
import 'package:neurotrack/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

final boundaryKey = GlobalKey();
final _home = Platform.environment['HOME']!;

Future<void> loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  const weights = ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'];
  await family('Inter', [for (final w in weights) 'assets/fonts/Inter-$w.ttf']);
  await family('Outfit', [for (final w in weights) 'assets/fonts/Outfit-$w.ttf']);
  await family('Nunito', [for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) 'assets/fonts/Nunito-$w.ttf']);
  final icons = Directory('$_home/.pub-cache/hosted/pub.dev').listSync().whereType<Directory>().firstWhere((d) => d.path.contains('cupertino_icons-'));
  await family('packages/cupertino_icons/CupertinoIcons', ['${icons.path}/assets/CupertinoIcons.ttf']);
  // System fallback for Indic scripts on macOS.
  for (final f in ['/System/Library/Fonts/Supplemental/Arial Unicode.ttf']) {
    if (File(f).existsSync()) await family('Arial Unicode MS', [f]);
  }
}

Future<void> shot(WidgetTester tester, String name, {double pixelRatio = 1.5}) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/screenshots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

const phone = Size(393, 852);
const desktop = Size(1440, 900);

class Env {
  Env({
    required this.signedIn,
    required this.onboardingSeen,
    this.profileComplete = true,
    this.dark = false,
    this.splash = false,
    this.size = phone,
    this.web = false,
    this.emailVerified = true,
  });
  final bool signedIn;
  final bool onboardingSeen;
  final bool profileComplete;
  /// Only the saved preference: the app is light only for now (app.dart).
  final bool dark;
  final bool splash;
  final Size size;
  final bool web;

  /// false: a new email-and-password account that hasn't opened its link.
  final bool emailVerified;
}

Future<ProviderContainer> pumpApp(WidgetTester tester, Env env, {bool settleFirst = true}) async {
  final isPhone = env.size == phone;
  tester.view.physicalSize = env.size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = isPhone ? const FakeViewPadding(top: 59 * 3, bottom: 34 * 3) : FakeViewPadding.zero;
  tester.view.viewPadding = isPhone ? const FakeViewPadding(top: 59 * 3, bottom: 34 * 3) : FakeViewPadding.zero;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'onboardingSeen': env.onboardingSeen, 'themeMode': env.dark ? 'dark' : 'light'});
  final prefs = await SharedPreferences.getInstance();
  final now = DateTime.now();
  final demo = DemoSeed.generate(now);
  final repo = LocalDataRepository(sessions: demo.sessions, sleep: demo.sleep, moods: demo.moods);
  final user = env.emailVerified
      ? const AppUser(uid: 'preview', email: 'tvesha@example.com', displayName: 'Tvesha Sharma', providers: ['google.com'])
      : const AppUser(uid: 'preview', email: 'tvesha@example.com', displayName: 'Tvesha Sharma', emailVerified: false, providers: ['password']);
  await repo.saveProfile(UserProfile(
    uid: 'preview',
    name: 'Tvesha Sharma',
    email: user.email,
    ageRange: '18–29',
    handedness: 'Right',
    stroopLanguage: 'en',
    consentScreening: true,
    consentResearch: true,
    complete: env.profileComplete,
  ));
  final container = ProviderContainer(overrides: [
    appConfigProvider.overrideWithValue(AppConfig(firebaseReady: true, web: env.web)),
    prefsProvider.overrideWithValue(prefs),
    authServiceProvider.overrideWithValue(PreviewAuthService(signedIn: env.signedIn ? user : null)),
    repositoryProvider.overrideWithValue(repo),
  ]);
  if (!env.splash) container.read(splashDoneProvider.notifier).finish();
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: boundaryKey, child: const NeuroTrackApp()),
  ));
  if (settleFirst) await settle(tester);
  return container;
}
