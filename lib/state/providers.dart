import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/dates.dart';
import '../data/models/game_session.dart';
import '../data/models/mood_entry.dart';
import '../data/models/sleep_entry.dart';
import '../data/models/user_profile.dart';
import '../data/services/auth_service.dart';
import '../data/services/baseline_engine.dart';
import '../data/services/data_repository.dart';
import '../data/services/rituals.dart';

class AppConfig {
  const AppConfig({required this.firebaseReady, this.firebaseError, this.web = kIsWeb});

  final bool firebaseReady;
  final String? firebaseError;

  /// Running in a browser: a website opening (landing page, no splash)
  /// instead of the app's splash and onboarding carousel.
  final bool web;

  bool get preview => !firebaseReady;
}

// Infrastructure — overridden in main().
final appConfigProvider = Provider<AppConfig>((ref) => throw UnimplementedError('Override in main()'));
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('Override in main()'));
final authServiceProvider = Provider<AuthService>((ref) => throw UnimplementedError('Override in main()'));
final repositoryProvider = Provider<DataRepository>((ref) => throw UnimplementedError('Override in main()'));

// Identity
final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authServiceProvider).authStateChanges());
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

/// Only the uid, so data streams are not re-subscribed when the user object
/// refreshes (e.g. after email verification).
final uidProvider = Provider<String?>((ref) => ref.watch(authStateProvider.select((s) => s.value?.uid)));

// Data streams
final profileProvider = StreamProvider<UserProfile?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(repositoryProvider).watchProfile(uid);
});

final sessionsProvider = StreamProvider<List<GameSession>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(repositoryProvider).watchSessions(uid);
});

final sleepProvider = StreamProvider<List<SleepEntry>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(repositoryProvider).watchSleep(uid);
});

final moodsProvider = StreamProvider<List<MoodEntry>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(repositoryProvider).watchMoods(uid);
});

/// Today's inner-weather check-in, if there is one.
final todayMoodProvider = Provider<MoodEntry?>((ref) {
  final now = DateTime.now();
  return (ref.watch(moodsProvider).value ?? const <MoodEntry>[]).where((m) => Dates.sameDay(m.at, now)).firstOrNull;
});

final dataReadyProvider = Provider<bool>(
  (ref) => ref.watch(sessionsProvider).hasValue && ref.watch(sleepProvider).hasValue,
);

/// The personal-baseline analysis, recomputed whenever data changes.
final reportProvider = Provider<BaselineReport>((ref) {
  final sessions = ref.watch(sessionsProvider).value ?? const <GameSession>[];
  final sleep = ref.watch(sleepProvider).value ?? const <SleepEntry>[];
  return BaselineEngine.compute(sessions: sessions, sleep: sleep, now: DateTime.now());
});

/// Today's three: check in, tasks, sleep.
final ritualsProvider = Provider<DailyRituals>(
  (ref) => DailyRituals.of(ref.watch(reportProvider), ref.watch(todayMoodProvider)),
);

/// The week in bold numbers (Insights → Your week).
final weekStoryProvider = Provider<WeekStory>((ref) => WeekStory.compute(
      sessions: ref.watch(sessionsProvider).value ?? const [],
      sleep: ref.watch(sleepProvider).value ?? const [],
      moods: ref.watch(moodsProvider).value ?? const [],
      report: ref.watch(reportProvider),
      now: DateTime.now(),
    ));

/// A finished breathing or grounding exercise. Kept on this device only —
/// it is self-care, not research data.
class CalmSession {
  const CalmSession({required this.at, required this.exercise, required this.seconds});

  final DateTime at;
  final String exercise;
  final int seconds;

  Map<String, Object> toJson() => {'at': at.toIso8601String(), 'exercise': exercise, 'seconds': seconds};

  static CalmSession? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse('${j['at']}');
    final seconds = j['seconds'];
    if (at == null || seconds is! int) return null;
    return CalmSession(at: at, exercise: '${j['exercise']}', seconds: seconds);
  }
}

class CalmLog extends Notifier<List<CalmSession>> {
  static const _key = 'calmLog';
  static const _keep = 200;

  @override
  List<CalmSession> build() {
    final raw = ref.watch(prefsProvider).getString(_key);
    if (raw == null) return const [];
    try {
      return [for (final j in jsonDecode(raw) as List) ?CalmSession.fromJson(j)];
    } catch (_) {
      return const [];
    }
  }

  void add(CalmSession session) {
    final next = [...state, session];
    state = next.length > _keep ? next.sublist(next.length - _keep) : next;
    ref.read(prefsProvider).setString(_key, jsonEncode([for (final s in state) s.toJson()]));
  }

  /// Calm minutes in the last seven days.
  int minutesThisWeek(DateTime now) {
    final secs = state.where((s) => Dates.daysBetween(s.at, now) < 7).fold<int>(0, (n, s) => n + s.seconds);
    return (secs / 60).round();
  }
}

final calmLogProvider = NotifierProvider<CalmLog, List<CalmSession>>(CalmLog.new);

// Settings (persisted on device)
class AppSettings {
  const AppSettings({required this.themeMode, required this.haptics, required this.onboardingSeen});

  final ThemeMode themeMode;
  final bool haptics;
  final bool onboardingSeen;

  AppSettings copyWith({ThemeMode? themeMode, bool? haptics, bool? onboardingSeen}) => AppSettings(
        themeMode: themeMode ?? this.themeMode,
        haptics: haptics ?? this.haptics,
        onboardingSeen: onboardingSeen ?? this.onboardingSeen,
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  AppSettings build() {
    final prefs = ref.watch(prefsProvider);
    final mode = prefs.getString('themeMode');
    return AppSettings(
      themeMode: ThemeMode.values.where((m) => m.name == mode).firstOrNull ?? ThemeMode.system,
      haptics: prefs.getBool('haptics') ?? true,
      onboardingSeen: prefs.getBool('onboardingSeen') ?? false,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _prefs.setString('themeMode', mode.name);
  }

  void setHaptics(bool on) {
    state = state.copyWith(haptics: on);
    _prefs.setBool('haptics', on);
  }

  void completeOnboarding() {
    state = state.copyWith(onboardingSeen: true);
    _prefs.setBool('onboardingSeen', true);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// UI state
class NavIndex extends Notifier<int> {
  @override
  int build() => 0;

  void go(int index) => state = index;
}

final navIndexProvider = NotifierProvider<NavIndex, int>(NavIndex.new);

class SplashGate extends Notifier<bool> {
  @override
  bool build() => false;

  void finish() => state = true;
}

final splashDoneProvider = NotifierProvider<SplashGate, bool>(SplashGate.new);

/// Write operations, scoped to the signed-in user.
class NeuroActions {
  NeuroActions(this._ref);

  final Ref _ref;

  DataRepository get _repo => _ref.read(repositoryProvider);
  String get _uid {
    final uid = _ref.read(uidProvider);
    if (uid == null) throw StateError('Not signed in');
    return uid;
  }

  String newId() => _repo.newId();
  Future<void> saveSession(GameSession session) => _repo.addSession(_uid, session);
  Future<void> saveSleep(SleepEntry entry) => _repo.saveSleep(_uid, entry);
  Future<void> deleteSleep(String id) => _repo.deleteSleep(_uid, id);
  Future<void> saveMood(MoodEntry entry) => _repo.saveMood(_uid, entry);
  Future<void> saveProfile(UserProfile profile) => _repo.saveProfile(profile);
  Future<void> deleteAllData() => _repo.deleteAllData(_uid);
}

final actionsProvider = Provider<NeuroActions>(NeuroActions.new);
