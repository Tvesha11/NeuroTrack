import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_profile.dart';

/// A user-facing auth error with a friendly message.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The user closed the Google sheet; not an error worth showing.
class AuthCancelled extends AuthFailure {
  const AuthCancelled() : super('');
}

abstract class AuthService {
  bool get isPreview;
  AppUser? get currentUser;

  /// Firebase only allows deleting an account shortly after signing in.
  bool get canDeleteAccount;
  Stream<AppUser?> authStateChanges();
  Future<void> signInWithEmail(String email, String password);
  Future<void> signUpWithEmail({required String name, required String email, required String password});
  Future<void> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();
  Future<AppUser?> reload();
  Future<void> updateDisplayName(String name);
  Future<void> signOut();
  Future<void> deleteAccount();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({fb.FirebaseAuth? auth, this.iosClientId}) : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  /// Re-emits the user after [reload], so a newly verified email is seen
  /// even where userChanges() stays quiet.
  final _refreshed = StreamController<AppUser?>.broadcast();

  /// OAuth client for iOS (from GoogleService-Info.plist via firebase_options).
  /// Android resolves its client from google-services.json automatically.
  final String? iosClientId;
  Future<void>? _googleInit;

  @override
  bool get isPreview => false;

  static AppUser? _map(fb.User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          email: u.email,
          displayName: u.displayName,
          photoUrl: u.photoURL,
          emailVerified: u.emailVerified,
          providers: [for (final p in u.providerData) p.providerId],
        );

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  bool get canDeleteAccount {
    final last = _auth.currentUser?.metadata.lastSignInTime;
    return last != null && DateTime.now().difference(last) < const Duration(minutes: 4);
  }

  @override
  Stream<AppUser?> authStateChanges() => Stream.multi((c) {
        final a = _auth.userChanges().map(_map).listen(c.add, onError: c.addError);
        final b = _refreshed.stream.listen(c.add);
        c.onCancel = () {
          a.cancel();
          b.cancel();
        };
      });

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request' || e.code == 'web-context-canceled') {
        throw const AuthCancelled();
      }
      throw AuthFailure(_message(e.code, e.message));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthCancelled();
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw const AuthFailure('Google sign-in is not configured yet. See README → Google sign-in setup.');
      }
      throw AuthFailure(e.description ?? 'Google sign-in failed. Please try again.');
    }
  }

  static String _message(String code, String? fallback) => switch (code) {
        'invalid-email' => 'That email address doesn’t look right.',
        'user-disabled' => 'This account has been disabled.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' =>
          'Email or password is incorrect.',
        'email-already-in-use' => 'An account already exists for that email. Try signing in instead.',
        'weak-password' => 'Choose a stronger password — at least 8 characters.',
        'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
        'network-request-failed' => 'No internet connection. Check your network and try again.',
        'operation-not-allowed' => 'This sign-in method isn’t enabled in the Firebase console yet.',
        'configuration-not-found' || 'CONFIGURATION_NOT_FOUND' =>
          'Sign-in isn’t set up for this Firebase project yet (Firebase console → Authentication → Get started).',
        'requires-recent-login' => 'For your security, please sign out and sign in again first.',
        'account-exists-with-different-credential' => 'This email already uses a different sign-in method.',
        _ => fallback ?? 'Something went wrong. Please try again.',
      };

  @override
  Future<void> signInWithEmail(String email, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user;
        if (user == null) return;
        await user.updateDisplayName(name.trim());
        await user.sendEmailVerification();
        await user.reload();
      });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
        if (kIsWeb) {
          await _auth.signInWithPopup(fb.GoogleAuthProvider());
          return;
        }
        final google = GoogleSignIn.instance;
        await (_googleInit ??= google.initialize(
          clientId: defaultTargetPlatform == TargetPlatform.iOS ? iosClientId : null,
        ));
        if (!google.supportsAuthenticate()) {
          throw const AuthFailure('Google sign-in isn’t supported on this device.');
        }
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) {
          throw const AuthFailure('Google didn’t return an ID token. Check the OAuth client setup.');
        }
        await _auth.signInWithCredential(fb.GoogleAuthProvider.credential(idToken: idToken));
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() => _guard(() async => _auth.currentUser?.sendEmailVerification());

  @override
  Future<AppUser?> reload() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) return null;
        await user.reload();
        final fresh = _auth.currentUser;
        // Refresh the ID token too, so its email_verified claim is current.
        if (fresh != null && fresh.emailVerified) await fresh.getIdToken(true);
        final mapped = _map(fresh);
        _refreshed.add(mapped);
        return mapped;
      });

  @override
  Future<void> updateDisplayName(String name) => _guard(() async => _auth.currentUser?.updateDisplayName(name));

  @override
  Future<void> signOut() async {
    if (_googleInit != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // A stale Google session must never block signing out of NeuroTrack.
      }
    }
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount() => _guard(() async => _auth.currentUser?.delete());
}

/// In-memory auth used in Preview mode (before Firebase is configured), so
/// the whole experience can be explored without a backend.
class PreviewAuthService implements AuthService {
  PreviewAuthService({AppUser? signedIn}) : _user = signedIn;

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  bool get isPreview => true;

  @override
  AppUser? get currentUser => _user;

  @override
  bool get canDeleteAccount => true;

  @override
  Stream<AppUser?> authStateChanges() => Stream.multi((c) {
        c.add(_user);
        final sub = _controller.stream.listen(c.add);
        c.onCancel = sub.cancel;
      });

  Future<void> _set(AppUser? u) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    _user = u;
    _controller.add(u);
  }

  @override
  Future<void> signInWithEmail(String email, String password) => _set(AppUser(
        uid: 'preview',
        email: email.trim(),
        displayName: 'Preview Explorer',
        providers: const ['password'],
      ));

  @override
  Future<void> signUpWithEmail({required String name, required String email, required String password}) =>
      _set(AppUser(uid: 'preview', email: email.trim(), displayName: name.trim(), emailVerified: false, providers: const ['password']));

  @override
  Future<void> signInWithGoogle() => _set(const AppUser(
        uid: 'preview',
        email: 'explorer@neurotrack.app',
        displayName: 'Preview Explorer',
        providers: ['google.com'],
      ));

  @override
  Future<void> sendPasswordReset(String email) => Future<void>.delayed(const Duration(milliseconds: 600));

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AppUser?> reload() async {
    // Preview has no inbox: checking stands in for opening the link.
    final u = _user;
    if (u != null && !u.emailVerified) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      _user = AppUser(uid: u.uid, email: u.email, displayName: u.displayName, photoUrl: u.photoUrl, providers: u.providers);
      _controller.add(_user);
    }
    return _user;
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final u = _user;
    if (u == null) return;
    _user = AppUser(uid: u.uid, email: u.email, displayName: name, emailVerified: u.emailVerified, providers: u.providers);
    _controller.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() => signOut();
}
