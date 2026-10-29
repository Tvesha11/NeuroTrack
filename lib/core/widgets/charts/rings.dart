import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import '../../theme/tokens.dart';

class RingData {
  const RingData(this.value, this.gradient);
  final double value;
  final List<Color> gradient;
}

/// Concentric activity rings — one per domain — that sweep in on appear and
/// animate between values.
class ActivityRings extends StatelessWidget {
  const ActivityRings({super.key, required this.rings, this.size = 128, this.stroke = 14, this.gap = 4, this.center, this.animate = true});

  final List<RingData> rings;
  final double size;
  final double stroke;
  final double gap;
  final Widget? center;

  /// Disable for values that change every frame (timers).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final target = [for (final r in rings) r.value.clamp(0.0, 1.0)];
    CustomPaint paint(List<double> values, Widget? child) => CustomPaint(
          size: Size.square(size),
          painter: _RingsPainter(
            values: values,
            gradients: [for (final r in rings) r.gradient],
            stroke: stroke,
            gap: gap,
            trackAlpha: p.isDark ? 0.2 : 0.16,
          ),
          child: child,
        );
    final body = SizedBox.square(dimension: size, child: Center(child: center));
    if (!animate) return paint(target, body);
    return Semantics(
      label: 'Progress rings',
      value: [for (final v in target) '${(v * 100).round()} percent'].join(', '),
      child: TweenAnimationBuilder<List<double>>(
        tween: _ListTween(begin: List.filled(rings.length, 0), end: target),
        duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 1400),
        curve: Motion.emphasized,
        builder: (context, values, child) => paint(values, child),
        child: body,
      ),
    );
  }
}

class _ListTween extends Tween<List<double>> {
  _ListTween({required super.begin, required super.end});

  @override
  List<double> lerp(double t) {
    final b = begin!;
    final e = end!;
    return [for (var i = 0; i < e.length; i++) (i < b.length ? b[i] : 0) + (e[i] - (i < b.length ? b[i] : 0)) * t];
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.values, required this.gradients, required this.stroke, required this.gap, required this.trackAlpha});

  final List<double> values;
  final List<List<Color>> gradients;
  final double stroke;
  final double gap;
  final double trackAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < values.length; i++) {
      final r = size.width / 2 - stroke / 2 - i * (stroke + gap);
      if (r <= 0) break;
      final g = gradients[i];
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = g.first.withValues(alpha: trackAlpha),
      );
      final sweep = values[i] * 2 * math.pi;
      if (sweep <= 0.001) continue;
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            colors: g,
            endAngle: math.max(sweep, 0.01),
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(rect),
      );
      // Apple-style end cap with a soft shadow for depth.
      final end = c + Offset(math.cos(-math.pi / 2 + sweep), math.sin(-math.pi / 2 + sweep)) * r;
      final tangent = Offset(math.cos(sweep), math.sin(sweep));
      canvas.drawCircle(
        end + tangent * 1.5,
        stroke / 2,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawCircle(end, stroke / 2, Paint()..color = g.last);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => true;
}

/// Single progress ring with a gradient sweep.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.gradient, this.size = 64, this.stroke = 8, this.center, this.animate = true});

  final double value;
  final List<Color> gradient;
  final double size;
  final double stroke;
  final Widget? center;
  final bool animate;

  @override
  Widget build(BuildContext context) =>
      ActivityRings(rings: [RingData(value, gradient)], size: size, stroke: stroke, center: center, animate: animate);
}
