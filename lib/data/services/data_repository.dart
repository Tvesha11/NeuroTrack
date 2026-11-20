import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/game_session.dart';
import '../models/mood_entry.dart';
import '../models/sleep_entry.dart';
import '../models/user_profile.dart';

/// Persistence boundary. Firestore in production, memory in Preview mode.
///
/// Firestore layout:
///   users/{uid}                      profile + consent
///   users/{uid}/sessions/{id}        one document per completed task
///   users/{uid}/sleep/{yyyy-MM-dd}   one document per night (wake date)
///   users/{uid}/moods/{yyyy-MM-dd}   one inner-weather check-in per day
abstract class DataRepository {
  Stream<UserProfile?> watchProfile(String uid);
  Future<void> saveProfile(UserProfile profile);
  Stream<List<GameSession>> watchSessions(String uid);
  Future<void> addSession(String uid, GameSession session);
  Stream<List<SleepEntry>> watchSleep(String uid);
  Future<void> saveSleep(String uid, SleepEntry entry);
  Future<void> deleteSleep(String uid, String id);
  Stream<List<MoodEntry>> watchMoods(String uid);
  Future<void> saveMood(String uid, MoodEntry entry);
  Future<void> deleteAllData(String uid);
  String newId();
}

class FirestoreDataRepository implements DataRepository {
  FirestoreDataRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Writes resolve only once the server acknowledges them. Offline, the
  /// local cache already holds the data, so the UI stops waiting after this.
  static const _ackTimeout = Duration(seconds: 4);

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection('users').doc(uid);

  static Object? _plain(Object? v) => switch (v) {
        Timestamp t => t.toDate(),
        Map m => {for (final e in m.entries) e.key.toString(): _plain(e.value)},
        List l => [for (final x in l) _plain(x)],
        _ => v,
      };

  static Map<String, Object?> _doc(Map<String, dynamic> data) => _plain(data)! as Map<String, Object?>;

  Future<void> _write(Future<void> op) => op.timeout(_ackTimeout, onTimeout: () {});

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _user(uid).snapshots().map((s) => s.exists ? UserProfile.fromMap(uid, _doc(s.data()!)) : null);

  @override
  Future<void> saveProfile(UserProfile profile) {
    final data = profile.toMap()..removeWhere((_, v) => v == null);
    return _write(_user(profile.uid).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
      if (profile.createdAt == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true)));
  }

  @override
  Stream<List<GameSession>> watchSessions(String uid) => _user(uid)
      .collection('sessions')
      .orderBy('startedAt', descending: true)
      .limit(2000)
      .snapshots()
      .map((q) => [
            for (final d in q.docs) ?GameSession.fromMap(d.id, _doc(d.data())),
          ]);

  @override
  Future<void> addSession(String uid, GameSession session) => _write(
        _user(uid).collection('sessions').doc(session.id).set({
          ...session.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'platform': defaultTargetPlatform.name,
          'appVersion': '1.0.0',
        }),
      );

  @override
  Stream<List<SleepEntry>> watchSleep(String uid) => _user(uid)
      .collection('sleep')
      .orderBy('wakeTime', descending: true)
      .limit(400)
      .snapshots()
      .map((q) => [for (final d in q.docs) ?SleepEntry.fromMap(_doc(d.data()))]);

  @override
  Future<void> saveSleep(String uid, SleepEntry entry) => _write(
        _user(uid).collection('sleep').doc(entry.id).set({...entry.toMap(), 'updatedAt': FieldValue.serverTimestamp()}),
      );

  @override
  Future<void> deleteSleep(String uid, String id) => _write(_user(uid).collection('sleep').doc(id).delete());

  @override
  Stream<List<MoodEntry>> watchMoods(String uid) => _user(uid)
      .collection('moods')
      .orderBy('at', descending: true)
      .limit(400)
      .snapshots()
      .map((q) => [for (final d in q.docs) ?MoodEntry.fromMap(_doc(d.data()))]);

  @override
  Future<void> saveMood(String uid, MoodEntry entry) {
    final data = entry.toMap()..removeWhere((_, v) => v == null);
    return _write(_user(uid).collection('moods').doc(entry.id).set({...data, 'updatedAt': FieldValue.serverTimestamp()}));
  }

  @override
  Future<void> deleteAllData(String uid) async {
    for (final name in ['sessions', 'sleep', 'moods']) {
      while (true) {
        final page = await _user(uid).collection(name).limit(400).get();
        if (page.docs.isEmpty) break;
        final batch = _db.batch();
        for (final d in page.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _user(uid).delete();
  }

  @override
  String newId() => _db.collection('users').doc().id;
}

/// Memory-backed repository for Preview mode.
class LocalDataRepository implements DataRepository {
  LocalDataRepository({
    List<GameSession> sessions = const [],
    List<SleepEntry> sleep = const [],
    List<MoodEntry> moods = const [],
  })  : _sessions = [...sessions],
        _sleep = {for (final s in sleep) s.id: s},
        _moods = {for (final m in moods) m.id: m};

  final List<GameSession> _sessions;
  final Map<String, SleepEntry> _sleep;
  final Map<String, MoodEntry> _moods;
  UserProfile? _profile;
  final _changes = StreamController<void>.broadcast();
  var _counter = 0;

  Stream<T> _watch<T>(T Function() read) => Stream.multi((c) {
        c.add(read());
        final sub = _changes.stream.listen((_) => c.add(read()));
        c.onCancel = sub.cancel;
      });

  @override
  Stream<UserProfile?> watchProfile(String uid) => _watch(() => _profile);

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    _changes.add(null);
  }

  @override
  Stream<List<GameSession>> watchSessions(String uid) =>
      _watch(() => [..._sessions]..sort((a, b) => b.startedAt.compareTo(a.startedAt)));

  @override
  Future<void> addSession(String uid, GameSession session) async {
    _sessions.add(session);
    _changes.add(null);
  }

  @override
  Stream<List<SleepEntry>> watchSleep(String uid) =>
      _watch(() => _sleep.values.toList()..sort((a, b) => b.wakeTime.compareTo(a.wakeTime)));

  @override
  Future<void> saveSleep(String uid, SleepEntry entry) async {
    _sleep[entry.id] = entry;
    _changes.add(null);
  }

  @override
  Future<void> deleteSleep(String uid, String id) async {
    _sleep.remove(id);
    _changes.add(null);
  }

  @override
  Stream<List<MoodEntry>> watchMoods(String uid) =>
      _watch(() => _moods.values.toList()..sort((a, b) => b.at.compareTo(a.at)));

  @override
  Future<void> saveMood(String uid, MoodEntry entry) async {
    _moods[entry.id] = entry;
    _changes.add(null);
  }

  @override
  Future<void> deleteAllData(String uid) async {
    _sessions.clear();
    _sleep.clear();
    _moods.clear();
    _profile = null;
    _changes.add(null);
  }

  @override
  String newId() => 'local-${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
}
