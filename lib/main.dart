import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/services/auth_service.dart';
import 'data/services/data_repository.dart';
import 'data/services/demo_seed.dart';
import 'firebase_options.dart';
import 'state/providers.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Phones stay upright; tablets and browsers rotate and resize freely and
  // get the wide, website-style layout when there is room for it.
  final view = binding.platformDispatcher.views.first;
  if (!kIsWeb && view.physicalSize.shortestSide / view.devicePixelRatio < 600) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  final prefs = await SharedPreferences.getInstance();

  // Firebase when configured; otherwise a fully working on-device Preview.
  FirebaseOptions? options;
  String? firebaseError;
  try {
    options = DefaultFirebaseOptions.currentPlatform;
    await Firebase.initializeApp(options: options);
  } catch (e) {
    options = null;
    firebaseError = '$e';
  }

  final AuthService auth;
  final DataRepository repository;
  if (options != null) {
    auth = FirebaseAuthService(iosClientId: options.iosClientId);
    repository = FirestoreDataRepository();
  } else {
    final demo = DemoSeed.generate(DateTime.now());
    auth = PreviewAuthService();
    repository = LocalDataRepository(sessions: demo.sessions, sleep: demo.sleep, moods: demo.moods);
  }

  runApp(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(AppConfig(firebaseReady: options != null, firebaseError: firebaseError)),
      prefsProvider.overrideWithValue(prefs),
      authServiceProvider.overrideWithValue(auth),
      repositoryProvider.overrideWithValue(repository),
    ],
    child: const NeuroTrackApp(),
  ));
}
