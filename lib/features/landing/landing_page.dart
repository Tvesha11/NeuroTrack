import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/art/combo_art.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/charts/rings.dart';
import '../../core/widgets/charts/sparkline.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/reveal.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../auth/auth_widgets.dart';
import '../auth/sign_in_screen.dart';
import '../auth/sign_up_screen.dart';

/// The public website: what NeuroTrack is, how it works and the research
/// behind it, with sign-in and sign-up a click away. Responsive from phone
/// browsers (one column) to desktops (centred multi-column sections).
class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  final _scroll = ScrollController();
  final _sections = {'How it works': GlobalKey(), 'Tasks': GlobalKey(), 'Research': GlobalKey(), 'Privacy': GlobalKey()};
  String? _error;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jump(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 700),
      curve: Motion.emphasized,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      alignment: 0.06,
    );
  }

  void _signUp() => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SignUpScreen()));
  void _signIn() => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const SignInScreen()));

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= Layout.wideBreakpoint;
    final inset = wide ? Layout.sideInset(context) : Space.gutter;
    final top = MediaQuery.paddingOf(context).top;
    final preview = ref.watch(appConfigProvider).preview;

    Widget section(Widget child, {GlobalKey? key, double gap = 120}) =>
        Padding(key: key, padding: EdgeInsets.fromLTRB(inset, wide ? gap : gap * 0.6, inset, 0), child: child);

    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(animate: true)),
          Positioned.fill(
            child: SingleChildScrollView(
              controller: _scroll,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: top + Chrome.webBarHeight + (wide ? 56 : 28)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    child: _Hero(
                      wide: wide,
                      preview: preview,
                      error: _error,
                      onSignUp: _signUp,
                      onSignIn: _signIn,
                      onError: (m) => setState(() => _error = m),
                    ),
                  ),
                  section(const _Signals(), key: _sections['How it works'], gap: wide ? 140 : 84),
                  section(const _Steps()),
                  section(_Tasks(onTap: _signUp), key: _sections['Tasks']),
                  section(const _Research(), key: _sections['Research']),
                  section(const _Privacy(), key: _sections['Privacy']),
                  section(_FinalCta(onSignUp: _signUp, onSignIn: _signIn)),
                  SizedBox(height: wide ? 120 : 72),
                  const _LandingFooter(),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _LandingBar(
              wide: wide,
              sections: _sections,
              onJump: _jump,
              onSignIn: _signIn,
              onSignUp: _signUp,
              onHome: () => _scroll.animateTo(0, duration: const Duration(milliseconds: 600), curve: Motion.emphasized),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Top bar ─────────────────────────────

class _LandingBar extends StatelessWidget {
  const _LandingBar({
    required this.wide,
    required this.sections,
    required this.onJump,
    required this.onSignIn,
    required this.onSignUp,
    required this.onHome,
  });

  final bool wide;
  final Map<String, GlobalKey> sections;
  final ValueChanged<GlobalKey> onJump;
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final top = MediaQuery.paddingOf(context).top;
    final inset = wide ? Layout.sideInset(context) : Space.lg;
    final showLinks = MediaQuery.sizeOf(context).width >= 1060;
    return ClipRect(
      child: BackdropFilter(
        filter: frostFilter(30),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.bg.withValues(alpha: p.isDark ? 0.62 : 0.7),
                p.bg.withValues(alpha: p.isDark ? 0.42 : 0.5),
              ],
            ),
            border: Border(bottom: BorderSide(color: p.hairline)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(inset, top, inset, 0),
            child: SizedBox(
              height: Chrome.webBarHeight,
              child: Row(
                children: [
                  Pressable(
                    onTap: onHome,
                    semanticLabel: 'NeuroTrack — back to top',
                    excludeSemantics: true,
                    hoverScale: 1,
                    child: NeuroLockup(markSize: wide ? 34 : 30),
                  ),
                  const Spacer(),
                  if (showLinks) ...[
                    for (final e in sections.entries) _NavLink(label: e.key, onTap: () => onJump(e.value)),
                    const SizedBox(width: Space.xl),
                  ],
                  if (wide) ...[NTButton.glass(label: 'Sign in', height: 44, expand: false, onPressed: onSignIn), const SizedBox(width: Space.sm)],
                  NTButton(label: wide ? 'Get started' : 'Start', height: 44, expand: false, onPressed: onSignUp),
                  if (!wide) ...[const SizedBox(width: Space.xs), NTButton.plain(label: 'Sign in', onPressed: onSignIn)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Pressable(
        onTap: widget.onTap,
        semanticLabel: widget.label,
        excludeSemantics: true,
        haptic: false,
        hoverScale: 1,
        focusRadius: 12,
        child: AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          decoration: ShapeDecoration(shape: const StadiumBorder(), color: _hover ? p.textPrimary.withValues(alpha: 0.06) : Colors.transparent),
          child: Text(
            widget.label,
            style: NTType.subhead.copyWith(color: _hover ? p.textPrimary : p.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────── Hero ───────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({
    required this.wide,
    required this.preview,
    required this.error,
    required this.onSignUp,
    required this.onSignIn,
    required this.onError,
  });

  final bool wide;
  final bool preview;
  final String? error;
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;
  final ValueChanged<String> onError;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final width = MediaQuery.sizeOf(context).width;
    final headline = wide ? (width >= 1180 ? 68.0 : 56.0) : 40.0;

    final copy = Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        GlassSurface(
          radius: Radii.pill,
          strong: true,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.sparkles, size: 14, color: p.accent),
              const SizedBox(width: 6),
              Text(
                'A research screening study · built for India',
                style: NTType.caption.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xxl),
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Your brain’s\n'),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: ShaderMask(
                    shaderCallback: (r) => LinearGradient(
                      colors: p.isDark
                          ? const [Color(0xFFB0A1FF), Color(0xFF7FB4FF), Color(0xFF5FD6D2)]
                          : const [Color(0xFF6B5DEC), Color(0xFF4669DE), Color(0xFF1F8F9A)],
                    ).createShader(r),
                    child: Text(
                      'personal baseline.',
                      style: NTType.display.copyWith(fontSize: headline, color: Colors.white, height: 1.06, letterSpacing: -headline * 0.035),
                    ),
                  ),
                ),
              ],
            ),
            textAlign: wide ? TextAlign.start : TextAlign.center,
            style: NTType.display.copyWith(fontSize: headline, color: p.textPrimary, height: 1.06, letterSpacing: -headline * 0.035),
          ),
        ),
        const SizedBox(height: Space.xl),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            'NeuroTrack learns your normal from a few one-minute games and a quick sleep log each day — '
            'then gently notices when something changes. A screening signal, never a diagnosis.',
            textAlign: wide ? TextAlign.start : TextAlign.center,
            style: NTType.body.copyWith(color: p.textSecondary, fontSize: wide ? 18.5 : 16.5, height: 1.55),
          ),
        ),
        const SizedBox(height: Space.xxxl),
        if (error != null) ...[
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: ErrorBanner(error!)),
          const SizedBox(height: Space.lg),
        ],
        if (preview) ...[
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: const PreviewNotice()),
          const SizedBox(height: Space.lg),
        ],
        Wrap(
          spacing: Space.md,
          runSpacing: Space.md,
          alignment: wide ? WrapAlignment.start : WrapAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: NTButton(label: 'Get started', icon: CupertinoIcons.arrow_right, onPressed: onSignUp),
            ),
            SizedBox(width: 260, child: GoogleButton(onError: onError)),
          ],
        ),
        const SizedBox(height: Space.lg),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Already taking part?', style: NTType.subhead.copyWith(color: p.textSecondary)),
            NTButton.plain(label: 'Sign in', onPressed: onSignIn),
          ],
        ),
        const SizedBox(height: Space.xl),
        Wrap(
          spacing: Space.xl,
          runSpacing: Space.sm,
          alignment: wide ? WrapAlignment.start : WrapAlignment.center,
          children: const [
            _Assurance(icon: CupertinoIcons.timer, text: 'About 4 minutes a day'),
            _Assurance(icon: CupertinoIcons.lock_shield_fill, text: 'Private by design'),
            _Assurance(icon: CupertinoIcons.heart_fill, text: 'Never a diagnosis'),
          ],
        ),
      ],
    );

    if (!wide) {
      return Column(
        children: [
          Reveal(child: copy),
          const SizedBox(height: 56),
          const Reveal(delay: Duration(milliseconds: 150), child: _Showcase(scale: 0.86)),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 11, child: Reveal(child: copy)),
        const SizedBox(width: Space.huge),
        const Expanded(
          flex: 9,
          child: Reveal(delay: Duration(milliseconds: 180), child: _Showcase()),
        ),
      ],
    );
  }
}

class _Assurance extends StatelessWidget {
  const _Assurance({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: p.ink(NTColors.emerald)),
        const SizedBox(width: 6),
        Text(
          text,
          style: NTType.footnote.copyWith(color: p.textSecondary, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

/// A living preview of the app: the combined-signal card with two task
/// cards floating around it.
class _Showcase extends StatefulWidget {
  const _Showcase({this.scale = 1});

  final double scale;

  @override
  State<_Showcase> createState() => _ShowcaseState();
}

class _ShowcaseState extends State<_Showcase> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final s = widget.scale;
    final main = SizedBox(
      width: 380 * s,
      child: GlassSurface(
        radius: Radii.xl,
        strong: true,
        shadow: true,
        padding: EdgeInsets.all(Space.xxl * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('YOUR COMBINED SIGNAL', style: NTType.overline.copyWith(color: p.accent)),
                const Spacer(),
                Icon(CupertinoIcons.ellipsis, size: 18, color: p.textTertiary),
              ],
            ),
            SizedBox(height: Space.lg * s),
            Row(
              children: [
                ActivityRings(
                  size: 132 * s,
                  stroke: 11 * s,
                  gap: 3,
                  rings: [
                    for (final (d, v) in [(Domain.sleep, 0.94), (Domain.movement, 0.82), (Domain.cognition, 0.9)]) RingData(v, d.gradient),
                  ],
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '93%',
                        style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 21 * s),
                      ),
                      Text('match', style: NTType.caption.copyWith(color: p.textSecondary, fontSize: 10.5)),
                    ],
                  ),
                ),
                SizedBox(width: Space.xl * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StatusPill(Signal.steady, short: true),
                      const SizedBox(height: Space.sm),
                      Text('Within your normal', style: NTType.title3.copyWith(color: p.textPrimary)),
                      const SizedBox(height: Space.xs),
                      Text('Close to your own baseline across all three signals.', style: NTType.footnote.copyWith(color: p.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: Space.xl * s),
            Container(height: 0.6, color: p.hairline),
            SizedBox(height: Space.lg * s),
            for (final (d, values) in [
              (Domain.sleep, [0.2, 0.1, 0.3, 0.15, 0.25, 0.2, 0.3, 0.22]),
              (Domain.movement, [0.3, 0.35, 0.2, 0.4, 0.3, 0.45, 0.38, 0.5]),
              (Domain.cognition, [0.4, 0.3, 0.35, 0.3, 0.25, 0.3, 0.2, 0.28]),
            ])
              Padding(
                padding: EdgeInsets.only(bottom: Space.sm * s),
                child: Row(
                  children: [
                    GradientIcon(d.icon, gradient: d.gradient, size: 28 * s),
                    const SizedBox(width: Space.md),
                    SizedBox(
                      width: 82 * s,
                      child: Text(
                        d.label,
                        style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Sparkline(values: values, colors: d.gradient, height: 26 * s, strokeWidth: 2, fill: false),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    Widget floating({required Widget child, required double phase}) => AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(offset: Offset(0, math.sin(_c.value * 2 * math.pi + phase) * 7), child: child),
      child: child,
    );

    return SizedBox(
      height: 520 * s,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Soft halo that lifts the composition off the aurora.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      NTColors.iris.withValues(alpha: p.isDark ? 0.28 : 0.22),
                      NTColors.iris.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          floating(phase: 0, child: main),
          Positioned(
            top: 6 * s,
            right: 0,
            child: floating(
              phase: 1.8,
              child: _MiniCard(game: Games.tapTempo, value: '5.8 taps/s', note: 'Even rhythm', scale: s),
            ),
          ),
          Positioned(
            bottom: 10 * s,
            left: 0,
            child: floating(
              phase: 3.6,
              child: _MiniCard(
                icon: CupertinoIcons.moon_stars_fill,
                gradient: NTColors.sleep,
                title: 'Last night',
                value: '7 h 42 m',
                note: '23:10 → 06:52',
                scale: s,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({this.game, this.icon, this.gradient, this.title, required this.value, required this.note, this.scale = 1});

  final GameInfo? game;
  final IconData? icon;
  final List<Color>? gradient;
  final String? title;
  final String value;
  final String note;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return GlassSurface(
      radius: Radii.lg,
      strong: true,
      shadow: true,
      padding: EdgeInsets.fromLTRB(Space.md * scale, Space.md * scale, Space.lg * scale, Space.md * scale),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GradientIcon(game?.icon ?? icon!, gradient: game?.gradient ?? gradient!, size: 40 * scale),
          SizedBox(width: Space.md * scale),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                game?.title ?? title!,
                style: NTType.caption.copyWith(color: p.textSecondary, fontWeight: FontWeight.w600),
              ),
              Text(
                value,
                style: NTType.headline.copyWith(color: p.textPrimary, fontFeatures: NTType.tabular),
              ),
              Text(note, style: NTType.caption.copyWith(color: p.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────── Sections ────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title, this.body});

  final String eyebrow;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final wide = Layout.isWide(context);
    return Reveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow.toUpperCase(), style: NTType.overline.copyWith(color: p.accent, fontSize: 12)),
          const SizedBox(height: Space.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: NTType.display.copyWith(color: p.textPrimary, fontSize: wide ? 44 : 32, letterSpacing: wide ? -1.4 : -0.9),
              ),
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: Space.lg),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Text(
                body!,
                style: NTType.body.copyWith(color: p.textSecondary, fontSize: wide ? 17.5 : 16, height: 1.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lays children in a row on wide screens and a column on narrow ones.
class _Columns extends StatelessWidget {
  const _Columns({required this.children, this.gap = Space.xl, this.minWidth = 280});

  final List<Widget> children;
  final double gap;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = math.max(1, math.min(children.length, (c.maxWidth + gap) ~/ (minWidth + gap)));
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += perRow) {
          final slice = children.sublist(i, math.min(i + perRow, children.length));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < perRow; j++) ...[
                    if (j > 0) SizedBox(width: gap),
                    Expanded(child: j < slice.length ? slice[j] : const SizedBox()),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[if (i > 0) SizedBox(height: gap), rows[i]],
          ],
        );
      },
    );
  }
}

class _Signals extends StatelessWidget {
  const _Signals();

  static const _features = {
    Domain.sleep: ['Duration', 'Bedtime consistency', 'Night movement', 'Fragmentation'],
    Domain.movement: ['Tapping speed', 'Rhythm', 'Steadiness', 'Left–right symmetry', 'Typing timing'],
    Domain.cognition: ['Working memory', 'Sustained attention', 'Reaction time', 'Interference'],
  };

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'Three signals',
          title: 'Sleep, movement and mind — together.',
          body:
              'Most research watches one signal for one disease. NeuroTrack combines all three, to test whether '
              'together they notice meaningful change more reliably than any one alone.',
        ),
        const SizedBox(height: Space.huge),
        _Columns(
          children: [
            for (final (i, d) in Domain.values.indexed)
              Reveal(
                delay: Duration(milliseconds: 90 * i),
                child: GlassSurface(
                  radius: Radii.xl,
                  padding: const EdgeInsets.all(Space.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GradientIcon(d.icon, gradient: d.gradient, size: 52),
                      const SizedBox(height: Space.xl),
                      Text(d.label, style: NTType.title2.copyWith(color: p.textPrimary)),
                      const SizedBox(height: Space.sm),
                      Text(d.blurb, style: NTType.callout.copyWith(color: p.textSecondary, height: 1.5)),
                      const SizedBox(height: Space.xl),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final f in _features[d]!)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: d.gradient.first.withValues(alpha: p.isDark ? 0.16 : 0.13),
                              ),
                              child: Text(
                                f,
                                style: NTType.caption.copyWith(color: p.ink(d.gradient.first), fontWeight: FontWeight.w600),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  static const _steps = [
    (CupertinoIcons.gamecontroller_fill, 'Play for four minutes', 'Four short games a day, rotating. Each takes about a minute.'),
    (CupertinoIcons.moon_zzz_fill, 'Log your sleep', 'A 20-second morning log — or Bedside Mode, using your phone’s motion sensor.'),
    (CupertinoIcons.waveform_path_ecg, 'Learn your normal', 'Over 14 days NeuroTrack builds a baseline that belongs to you alone.'),
    (CupertinoIcons.bell_fill, 'Notice change', 'Lasting drift from your own normal appears as a gentle “worth monitoring” note.'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    const gradients = [NTColors.tileIris, NTColors.tileSky, NTColors.tileMint, NTColors.tileWarm];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(eyebrow: 'How it works', title: 'A few calm minutes a day.'),
        const SizedBox(height: Space.huge),
        _Columns(
          minWidth: 220,
          gap: Space.lg,
          children: [
            for (final (i, (icon, title, body)) in _steps.indexed)
              Reveal(
                delay: Duration(milliseconds: 80 * i),
                child: GlassSurface(
                  radius: Radii.lg,
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientIcon(icon, gradient: gradients[i], size: 40),
                          const Spacer(),
                          Text('0${i + 1}', style: NTType.metricSmall.copyWith(color: p.textTertiary.withValues(alpha: 0.7))),
                        ],
                      ),
                      const SizedBox(height: Space.lg),
                      Text(title, style: NTType.headline.copyWith(color: p.textPrimary)),
                      const SizedBox(height: Space.xs),
                      Text(
                        body,
                        style: NTType.subhead.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Tasks extends StatelessWidget {
  const _Tasks({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'The tasks',
          title: 'Six one-minute games, grounded in research.',
          body:
              'Each one measures something researchers already study in early neurodegeneration — '
              'from finger-tapping rhythm to working memory.',
        ),
        const SizedBox(height: Space.huge),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 3 : 2;
            const gap = Space.lg;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (i, g) in Games.all.indexed)
                  SizedBox(
                    width: w,
                    child: Reveal(
                      delay: Duration(milliseconds: 60 * i),
                      child: GameTile(game: g, aspectRatio: cols == 3 ? 1.35 : 0.95, onTap: onTap),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Research extends StatelessWidget {
  const _Research();

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    const cards = [
      (
        CupertinoIcons.doc_text_search,
        NTColors.tileSky,
        'Public labelled data',
        'Typing patterns from people with Parkinson’s (PhysioNet neuroQWERTY) and walking patterns from Alzheimer’s '
            'accelerometer studies give the movement signals a real-world reference.',
      ),
      (
        CupertinoIcons.person_3_fill,
        NTColors.tileIris,
        'Personal baselines',
        '30–50 healthy volunteers play over several weeks to test whether the combined signal is steadier than any '
            'single domain.',
      ),
      (
        CupertinoIcons.globe,
        NTColors.tileMint,
        'Grounded in India',
        'Tasks are informed by mindLAMP pilots in Bangalore and Bhopal and by LASI, India’s national study of ageing '
            'and cognition — not Western norms alone.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          eyebrow: 'The research',
          title: 'Earlier signals, before irreversible change.',
          body:
              'Parkinson’s, Alzheimer’s and multiple sclerosis change the brain for years before diagnosis. '
              'A reliable way to notice early behavioural change is the first step toward earlier care — and '
              'toward trials that can still make a difference.',
        ),
        const SizedBox(height: Space.huge),
        Reveal(
          child: SizedBox(
            width: double.infinity,
            child: NTBanner(
              gradient: NTColors.bannerExperiment,
              eyebrow: 'The experiment',
              title: 'Is one signal ever enough?',
              body:
                  'We test whether combining sleep, movement and cognition predicts meaningful personal change better '
                  'than any single domain — and whether that holds across diseases, or each needs its own signature.',
              art: VennArt(anchor: const Alignment(0.62, -0.05)),
              textWidth: Layout.isWide(context) ? 0.56 : 0.9,
              minHeight: 240,
            ),
          ),
        ),
        const SizedBox(height: Space.xl),
        _Columns(
          children: [
            for (final (i, (icon, gradient, title, body)) in cards.indexed)
              Reveal(
                delay: Duration(milliseconds: 90 * i),
                child: GlassSurface(
                  radius: Radii.xl,
                  padding: const EdgeInsets.all(Space.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GradientIcon(icon, gradient: gradient, size: 44),
                      const SizedBox(height: Space.lg),
                      Text(title, style: NTType.title3.copyWith(color: p.textPrimary)),
                      const SizedBox(height: Space.sm),
                      Text(
                        body,
                        style: NTType.subhead.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Privacy extends StatelessWidget {
  const _Privacy();

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final wide = Layout.isWide(context);
    const points = [
      (
        CupertinoIcons.heart_circle_fill,
        'Never a diagnosis',
        'NeuroTrack flags drift from your own baseline. It does not diagnose, treat or predict any disease.',
      ),
      (
        CupertinoIcons.person_crop_circle_fill_badge_checkmark,
        'Your data, your account',
        'Everything is stored in your account. Export it as a spreadsheet or delete it whenever you like.',
      ),
      (
        CupertinoIcons.hand_raised_fill,
        'Sharing is optional',
        'De-identified data reaches the study only if you opt in — and you can change your mind at any time.',
      ),
    ];
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(eyebrow: 'Privacy & care', title: 'Notices change. Never diagnoses.'),
        const SizedBox(height: Space.xxl),
        for (final (i, (icon, title, body)) in points.indexed)
          Reveal(
            delay: Duration(milliseconds: 80 * i),
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.xl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 26, color: p.ink(NTColors.emerald)),
                  const SizedBox(width: Space.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: NTType.headline.copyWith(color: p.textPrimary)),
                        const SizedBox(height: 2),
                        Text(body, style: NTType.callout.copyWith(color: p.textSecondary, height: 1.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    final art = Reveal(
      delay: const Duration(milliseconds: 120),
      child: NTBanner(
        gradient: NTColors.bannerInsights,
        eyebrow: 'Built with care',
        title: 'A gentle nudge, not a verdict.',
        body:
            'When results drift from your normal for a while, you’ll see “worth monitoring” — '
            'a prompt to keep an eye on things, and to talk to a doctor if you’re worried.',
        art: ComboArt([LotusArt(anchor: const Alignment(0.75, 0.2)), ShieldArt(anchor: const Alignment(0.78, 0.05))]),
        textWidth: wide ? 0.62 : 0.86,
        minHeight: 300,
      ),
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          list,
          const SizedBox(height: Space.lg),
          art,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: list),
        const SizedBox(width: Space.huge * 1.5),
        Expanded(child: art),
      ],
    );
  }
}

class _FinalCta extends StatelessWidget {
  const _FinalCta({required this.onSignUp, required this.onSignIn});

  final VoidCallback onSignUp;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final wide = Layout.isWide(context);
    return Reveal(
      child: GlassSurface(
        radius: 40,
        strong: true,
        shadow: true,
        padding: EdgeInsets.symmetric(horizontal: wide ? 64 : Space.xxl, vertical: wide ? 72 : Space.huge),
        child: Column(
          children: [
            const NeuroMark(size: 68),
            const SizedBox(height: Space.xxl),
            Text(
              'Start learning your normal.',
              textAlign: TextAlign.center,
              style: NTType.display.copyWith(color: p.textPrimary, fontSize: wide ? 44 : 32, letterSpacing: wide ? -1.4 : -0.9),
            ),
            const SizedBox(height: Space.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                'Two weeks to a personal baseline. Four minutes a day. Free for study volunteers.',
                textAlign: TextAlign.center,
                style: NTType.body.copyWith(color: p.textSecondary, fontSize: 17),
              ),
            ),
            const SizedBox(height: Space.xxxl),
            Wrap(
              spacing: Space.md,
              runSpacing: Space.md,
              alignment: WrapAlignment.center,
              children: [
                SizedBox(
                  width: 220,
                  child: NTButton(label: 'Create an account', onPressed: onSignUp),
                ),
                SizedBox(
                  width: 160,
                  child: NTButton.glass(label: 'Sign in', onPressed: onSignIn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LandingFooter extends StatelessWidget {
  const _LandingFooter();

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final wide = Layout.isWide(context);
    final inset = wide ? Layout.sideInset(context) : Space.gutter;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.isDark ? Colors.white.withValues(alpha: 0.025) : Colors.white.withValues(alpha: 0.4),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, 48, inset, Space.xxxl + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            const NeuroLockup(markSize: 30),
            const SizedBox(height: Space.md),
            Text(
              'Learns your normal. Notices change.',
              textAlign: wide ? TextAlign.start : TextAlign.center,
              style: NTType.callout.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: Space.xxl),
            Container(height: 0.7, color: p.hairline),
            const SizedBox(height: Space.lg),
            Text(
              '© 2026 NeuroTrack · A research screening tool. It does not diagnose, treat or predict any disease. '
              'Informed by PhysioNet neuroQWERTY, mindLAMP and LASI.',
              textAlign: wide ? TextAlign.start : TextAlign.center,
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
