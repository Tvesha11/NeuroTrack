import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../data/services/auth_service.dart';
import '../../state/providers.dart';
import 'auth_widgets.dart';

/// Shown to email-and-password accounts until they open the verification
/// link. Nothing past this page (profile, tasks, data) is reachable before
/// the address is confirmed. Checks again on its own every few seconds and
/// whenever the app comes back to the foreground.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> with WidgetsBindingObserver {
  static const _cooldown = 30;

  Timer? _poll;
  Timer? _tick;
  int _wait = _cooldown; // the first email was sent at sign-up
  bool _checking = false;
  bool _sending = false;
  String? _error;

  AuthService get _auth => ref.read(authServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCooldown();
    // Preview has no inbox, so only real accounts are checked in the background.
    if (!_auth.isPreview) {
      _poll = Timer.periodic(const Duration(seconds: 5), (_) => _check(quiet: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the mail app: look straight away.
    if (state == AppLifecycleState.resumed && !_auth.isPreview) _check(quiet: true);
  }

  void _startCooldown() {
    _tick?.cancel();
    setState(() => _wait = _cooldown);
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  /// Reloads the account. Once verified, the root gate moves on by itself.
  Future<void> _check({bool quiet = false}) async {
    if (_checking) return;
    if (!quiet) {
      setState(() {
        _checking = true;
        _error = null;
      });
    }
    try {
      final user = await _auth.reload();
      if (!quiet && mounted && user != null && !user.emailVerified) {
        setState(() => _error = 'Not verified yet. Open the link in the email we sent to ${user.email ?? 'you'} — check spam or promotions too.');
      }
    } on AuthFailure catch (e) {
      if (!quiet && mounted) setState(() => _error = e.message);
    } finally {
      if (!quiet && mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _auth.sendEmailVerification();
      if (mounted) {
        showToast(context, 'Verification email sent');
        _startCooldown();
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final email = ref.watch(currentUserProvider)?.email ?? 'your inbox';
    final preview = _auth.isPreview;
    return AuthScaffold(
      title: 'Verify your email',
      subtitle: 'One last step before you start. Confirming your address keeps your research data tied to you.',
      onBack: _auth.signOut,
      art: const Companion(size: 96, mood: CompanionMood.happy, growth: 0.6, semanticLabel: '$companionName, waiting with you'),
      children: [
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.lg)],
        if (preview) ...[const PreviewNotice(), const SizedBox(height: Space.lg)],
        GlassSurface(
          radius: Radii.lg,
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              const GradientIcon(CupertinoIcons.envelope_badge_fill, gradient: NTColors.tileOcean, size: 40),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('We sent a link to', style: NTType.footnote.copyWith(color: p.textSecondary)),
                    Text(email, style: NTType.headline.copyWith(color: p.textPrimary), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        for (final (i, step) in [
          'Open the email from NeuroTrack (check spam or promotions).',
          'Tap the verification link.',
          preview ? 'Come back and tap “I’ve verified” — in Preview this confirms it for you.' : 'Come back here — we’ll notice on our own, or tap “I’ve verified”.',
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(shape: CircleBorder(), color: NTColors.meadow),
                  child: Text('${i + 1}', style: NTType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: Space.md),
                Expanded(child: Text(step, style: NTType.subhead.copyWith(color: p.textSecondary))),
              ],
            ),
          ),
        const SizedBox(height: Space.xl),
        NTButton(label: 'I’ve verified', icon: CupertinoIcons.checkmark_seal_fill, loading: _checking, onPressed: _check),
        const SizedBox(height: Space.md),
        NTButton.glass(
          label: _wait > 0 ? 'Resend email in ${_wait}s' : 'Resend email',
          loading: _sending,
          onPressed: _wait > 0 ? null : _resend,
        ),
        const SizedBox(height: Space.sm),
        Center(child: NTButton.plain(label: 'Use a different account', onPressed: _auth.signOut)),
      ],
    );
  }
}
