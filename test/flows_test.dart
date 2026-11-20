import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/theme/app_theme.dart';
import 'package:neurotrack/core/theme/palette.dart';
import 'package:neurotrack/core/utils/dates.dart';
import 'package:neurotrack/data/models/mood_entry.dart';
import 'package:neurotrack/data/models/sleep_entry.dart';
import 'package:neurotrack/data/models/user_profile.dart';
import 'package:neurotrack/data/services/auth_service.dart';
import 'package:neurotrack/data/services/data_repository.dart';
import 'package:neurotrack/features/games/key_rhythm_game.dart';
import 'package:neurotrack/features/mood/mood_check_in_sheet.dart';
import 'package:neurotrack/features/sleep/sleep_log_sheet.dart';
import 'package:neurotrack/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LocalDataRepository> _pump(WidgetTester tester, Widget home, {List<SleepEntry> sleep = const []}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repo = LocalDataRepository(sleep: sleep);
  final container = ProviderContainer(overrides: [
    appConfigProvider.overrideWithValue(const AppConfig(firebaseReady: false)),
    prefsProvider.overrideWithValue(prefs),
    authServiceProvider.overrideWithValue(PreviewAuthService(signedIn: const AppUser(uid: 'u1'))),
    repositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);
  // The app's RootGate keeps the signed-in user alive; mirror that here.
  container.listen(uidProvider, (_, _) {});
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: buildNeuroTheme(NTPalette.dark), home: Scaffold(body: home)),
  ));
  await tester.pump();
  expect(container.read(uidProvider), 'u1');
  return repo;
}

Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('editing an old night keeps its original date', (tester) async {
    final now = DateTime.now();
    final wake = DateTime(now.year, now.month, now.day - 10, 6, 45);
    final night = SleepEntry(
      bedtime: DateTime(wake.year, wake.month, wake.day - 1, 23, 20),
      wakeTime: wake,
      awakenings: 2,
      restlessness: 3,
      quality: 4,
    );
    final repo = await _pump(tester, Builder(builder: (context) {
      return Center(
        child: TextButton(onPressed: () => showSleepLogSheet(context, initial: night), child: const Text('open')),
      );
    }), sleep: [night]);

    List<SleepEntry> saved = const [];
    final sub = repo.watchSleep('u1').listen((v) => saved = v);
    addTearDown(sub.cancel);

    await tester.tap(find.text('open'));
    await _frames(tester);
    await tester.tap(find.text('Save'));
    await _frames(tester, 40);

    expect(find.text('Save'), findsNothing, reason: 'sheet closes after a successful save');
    expect(saved, hasLength(1));
    expect(saved.single.id, Dates.key(wake), reason: 'the night must not move to another date');
    expect(saved.single.bedtime, night.bedtime);
  });

  testWidgets('Key Rhythm advances one phrase even with a fast extra key', (tester) async {
    await _pump(tester, const KeyRhythmGame());
    await tester.tap(find.text('Start typing'));
    await tester.pump();

    String phrase() => tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.textSpan?.toPlainText() ?? '')
        .firstWhere((s) => s.contains(' ') && s.length > 20);
    Future<void> press(String ch) => tester.tap(find.text(ch == ' ' ? 'space' : ch).last);

    final first = phrase();
    for (final ch in first.split('')) {
      await press(ch);
    }
    await press('a'); // lands inside the 250 ms phrase transition
    await _frames(tester, 4);

    expect(tester.takeException(), isNull);
    final second = phrase();
    expect(second, isNot(first));
    for (final ch in second.split('')) {
      await press(ch);
    }
    await _frames(tester, 4);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await _frames(tester, 20);
  });

  testWidgets('checking in saves today’s inner weather', (tester) async {
    final repo = await _pump(tester, Builder(builder: (context) {
      return Center(child: TextButton(onPressed: () => showMoodCheckIn(context), child: const Text('open')));
    }));
    List<MoodEntry> saved = const [];
    final sub = repo.watchMoods('u1').listen((v) => saved = v);
    addTearDown(sub.cancel);

    await tester.tap(find.text('open'));
    await _frames(tester);
    expect(find.text('How’s your inner weather?'), findsOneWidget);

    await tester.tap(find.text('Sunny'));
    await _frames(tester, 4);
    expect(find.text('Bright and light'), findsOneWidget, reason: 'the feeling follows the chosen sky');

    await tester.ensureVisible(find.text('Caffeine'));
    await tester.tap(find.text('Caffeine'));
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Chai on the balcony');
    await tester.ensureVisible(find.text('Check in'));
    await _frames(tester, 4);
    await tester.tap(find.text('Check in'));
    await _frames(tester, 30);

    expect(find.text('Check in'), findsNothing, reason: 'the sheet closes after saving');
    expect(saved, hasLength(1));
    final entry = saved.single;
    expect(entry.id, Dates.key(DateTime.now()));
    expect(entry.weather, Weather.sunny);
    expect(entry.tags, [DayTag.caffeine.key]);
    expect(entry.goodThing, 'Chai on the balcony');
    await tester.pumpWidget(const SizedBox());
    await _frames(tester, 10);
  });
}
