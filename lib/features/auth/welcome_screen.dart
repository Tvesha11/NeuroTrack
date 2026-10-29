import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/logo.dart';
import '../../state/providers.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final preview = ref.watch(appConfigProvider).preview;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(animate: true)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                // Phone-width column on tablets.
                padding: EdgeInsets.symmetric(horizontal: ((c.maxWidth - 520) / 2).clamp(Space.gutter, double.infinity)),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        const SizedBox(height: Space.xxl),
                        const NeuroMark(size: 92),
                        const SizedBox(height: Space.xxl),
                        Semantics(
                          header: true,
                          child: Text(
                            'Your brain’s\npersonal baseline',
                            textAlign: TextAlign.center,
                            style: NTType.display.copyWith(color: p.textPrimary, fontSize: 40),
                          ),
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          'A few minutes of games and a sleep log each day, tracked against your own normal — '
                          'so meaningful change can be noticed early.',
                          textAlign: TextAlign.center,
                          style: NTType.body.copyWith(color: p.textSecondary),
                        ),
                        const Spacer(flex: 3),
                        const SizedBox(height: Space.xxl),
                        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.md)],
                        if (preview) ...[const PreviewNotice(), const SizedBox(height: Space.md)],
                        GoogleButton(onError: (m) => setState(() => _error = m)),
                        const SizedBox(height: Space.md),
                        NTButton(
                          label: 'Create an account',
                          icon: CupertinoIcons.mail_solid,
                          onPressed: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SignUpScreen())),
                        ),
                        const SizedBox(height: Space.xs),
                        NTButton.plain(
                          label: 'I already have an account',
                          onPressed: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SignInScreen())),
                        ),
                        const SizedBox(height: Space.md),
                        Text(
                          'NeuroTrack is a research screening tool. It never diagnoses.',
                          textAlign: TextAlign.center,
                          style: NTType.caption.copyWith(color: p.textTertiary),
                        ),
                        const SizedBox(height: Space.lg),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
