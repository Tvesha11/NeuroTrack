import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/capsule_nav_bar.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/game_info.dart';
import '../../state/providers.dart';
import '../common/avatar.dart';
import '../common/launch.dart';
import '../common/site_links.dart';
import '../insights/experiment_screen.dart';
import '../profile/about_screen.dart';

/// The app's sections, in order. Phones show all five in the floating
/// capsule; the website shows the first four in its top bar and reaches
/// Profile from the avatar.
const appDestinations = [
  NavDestination(icon: CupertinoIcons.house, activeIcon: CupertinoIcons.house_fill, label: 'Today', tint: [Color(0xFFF7A93B), Color(0xFFFFD27A)]),
  NavDestination(icon: CupertinoIcons.gamecontroller, activeIcon: CupertinoIcons.gamecontroller_fill, label: 'Play', tint: [Color(0xFF2FA36B), Color(0xFF7BD49A)]),
  NavDestination(icon: CupertinoIcons.moon_stars, activeIcon: CupertinoIcons.moon_stars_fill, label: 'Sleep', tint: [Color(0xFF4A74DD), Color(0xFF8AB4F5)]),
  NavDestination(icon: CupertinoIcons.chart_bar, activeIcon: CupertinoIcons.chart_bar_fill, label: 'Insights', tint: [Color(0xFFEE6F95), Color(0xFFF7A6BF)]),
  NavDestination(icon: CupertinoIcons.person_crop_circle, activeIcon: CupertinoIcons.person_crop_circle_fill, label: 'Profile', tint: [Color(0xFF3A8DDE), Color(0xFF7CC4F7)]),
];

const profileTab = 4;

/// Switches section from anywhere, closing pages opened over the tabs.
void goToTab(BuildContext context, WidgetRef ref, int index) {
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  ref.read(navIndexProvider.notifier).go(index);
}

Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));

/// The website's top bar: frosted glass that blurs the page scrolling
/// beneath it, with the logo, the sections in a liquid-glass capsule, a
/// theme switch, the next check-in task and the profile avatar.
class WebTopBar extends ConsumerWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final index = ref.watch(navIndexProvider);
    final profile = ref.watch(profileProvider).value;
    final user = ref.watch(currentUserProvider);
    final next = nextCheckInGame(ref.watch(reportProvider));
    final width = MediaQuery.sizeOf(context).width;
    final top = MediaQuery.paddingOf(context).top;
    final roomy = width >= 1120;

    return ClipRect(
      child: BackdropFilter(
        filter: frostFilter(30),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.bg.withValues(alpha: p.isDark ? 0.66 : 0.74),
                p.bg.withValues(alpha: p.isDark ? 0.48 : 0.56),
              ],
            ),
            border: Border(bottom: BorderSide(color: p.hairline)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(Layout.sideInset(context), top, Layout.sideInset(context), 0),
            child: SizedBox(
              height: Chrome.webBarHeight,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Pressable(
                      onTap: () => goToTab(context, ref, 0),
                      semanticLabel: 'NeuroTrack — Today',
                      excludeSemantics: true,
                      hoverScale: 1,
                      child: const NeuroLockup(markSize: 34),
                    ),
                  ),
                  SizedBox(
                    width: roomy ? 480 : 404,
                    child: CapsuleNavBar(
                      inline: true,
                      destinations: appDestinations.sublist(0, profileTab),
                      index: index < profileTab ? index : -1,
                      onSelect: (i) => goToTab(context, ref, i),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (roomy && next != null) ...[
                          NTButton(
                            label: 'Check-in',
                            icon: CupertinoIcons.play_fill,
                            height: 42,
                            expand: false,
                            onPressed: () => openGame(context, next),
                          ),
                          const SizedBox(width: Space.md),
                        ],
                        Pressable(
                          onTap: () => goToTab(context, ref, profileTab),
                          semanticLabel: 'Profile',
                          excludeSemantics: true,
                          focusRadius: 24,
                          child: AnimatedContainer(
                            duration: Motion.normal,
                            padding: const EdgeInsets.all(3),
                            decoration: ShapeDecoration(
                              shape: const CircleBorder(),
                              gradient: index == profileTab
                                  ? const LinearGradient(colors: [Color(0xFF7CC4F7), Color(0xFF5CC48A)])
                                  : solidGradient(Colors.transparent),
                            ),
                            child: Avatar(
                              initials: profile?.initials ?? 'N',
                              photoUrl: profile?.photoUrl ?? user?.photoUrl,
                              size: 40,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light / dark switch for the website header.
class ThemeToggle extends ConsumerWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = context.nt.isDark;
    return GlassIconButton(
      icon: dark ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill,
      semanticLabel: dark ? 'Switch to light appearance' : 'Switch to dark appearance',
      size: 42,
      blur: 0,
      onPressed: () => ref.read(settingsProvider.notifier).setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

/// The website footer: what NeuroTrack is, where to go, what it builds on.
class SiteFooter extends ConsumerWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final inset = Layout.sideInset(context);
    final narrow = MediaQuery.sizeOf(context).width < 1000;

    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NeuroLockup(markSize: 32),
        const SizedBox(height: Space.lg),
        Text('Learns your normal. Notices change.', style: NTType.title3.copyWith(color: p.textPrimary)),
        const SizedBox(height: Space.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Text(
            'A few minutes of games and a sleep log each day, compared with your own baseline — '
            'never with a population average.',
            style: NTType.subhead.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400, height: 1.5),
          ),
        ),
      ],
    );
    final columns = [
      _FooterColumn(title: 'Explore', links: [
        for (var i = 0; i < profileTab; i++) (appDestinations[i].label, () => goToTab(context, ref, i)),
      ]),
      _FooterColumn(title: 'Research', links: [
        ('The experiment', () => openPage(context, const ExperimentScreen())),
        ('The science', () => openPage(context, const AboutScreen())),
      ]),
      _FooterColumn(title: 'Tasks', links: [
        for (final g in Games.all.take(4)) (g.title, () => openGame(context, g.id)),
      ]),
      _FooterColumn(title: 'Privacy', links: [
        ('Privacy policy', () => openSiteLink(context, SiteLinks.privacyPolicy)),
        ('Your profile & data', () => goToTab(context, ref, profileTab)),
        ('Delete your account', () => openSiteLink(context, SiteLinks.deleteAccount)),
      ]),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.isDark ? Colors.white.withValues(alpha: 0.025) : Colors.white.withValues(alpha: 0.4),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, 56, inset, Space.xxxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (narrow) ...[
              about,
              const SizedBox(height: Space.xxxl),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final c in columns) Expanded(child: c)]),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: about),
                  for (final c in columns) Expanded(flex: 2, child: c),
                ],
              ),
            const SizedBox(height: 48),
            Container(height: 0.7, color: p.hairline),
            const SizedBox(height: Space.xl),
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.sm,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  '© 2026 NeuroTrack · A research screening tool. It does not diagnose, treat or predict any disease.',
                  style: NTType.footnote.copyWith(color: p.textTertiary),
                ),
                Text(
                  'Informed by PhysioNet neuroQWERTY, mindLAMP and LASI',
                  style: NTType.footnote.copyWith(color: p.textTertiary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.links});

  final String title;
  final List<(String, VoidCallback)> links;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: NTType.overline.copyWith(color: p.textTertiary)),
        const SizedBox(height: Space.md),
        for (final (label, onTap) in links) _FooterLink(label: label, onTap: onTap),
      ],
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: widget.onTap,
      semanticLabel: widget.label,
      excludeSemantics: true,
      haptic: false,
      hoverScale: 1,
      focusRadius: 8,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: AnimatedDefaultTextStyle(
            duration: Motion.fast,
            style: NTType.subhead.copyWith(
              color: _hover ? p.accent : p.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            child: Text(widget.label),
          ),
        ),
      ),
    );
  }
}
