import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../utils/haptics.dart';

/// Wraps any widget with an Apple-like press response: a quick scale-down
/// on touch, spring back on release, and a light haptic tick. With a mouse
/// it lifts gently on hover and shows a pointer; with a keyboard it takes
/// focus, shows a ring and activates on Enter or Space.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.965,
    this.hoverScale = 1.012,
    this.haptic = true,
    this.semanticLabel,
    this.excludeSemantics = false,
    this.focusRadius = 20,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final double hoverScale;
  final bool haptic;
  final String? semanticLabel;
  final bool excludeSemantics;

  /// Corner radius of the keyboard focus ring (match the child's shape).
  final double focusRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;
  bool _focus = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  void _activate() {
    if (widget.haptic) Haptics.selection();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    final scale = _down ? widget.scale : (_hover && enabled ? widget.hoverScale : 1.0);
    Widget child = AnimatedScale(
      scale: scale,
      duration: _down ? const Duration(milliseconds: 90) : const Duration(milliseconds: 260),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: _down ? 0.9 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
    if (_focus) {
      child = CustomPaint(
        foregroundPainter: _FocusRing(color: context.nt.accent, radius: widget.focusRadius),
        child: child,
      );
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.excludeSemantics,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          onTap: widget.onTap == null ? null : _activate,
          onLongPress: widget.onLongPress,
          child: child,
        ),
      ),
    );
  }
}

class _FocusRing extends CustomPainter {
  const _FocusRing({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(3);
    final r = radius.clamp(0.0, rect.shortestSide / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(r + 3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_FocusRing old) => old.color != color || old.radius != radius;
}
