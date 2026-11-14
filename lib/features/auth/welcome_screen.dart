import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../state/providers.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

/// The first page on every platform: the mark, one line about NeuroTrack
/// and the ways in — nothing else. Phones get a full-height column; wide
/// screens (the website) get the same content in a centred glass card.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  String? _error;

  void _open(Widget page) => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final preview = ref.watch(appConfigProvider).preview;
    final wide = Layout.isWide(context);

    final header = Column(
      children: [
        NeuroMark(size: wide ? 72 : 84),
        const SizedBox(height: Space.xl),
        Semantics(
          header: true,
          child: Text(
            'Welcome to NeuroTrack',
            textAlign: TextAlign.center,
            style: NTType.title1.copyWith(color: p.textPrimary, fontSize: wide ? 30 : 32),
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Your brain’s personal baseline.',
          textAlign: TextAlign.center,
          style: NTType.body.copyWith(color: p.textSecondary),
        ),
      ],
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: Space.md)],
        if (preview) ...[const PreviewNotice(), const SizedBox(height: Space.md)],
        GoogleButton(onError: (m) => setState(() => _error = m)),
        const SizedBox(height: Space.md),
        NTButton(
          label: 'Create an account',
          icon: CupertinoIcons.mail_solid,
          onPressed: () => _open(const SignUpScreen()),
        ),
        const SizedBox(height: Space.xs),
        NTButton.plain(
          label: 'I already have an account',
          onPressed: () => _open(const SignInScreen()),
        ),
      ],
    );

    final note = Text(
      'A research screening tool — never a diagnosis.',
      textAlign: TextAlign.center,
      style: NTType.caption.copyWith(color: p.textTertiary),
    );

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(animate: true)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 440 : 480),
                      child: wide
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: Space.xxl),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GlassSurface(
                                    radius: Radii.xl,
                                    blur: 24,
                                    shadow: true,
                                    padding: const EdgeInsets.fromLTRB(Space.xxxl, Space.huge, Space.xxxl, Space.xxl),
                                    child: Column(
                                      children: [header, const SizedBox(height: Space.huge), actions],
                                    ),
                                  ),
                                  const SizedBox(height: Space.xl),
                                  note,
                                ],
                              ),
                            )
                          : IntrinsicHeight(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: c.maxHeight),
                                child: Column(
                                  children: [
                                    const Spacer(flex: 3),
                                    const SizedBox(height: Space.xxl),
                                    header,
                                    const Spacer(flex: 4),
                                    const SizedBox(height: Space.xxl),
                                    actions,
                                    const SizedBox(height: Space.lg),
                                    note,
                                    const SizedBox(height: Space.lg),
                                  ],
                                ),
                              ),
                            ),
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
