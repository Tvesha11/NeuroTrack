import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/meadow_scene.dart';
import '../../data/models/mood_entry.dart';
import '../../state/providers.dart';
import '../common/site_links.dart';
import 'auth_widgets.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

/// The first page on every platform: Jugnu on a little meadow, one line about
/// NeuroTrack and the ways in — nothing else. Phones get the meadow above a
/// glass panel; wide screens (the website) get the meadow as a backdrop
/// behind a centred glass card.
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
        if (wide) ...[const NeuroMark(size: 64), const SizedBox(height: Space.lg)],
        Semantics(
          header: true,
          child: Text(
            'Welcome to NeuroTrack',
            textAlign: TextAlign.center,
            style: NTType.title1.copyWith(color: p.textPrimary, fontSize: wide ? 30 : 30),
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Your brain’s personal baseline — a few calm minutes a day, with $companionName for company.',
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
        if (googleSignInEnabled) ...[
          GoogleButton(onError: (m) => setState(() => _error = m)),
          const SizedBox(height: Space.md),
        ],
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

    final note = SiteLinkNote(
      before: 'A research screening tool — never a diagnosis. ',
      link: 'Privacy',
      uri: SiteLinks.privacyPolicy,
      textAlign: TextAlign.center,
      style: NTType.caption.copyWith(color: p.textTertiary),
    );

    final scene = MeadowScene(
      weather: Weather.sunny,
      daysCared: 9,
      companionMood: CompanionMood.bright,
      companionGrowth: 0.75,
      companionX: wide ? 0.82 : 0.5,
      companionScale: wide ? 0.2 : 0.42,
    );

    if (wide) {
      return Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: scene),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.xxl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GlassSurface(
                                radius: Radii.xl,
                                blur: 24,
                                strong: true,
                                shadow: true,
                                padding: const EdgeInsets.fromLTRB(Space.xxxl, Space.huge, Space.xxxl, Space.xxl),
                                child: Column(children: [header, const SizedBox(height: Space.huge), actions]),
                              ),
                              const SizedBox(height: Space.lg),
                              GlassSurface(
                                radius: Radii.pill,
                                strong: true,
                                padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
                                child: note,
                              ),
                            ],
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

    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final sceneHeight = (c.maxHeight * 0.48).clamp(300.0, 460.0);
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Stack(
                children: [
                  Positioned(left: 0, right: 0, top: 0, height: sceneHeight + 40, child: scene),
                  Positioned(
                    top: top + Space.md,
                    left: Space.gutter,
                    child: GlassSurface(
                      radius: Radii.pill,
                      strong: true,
                      padding: const EdgeInsets.fromLTRB(6, 6, Space.lg, 6),
                      child: const NeuroLockup(markSize: 30),
                    ),
                  ),
                  Column(
                    children: [
                      SizedBox(height: sceneHeight),
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight - sceneHeight),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: p.bg,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
                            boxShadow: [BoxShadow(color: p.shadow, blurRadius: 30, offset: const Offset(0, -6), spreadRadius: -12)],
                          ),
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xxl, Space.gutter, Space.lg),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 480),
                                  child: Column(
                                    children: [
                                      header,
                                      const SizedBox(height: Space.xxl),
                                      actions,
                                      const SizedBox(height: Space.lg),
                                      note,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
