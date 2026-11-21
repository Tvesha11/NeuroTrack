import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/page.dart';
import '../../data/services/auth_service.dart';
import '../../state/providers.dart';

abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String v) {
    if (v.isEmpty) return 'Enter your email address.';
    return _email.hasMatch(v) ? null : 'That email address doesn’t look right.';
  }

  static String? newPassword(String v) => v.length < 8 ? 'Use at least 8 characters.' : null;

  static String? name(String v) => v.trim().length < 2 ? 'Enter your name.' : null;

  /// 0 (empty) … 4 (strong).
  static int strength(String v) {
    if (v.isEmpty) return 0;
    var s = 0;
    if (v.length >= 8) s++;
    if (v.length >= 12) s++;
    if (RegExp(r'[A-Z]').hasMatch(v) && RegExp(r'[a-z]').hasMatch(v)) s++;
    if (RegExp(r'\d').hasMatch(v) && RegExp(r'[^A-Za-z0-9]').hasMatch(v)) s++;
    return s.clamp(1, 4);
  }
}

/// Shared layout for auth pages: aurora, back button, mark, title, content.
/// On wide screens (the website) a two-pane page: a brand panel on the left
/// and the form at a comfortable reading width on the right.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.children, this.onBack, this.art});

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Back action; defaults to popping the page.
  final VoidCallback? onBack;

  /// Phone header art in place of the logo.
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    if (Layout.isWide(context)) {
      final safe = MediaQuery.paddingOf(context);
      return Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AuroraBackground(animate: true)),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(Space.xxl, safe.top + Space.xxl, 0, safe.bottom + Space.xxl),
                    child: const _BrandPanel(),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(Space.huge, safe.top + Space.huge, Space.huge, safe.bottom + Space.huge),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BackPill(onTap: onBack ?? () => Navigator.of(context).maybePop()),
                            if (art != null) ...[const SizedBox(height: Space.xl), art!],
                            const SizedBox(height: Space.xxxl),
                            Semantics(header: true, child: Text(title, style: NTType.largeTitle.copyWith(color: p.textPrimary, fontSize: 38))),
                            const SizedBox(height: Space.sm),
                            Text(subtitle, style: NTType.body.copyWith(color: p.textSecondary)),
                            const SizedBox(height: Space.xxl),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(Space.gutter, Space.sm, Space.gutter, Space.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassIconButton(
                    icon: CupertinoIcons.chevron_back,
                    semanticLabel: 'Back',
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(height: Space.xxl),
                  art ?? const NeuroMark(size: 52),
                  const SizedBox(height: Space.xl),
                  Semantics(header: true, child: Text(title, style: NTType.largeTitle.copyWith(color: p.textPrimary))),
                  const SizedBox(height: Space.sm),
                  Text(subtitle, style: NTType.body.copyWith(color: p.textSecondary)),
                  const SizedBox(height: Space.xxl),
                  ...children,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Twilight brand panel beside the website's sign-in forms. Always dark.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(36);
    return Theme(
      data: buildNeuroTheme(NTPalette.dark),
      child: Builder(builder: (context) {
        final p = context.nt;
        return DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: br),
            shadows: [BoxShadow(color: NTColors.bannerScience.first.withValues(alpha: 0.4), blurRadius: 50, offset: const Offset(0, 24), spreadRadius: -20)],
          ),
          child: ClipRSuperellipse(
            borderRadius: br,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: NTColors.bannerScience),
                  ),
                ),
                CustomPaint(painter: NeuralNetArt(seed: 5, density: 26)),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white.withValues(alpha: 0.12), Colors.transparent, Colors.black.withValues(alpha: 0.3)],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
                CustomPaint(painter: GlassRimPainter(borderRadius: br, color: Colors.white.withValues(alpha: 0.55), border: Colors.white.withValues(alpha: 0.12))),
                Padding(
                  padding: const EdgeInsets.all(Space.huge),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NeuroLockup(markSize: 38),
                      const Spacer(),
                      Text('Learns your normal.\nNotices change.', style: NTType.display.copyWith(color: Colors.white, fontSize: 44)),
                      const SizedBox(height: Space.lg),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Text(
                          'A few minutes of games and a sleep log each day, compared with your own baseline — '
                          'never with a population average.',
                          style: NTType.body.copyWith(color: p.textSecondary, height: 1.55),
                        ),
                      ),
                      const SizedBox(height: Space.xxl),
                      for (final (icon, text) in const [
                        (CupertinoIcons.timer, 'About four minutes a day'),
                        (CupertinoIcons.lock_shield_fill, 'Private by design — your data stays in your account'),
                        (CupertinoIcons.heart_fill, 'A screening signal, never a diagnosis'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.md),
                          child: Row(
                            children: [
                              Icon(icon, size: 18, color: p.ink(NTColors.teal)),
                              const SizedBox(width: Space.md),
                              Text(text, style: NTType.subhead.copyWith(color: Colors.white.withValues(alpha: 0.92), fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final line = Expanded(child: Container(height: 0.7, color: p.hairline));
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          child: Text('or', style: NTType.footnote.copyWith(color: p.textTertiary)),
        ),
        line,
      ],
    );
  }
}

/// Inline error message, tinted and iconified.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final ink = p.ink(NTColors.rose);
    return Semantics(
      liveRegion: true,
      child: GlassSurface(
        radius: Radii.md,
        tint: NTColors.rose,
        tintStrength: 0.18,
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 18, color: ink),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(message, style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w500))),
          ],
        ),
      ),
    );
  }
}

/// Explains Preview mode where it matters (before signing in).
class PreviewNotice extends StatelessWidget {
  const PreviewNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return GlassSurface(
      radius: Radii.md,
      tint: NTColors.amber,
      tintStrength: 0.14,
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(CupertinoIcons.sparkles, size: 18, color: p.ink(NTColors.amber)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: 'Preview mode. ', style: NTType.subhead.copyWith(fontWeight: FontWeight.w700, color: p.textPrimary)),
                TextSpan(
                  text: 'NeuroTrack couldn’t reach Firebase, so sign-in is simulated and demo data stays on this device.',
                  style: NTType.subhead.copyWith(fontWeight: FontWeight.w400, color: p.textSecondary),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Google sign-in is hidden for now; flip to true to bring the button back
/// on the welcome, sign-in and sign-up pages.
const googleSignInEnabled = false;

/// "Continue with Google" — white capsule with the official G.
class GoogleButton extends ConsumerStatefulWidget {
  const GoogleButton({super.key, required this.onError});

  final ValueChanged<String> onError;

  @override
  ConsumerState<GoogleButton> createState() => _GoogleButtonState();
}

class _GoogleButtonState extends ConsumerState<GoogleButton> {
  bool _loading = false;

  Future<void> _go() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } on AuthCancelled {
      // Closing the Google sheet is not an error.
    } on AuthFailure catch (e) {
      widget.onError(e.message);
    } catch (e) {
      widget.onError('Google sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => NTButton(
        label: 'Continue with Google',
        style: NTButtonStyle.light,
        leading: const GoogleGlyph(size: 20),
        loading: _loading,
        onPressed: _go,
      );
}

/// Four-segment password strength meter.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final s = Validators.strength(password);
    const labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    const colors = [Colors.transparent, NTColors.rose, NTColors.amber, NTColors.teal, NTColors.emerald];
    return Row(
      children: [
        for (var i = 1; i <= 4; i++)
          Expanded(
            child: AnimatedContainer(
              duration: Motion.fast,
              height: 4,
              margin: const EdgeInsets.only(right: 4),
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: i <= s ? colors[s] : p.textPrimary.withValues(alpha: 0.1),
              ),
            ),
          ),
        const SizedBox(width: Space.sm),
        SizedBox(
          width: 52,
          child: Text(labels[s], style: NTType.caption.copyWith(color: s == 0 ? p.textTertiary : p.ink(colors[s]))),
        ),
      ],
    );
  }
}
