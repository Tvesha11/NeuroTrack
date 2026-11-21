import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/text_field.dart';
import '../../data/services/auth_service.dart';
import '../../state/providers.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'sign_up_screen.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithEmail(_email.text, _password.text);
      TextInput.finishAutofillContext();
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
      title: 'Welcome back',
      subtitle: 'Sign in to keep learning your normal.',
      children: [
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.lg)],
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              children: [
                NTTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'you@example.com',
                  icon: CupertinoIcons.mail,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                const SizedBox(height: Space.lg),
                NTTextField(
                  controller: _password,
                  label: 'Password',
                  hint: 'Your password',
                  icon: CupertinoIcons.lock,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) => v.isEmpty ? 'Enter your password.' : null,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: NTButton.plain(
            label: 'Forgot password?',
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute(builder: (_) => ForgotPasswordScreen(initialEmail: _email.text.trim())),
            ),
          ),
        ),
        const SizedBox(height: Space.sm),
        NTButton(label: 'Sign in', loading: _loading, onPressed: _submit),
        if (googleSignInEnabled) ...[
          const SizedBox(height: Space.xl),
          const OrDivider(),
          const SizedBox(height: Space.xl),
          GoogleButton(onError: (m) => setState(() => _error = m)),
        ],
        const SizedBox(height: Space.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('New to NeuroTrack?', style: NTType.subhead.copyWith(color: p.textSecondary)),
            NTButton.plain(
              label: 'Create account',
              onPressed: () => Navigator.of(context).pushReplacement(CupertinoPageRoute(builder: (_) => const SignUpScreen())),
            ),
          ],
        ),
      ],
    );
  }
}
