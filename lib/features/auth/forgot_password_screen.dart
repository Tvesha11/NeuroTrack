import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/text_field.dart';
import '../../data/services/auth_service.dart';
import '../../state/providers.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return AuthScaffold(
      title: 'Reset password',
      subtitle: 'Enter the email you signed up with and we’ll send you a reset link.',
      children: [
        AnimatedSwitcher(
          duration: Motion.normal,
          child: _sent
              ? GlassCard(
                  key: const ValueKey('sent'),
                  tint: NTColors.emerald,
                  child: Column(
                    children: [
                      const GradientIcon(CupertinoIcons.envelope_open_fill, gradient: NTColors.tileMint, size: 56),
                      const SizedBox(height: Space.lg),
                      Text('Check your inbox', style: NTType.title2.copyWith(color: p.textPrimary)),
                      const SizedBox(height: Space.sm),
                      Text(
                        'If an account exists for ${_email.text.trim()}, a reset link is on its way. '
                        'It can take a minute — check spam too.',
                        textAlign: TextAlign.center,
                        style: NTType.callout.copyWith(color: p.textSecondary),
                      ),
                      const SizedBox(height: Space.xl),
                      NTButton(label: 'Back to sign in', onPressed: () => Navigator.of(context).maybePop()),
                    ],
                  ),
                )
              : Column(
                  key: const ValueKey('form'),
                  children: [
                    if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.lg)],
                    Form(
                      key: _form,
                      child: NTTextField(
                        controller: _email,
                        label: 'Email',
                        hint: 'you@example.com',
                        icon: CupertinoIcons.mail,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.send,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(height: Space.xxl),
                    NTButton(label: 'Send reset link', loading: _loading, onPressed: _send),
                  ],
                ),
        ),
      ],
    );
  }
}
