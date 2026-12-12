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
import '../common/site_links.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signUpWithEmail(
            name: _name.text,
            email: _email.text,
            password: _password.text,
          );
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
      title: 'Create your account',
      subtitle: 'Two weeks to learn your normal — a few minutes a day.',
      children: [
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.lg)],
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              children: [
                NTTextField(
                  controller: _name,
                  label: 'Full name',
                  hint: 'Your name',
                  icon: CupertinoIcons.person,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: Validators.name,
                ),
                const SizedBox(height: Space.lg),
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
                  hint: 'At least 8 characters',
                  icon: CupertinoIcons.lock,
                  obscure: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.newPassword,
                  helper: ValueListenableBuilder(
                    valueListenable: _password,
                    builder: (context, value, _) => StrengthMeter(password: value.text),
                  ),
                ),
                const SizedBox(height: Space.lg),
                NTTextField(
                  controller: _confirm,
                  label: 'Confirm password',
                  hint: 'Type it again',
                  icon: CupertinoIcons.lock_shield,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => _confirm.text != _password.text ? 'Passwords don’t match.' : null,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.xl),
        NTButton(label: 'Create account', loading: _loading, onPressed: _submit),
        const SizedBox(height: Space.md),
        SiteLinkNote(
          before: 'We’ll send a verification email. By creating an account you agree to our ',
          link: 'Privacy policy',
          uri: SiteLinks.privacyPolicy,
          after: '. NeuroTrack is a research screening tool, not a medical device.',
        ),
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
            Text('Already have an account?', style: NTType.subhead.copyWith(color: p.textSecondary)),
            NTButton.plain(
              label: 'Sign in',
              onPressed: () => Navigator.of(context).pushReplacement(CupertinoPageRoute(builder: (_) => const SignInScreen())),
            ),
          ],
        ),
      ],
    );
  }
}
