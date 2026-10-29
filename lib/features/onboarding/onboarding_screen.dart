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
import '../../core/widgets/glass.dart';
import '../../core/widgets/pressable.dart';
import '../../state/providers.dart';

class _Page {
  const _Page(this.eyebrow, this.title, this.body, this.gradient, this.art, this.chips);
  final String eyebrow;
  final String title;
  final String body;
  final List<Color> gradient;
  final CustomPainter Function() art;
  final List<String> chips;
}

final _pages = [
  _Page(
    'Personal baseline',
    'Learns your normal',
    'Play a few one-minute games each day. Over two weeks NeuroTrack learns what is typical for you — not for an average person.',
    const [Color(0xFF6A4FD0), Color(0xFF4E55D8), Color(0xFF2F86C8)],
    () => BaselineArt(drift: false),
    const ['Day 1', 'Day 7', 'Day 14'],
  ),
  _Page(
    'Three signals',
    'Sleep, movement and mind — together',
    'Most research watches one signal for one disease. NeuroTrack combines all three to see if together they spot change more reliably.',
    const [Color(0xFF3D3F9E), Color(0xFF246F9E), Color(0xFF1B8A86)],
    () => VennArt(anchor: const Alignment(0.1, 0.05), scale: 1.25),
    const ['Sleep', 'Movement', 'Cognition'],
  ),
  _Page(
    'Early signal',
    'Notices change. Never diagnoses.',
    'When your results drift from your own normal for a while, you’ll see a gentle “worth monitoring” note — a nudge, not a verdict.',
    const [Color(0xFFE79A5B), Color(0xFFD9705E), Color(0xFFB9436A)],
    () => ComboArt([WaveArt(), BaselineArt()]),
    const ['Steady', 'Slight shift', 'Worth monitoring'],
  ),
  _Page(
    'Built for India',
    'Grounded in Indian research. Private by design.',
    'Tasks are informed by mindLAMP pilots in Bangalore and Bhopal and by LASI, India’s national ageing study. Your data stays in your account.',
    const [Color(0xFF155E6B), Color(0xFF3D3F9E), Color(0xFF6A4FD0)],
    () => ComboArt([LotusArt(anchor: const Alignment(0.0, 0.0)), ShieldArt(anchor: const Alignment(0, 0.05))]),
    const ['LASI', 'mindLAMP', 'NIMHANS'],
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => ref.read(settingsProvider.notifier).completeOnboarding();

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(duration: Motion.slow, curve: Motion.emphasized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final safe = MediaQuery.paddingOf(context);
    final last = _index == _pages.length - 1;
    final side = _side(context);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(animate: true)),
          PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _OnboardingPage(page: _pages[i], index: i, controller: _controller),
          ),
          Positioned(
            top: safe.top + Space.sm,
            right: Space.gutter,
            child: AnimatedOpacity(
              opacity: last ? 0 : 1,
              duration: Motion.fast,
              child: Pressable(
                onTap: last ? null : _finish,
                semanticLabel: 'Skip introduction',
                child: GlassSurface(
                  radius: Radii.pill,
                  blur: 16,
                  strong: true,
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 10),
                  child: Text('Skip', style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
          Positioned(
            left: side,
            right: side,
            bottom: safe.bottom + Space.lg,
            child: Column(
              children: [
                _Dots(count: _pages.length, index: _index, colors: _pages[_index].gradient),
                const SizedBox(height: Space.xl),
                NTButton(
                  label: last ? 'Get started' : 'Continue',
                  icon: last ? CupertinoIcons.arrow_right : null,
                  gradient: [_pages[_index].gradient.first, _pages[_index].gradient.last],
                  onPressed: _next,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.page, required this.index, required this.controller});

  final _Page page;
  final int index;
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final safe = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(_side(context), safe.top + 64, _side(context), safe.bottom + 150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (context, child) {
                    final page = controller.hasClients && controller.position.haveDimensions ? controller.page ?? 0 : 0.0;
                    final delta = (page - index).toDouble();
                    return Transform.translate(offset: Offset(delta * -60, 0), child: child);
                  },
                  child: _Illustration(page: page),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.xxxl),
          Text(page.eyebrow.toUpperCase(), style: NTType.overline.copyWith(color: p.ink(page.gradient.first))),
          const SizedBox(height: Space.sm),
          Text(page.title, style: NTType.largeTitle.copyWith(color: p.textPrimary, fontSize: 32)),
          const SizedBox(height: Space.md),
          Text(page.body, style: NTType.body.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.page});

  final _Page page;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(Radii.xl + 4);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: br),
        shadows: [BoxShadow(color: page.gradient.first.withValues(alpha: 0.45), blurRadius: 40, offset: const Offset(0, 20), spreadRadius: -16)],
      ),
      child: ClipRSuperellipse(
        borderRadius: br,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: page.gradient),
              ),
            ),
            CustomPaint(painter: _CenteredArt(page.art())),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.center,
                  colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
            CustomPaint(painter: GlassRimPainter(borderRadius: br, color: Colors.white.withValues(alpha: 0.7), border: Colors.white.withValues(alpha: 0.16))),
            Positioned(
              left: Space.lg,
              bottom: Space.lg,
              right: Space.lg,
              child: Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [for (final c in page.chips) GlassTag(c)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shifts banner art (which favours the right side) toward the centre.
class _CenteredArt extends CustomPainter {
  _CenteredArt(this.art);

  final CustomPainter art;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(-size.width * 0.22, -size.height * 0.04);
    canvas.scale(1.18);
    art.paint(canvas, Size(size.width, size.height * 0.9));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CenteredArt old) => false;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.colors});

  final int count;
  final int index;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Semantics(
      label: 'Page ${index + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Motion.normal,
              curve: Motion.emphasized,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 28 : 8,
              height: 8,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                gradient: i == index ? LinearGradient(colors: colors) : solidGradient(p.textTertiary.withValues(alpha: 0.4)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Phone-width column on tablets.
double _side(BuildContext context) => ((MediaQuery.sizeOf(context).width - 560) / 2).clamp(Space.gutter, double.infinity);
