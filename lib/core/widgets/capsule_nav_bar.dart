import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../utils/haptics.dart';
import 'glass.dart';

class NavDestination {
  const NavDestination({required this.icon, required this.activeIcon, required this.label, required this.tint});

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final List<Color> tint;
}

/// Floating liquid-glass tab bar. Its body is nearly clear: whatever scrolls
/// underneath is frosted by the backdrop blur and shows through, tinted.
/// The selection lens stretches toward its destination (leading edge first,
/// trailing edge catching up) and swells slightly mid-flight, like a droplet.
///
/// [inline] is the website variant used in the top bar: shorter, with icon
/// and label side by side. An [index] outside the destinations hides the
/// lens (e.g. when the profile, reached from the avatar, is showing).
class CapsuleNavBar extends StatefulWidget {
  const CapsuleNavBar({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelect,
    this.inline = false,
  });

  final List<NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;
  final bool inline;

  @override
  State<CapsuleNavBar> createState() => _CapsuleNavBarState();
}

class _CapsuleNavBarState extends State<CapsuleNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 560))
    ..value = 1;
  late int _to = _valid(widget.index) ? widget.index : 0;
  late double _fromL = _to.toDouble();
  late double _fromR = _to + 1.0;

  static const _lead = Interval(0, 0.62, curve: Curves.easeOutCubic);
  static const _lag = Interval(0.16, 1, curve: Curves.easeOutCubic);

  bool _valid(int i) => i >= 0 && i < widget.destinations.length;

  (double, double) _edgesAt(double t) {
    final toL = _to.toDouble();
    final toR = _to + 1.0;
    final right = toL >= _fromL;
    final lead = _lead.transform(t);
    final lag = _lag.transform(t);
    return (
      _fromL + (toL - _fromL) * (right ? lag : lead),
      _fromR + (toR - _fromR) * (right ? lead : lag),
    );
  }

  @override
  void didUpdateWidget(CapsuleNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index || !_valid(widget.index)) return;
    if (!_valid(oldWidget.index)) {
      // Appearing from "nothing selected": drop in place, no stretch.
      _to = widget.index;
      _fromL = _to.toDouble();
      _fromR = _to + 1.0;
      _c.value = 1;
      return;
    }
    final (l, r) = _edgesAt(_c.value);
    _fromL = l;
    _fromR = r;
    _to = widget.index;
    if (context.reduceMotion) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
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
    final inline = widget.inline;
    final height = inline ? 48.0 : Chrome.navBarHeight;
    final pad = inline ? 4.0 : 6.0;
    final bar = SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = (constraints.maxWidth - pad * 2) / widget.destinations.length;
          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedOpacity(
                opacity: _valid(widget.index) ? 1 : 0,
                duration: Motion.fast,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final (l, r) = _edgesAt(_c.value);
                    final swell = math.sin(_c.value * math.pi) * (inline ? 2 : 3);
                    final tint = widget.destinations[_to].tint;
                    final h = height - pad * 2 + swell;
                    return Stack(
                      children: [
                        Positioned(
                          left: pad + l * slot,
                          width: (r - l) * slot,
                          top: pad - swell / 2,
                          height: h,
                          child: _Lens(tint: tint, height: h, dark: p.isDark),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.destinations.length; i++)
                      Expanded(
                        child: _NavButton(
                          destination: widget.destinations[i],
                          selected: i == widget.index,
                          inline: inline,
                          onTap: () {
                            if (i != widget.index) {
                              Haptics.selection();
                              widget.onSelect(i);
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    // Floating capsule: frosted, nearly clear. The inline variant already
    // sits on the frosted top bar, so it only needs a soft glass track.
    return inline
        ? GlassSurface(radius: height / 2, strong: false, child: bar)
        : GlassSurface(radius: height / 2, blur: 26, clear: true, shadow: true, child: bar);
  }
}

/// The glossy droplet that marks the selected tab.
class _Lens extends StatelessWidget {
  const _Lens({required this.tint, required this.height, required this.dark});

  final List<Color> tint;
  final double height;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [tint.first.withValues(alpha: 0.42), tint.last.withValues(alpha: 0.24)]
              : [Colors.white.withValues(alpha: 0.96), Color.alphaBlend(tint.last.withValues(alpha: 0.16), Colors.white)],
        ),
        shadows: [
          BoxShadow(color: tint.first.withValues(alpha: dark ? 0.4 : 0.28), blurRadius: 18, spreadRadius: -5),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: radius,
        child: CustomPaint(
          painter: GlossPainter(
            gloss: Colors.white.withValues(alpha: dark ? 0.18 : 0.7),
            shade: dark ? Colors.black.withValues(alpha: 0.1) : tint.first.withValues(alpha: 0.06),
          ),
          foregroundPainter: GlassRimPainter(
            borderRadius: radius,
            color: Colors.white.withValues(alpha: dark ? 0.65 : 1),
            border: dark ? Colors.white.withValues(alpha: 0.14) : tint.first.withValues(alpha: 0.14),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton({required this.destination, required this.selected, required this.inline, required this.onTap});

  final NavDestination destination;
  final bool selected;
  final bool inline;
  final VoidCallback onTap;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final d = widget.destination;
    final selected = widget.selected;
    final size = widget.inline ? 19.0 : 23.0;
    final Widget icon = selected
        ? (p.isDark
            ? ShaderMask(
                shaderCallback: (r) => LinearGradient(
                  colors: [for (final c in d.tint) Color.lerp(c, Colors.white, 0.3)!],
                ).createShader(r),
                child: Icon(d.activeIcon, size: size, color: Colors.white),
              )
            : Icon(d.activeIcon, size: size, color: p.ink(d.tint.first)))
        : Icon(d.icon, size: size, color: _hover ? p.textPrimary : p.textSecondary);

    final animatedIcon = AnimatedScale(
      scale: selected ? 1.08 : 1,
      duration: Motion.normal,
      curve: Motion.spring,
      child: AnimatedSwitcher(duration: Motion.fast, child: KeyedSubtree(key: ValueKey(selected), child: icon)),
    );
    final label = AnimatedDefaultTextStyle(
      duration: Motion.fast,
      style: widget.inline
          ? NTType.subhead.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected || _hover ? p.textPrimary : p.textSecondary,
            )
          : NTType.caption.copyWith(
              fontSize: 10.5,
              letterSpacing: 0.1,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? p.textPrimary : p.textSecondary,
            ),
      child: Text(d.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: d.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: widget.inline
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [animatedIcon, const SizedBox(width: 7), Flexible(child: label)],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [animatedIcon, const SizedBox(height: 3), label],
                ),
        ),
      ),
    );
  }
}
