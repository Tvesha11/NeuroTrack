import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/palette.dart';
import 'core/theme/tokens.dart';
import 'core/theme/typography.dart';
import 'core/utils/haptics.dart';
import 'core/widgets/aurora.dart';
import 'core/widgets/buttons.dart';
import 'core/widgets/logo.dart';
import 'core/widgets/page.dart';
import 'features/auth/verify_email_screen.dart';
import 'features/auth/welcome_screen.dart';
import 'features/setup/profile_setup_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/shell/web_chrome.dart';
import 'features/splash/splash_screen.dart';
import 'state/providers.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

class NeuroTrackApp extends ConsumerWidget {
  const NeuroTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    Haptics.enabled = settings.haptics;
    return MaterialApp(
      title: 'NeuroTrack',
      debugShowCheckedModeBanner: false,
      navigatorKey: rootNavigatorKey,
      theme: buildNeuroTheme(NTPalette.light),
      darkTheme: buildNeuroTheme(NTPalette.dark),
      // Light only for now. The dark palette and the saved setting stay in
      // code so dark mode can come back by restoring settings.themeMode.
      themeMode: ThemeMode.light,
      scrollBehavior: const NeuroScrollBehavior(),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
          child: WebChrome(
            topBar: _webTopBar,
            footer: _siteFooter,
            child: child!,
          ),
        );
      },
      home: const RootGate(),
    );
  }
}

Widget _webTopBar(BuildContext context) => const WebTopBar();
Widget _siteFooter(BuildContext context) => const SiteFooter();

/// Decides what the person sees. App: opening animation → welcome (sign in
/// / sign up) → verify email → profile setup → the app. Website: the same, without the
/// opening animation. Any change of signed-in user clears pushed routes.
class RootGate extends ConsumerWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(uidProvider, (prev, next) {
      if (prev != next) rootNavigatorKey.currentState?.popUntil((r) => r.isFirst);
    });

    final web = ref.watch(appConfigProvider).web;
    final Widget child;
    if (!web && !ref.watch(splashDoneProvider)) {
      child = const SplashScreen();
    } else {
      final auth = ref.watch(authStateProvider);
      final user = auth.value;
      if (!auth.hasValue) {
        child = const _Loading();
      } else if (user == null) {
        child = const WelcomeScreen();
      } else if (user.usesPassword && !user.emailVerified) {
        // Email accounts must confirm their address before going further.
        child = const VerifyEmailScreen();
      } else {
        final profile = ref.watch(profileProvider);
        if (profile.hasError && !profile.hasValue) {
          child = _DataError(
            onRetry: () => ref.invalidate(profileProvider),
            onSignOut: () => ref.read(authServiceProvider).signOut(),
          );
        } else if (!profile.hasValue) {
          child = const _Loading();
        } else if (profile.value?.complete != true) {
          child = const ProfileSetupScreen();
        } else {
          child = const MainShell();
        }
      }
    }

    return AnimatedSwitcher(
      duration: Motion.slow,
      switchInCurve: Motion.emphasized,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween(begin: 0.985, end: 1.0).animate(animation), child: child),
      ),
      child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NeuroMark(size: 72),
                const SizedBox(height: Space.xxl),
                CupertinoActivityIndicator(color: context.nt.textSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DataError extends StatelessWidget {
  const _DataError({required this.onRetry, required this.onSignOut});

  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.cloud, size: 54, color: p.textSecondary),
                  const SizedBox(height: Space.xl),
                  Text('Can’t reach your data', textAlign: TextAlign.center, style: NTType.title1.copyWith(color: p.textPrimary)),
                  const SizedBox(height: Space.md),
                  Text(
                    'Check your connection. If this is a new Firebase project, make sure Cloud Firestore is '
                    'created and the security rules from firestore.rules are deployed.',
                    textAlign: TextAlign.center,
                    style: NTType.body.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: Space.xxxl),
                  NTButton(label: 'Try again', icon: CupertinoIcons.arrow_clockwise, onPressed: onRetry),
                  const SizedBox(height: Space.md),
                  NTButton.glass(label: 'Sign out', onPressed: onSignOut),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
