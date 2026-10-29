import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/services/baseline_engine.dart';
import '../../theme/palette.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../utils/dates.dart';
import '../../utils/haptics.dart';
import '../glass.dart';
import 'smooth_path.dart';

/// Interactive time-series chart with a shaded "your normal" band, an
/// optional threshold line, and the learning period marked. Touch and drag
/// to scrub through days.
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.colors,
    required this.describe,
    this.height = 196,
    this.band,
    this.bandLabel,
    this.centerLine,
    this.threshold,
    this.thresholdLabel,
    this.learningEnd,
    this.minY,
    this.maxY,
    this.emptyMessage = 'Play a few sessions to see your trend here.',
  });

  final List<Observation> points;
  final List<Color> colors;
  final String Function(Observation) describe;
  final double height;
  final (double, double)? band;
  final String? bandLabel;
  final double? centerLine;
  final double? threshold;
  final String? thresholdLabel;
  final DateTime? learningEnd;
  final double? minY;
  final double? maxY;
  final String emptyMessage;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _active;

  void _pick(Offset local, _Layout layout) {
    if (widget.points.isEmpty) return;
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < widget.points.length; i++) {
      final d = (layout.x(widget.points[i].time) - local.dx).abs();
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best != _active) {
      Haptics.selection();
      setState(() => _active = best);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    if (widget.points.length < 2) {
      return SizedBox(
        height: widget.height * 0.6,
        child: Center(
          child: Text(widget.emptyMessage, textAlign: TextAlign.center, style: NTType.footnote.copyWith(color: p.textSecondary)),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _Layout(Size(constraints.maxWidth, widget.height), widget);
          final active = _active != null && _active! < widget.points.length ? _active : null;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _pick(d.localPosition, layout),
            onHorizontalDragStart: (d) => _pick(d.localPosition, layout),
            onHorizontalDragUpdate: (d) => _pick(d.localPosition, layout),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _TrendPainter(widget, layout, p, active)),
                ),
                if (active != null) _tooltip(context, layout, widget.points[active], constraints.maxWidth),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tooltip(BuildContext context, _Layout layout, Observation o, double width) {
    final p = context.nt;
    const w = 168.0;
    final double left = (layout.x(o.time) - w / 2).clamp(0.0, math.max(0.0, width - w)).toDouble();
    return Positioned(
      left: left,
      top: -Space.sm,
      width: w,
      child: IgnorePointer(
        child: GlassSurface(
          radius: Radii.sm,
          strong: true,
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Dates.shortDate(o.time), style: NTType.caption.copyWith(color: p.textSecondary)),
              Text(widget.describe(o), style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Layout {
  _Layout(this.size, TrendChart w) {
    plot = Rect.fromLTRB(4, 44, size.width - 4, size.height - 22);
    t0 = w.points.first.time.millisecondsSinceEpoch.toDouble();
    final t1 = w.points.last.time.millisecondsSinceEpoch.toDouble();
    span = math.max(1, t1 - t0);
    final values = [
      for (final o in w.points) o.value,
      if (w.band != null) ...[w.band!.$1, w.band!.$2],
      ?w.threshold,
      ?w.centerLine,
    ];
    var a = values.reduce(math.min);
    var b = values.reduce(math.max);
    final pad = math.max((b - a) * 0.12, 1e-6);
    lo = w.minY ?? a - pad;
    hi = w.maxY ?? b + pad;
    if (hi - lo < 1e-9) {
      hi += 1;
      lo -= 1;
    }
  }

  final Size size;
  late final Rect plot;
  late final double t0;
  late final double span;
  late double lo;
  late double hi;

  double x(DateTime t) => plot.left + (t.millisecondsSinceEpoch - t0) / span * plot.width;
  double y(double v) => plot.bottom - ((v.clamp(lo, hi) - lo) / (hi - lo)) * plot.height;
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.w, this.l, this.p, this.active);

  final TrendChart w;
  final _Layout l;
  final NTPalette p;
  final int? active;

  void _text(Canvas canvas, String s, Offset at, TextStyle style, {TextAlign align = TextAlign.left, bool backing = false}) {
    final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
    final dx = switch (align) {
      TextAlign.right => at.dx - tp.width,
      TextAlign.center => at.dx - tp.width / 2,
      _ => at.dx,
    };
    if (backing) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(dx - 6, at.dy - 2, tp.width + 12, tp.height + 4), const Radius.circular(8)),
        Paint()..color = p.bg.withValues(alpha: 0.72),
      );
    }
    tp.paint(canvas, Offset(dx, at.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = l.plot;
    final caption = NTType.caption.copyWith(color: p.textTertiary, fontSize: 11);

    // Learning period.
    final le = w.learningEnd;
    if (le != null && le.millisecondsSinceEpoch > l.t0) {
      final xe = math.min(l.x(le), plot.right);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(plot.left, plot.top - 8, xe, plot.bottom), const Radius.circular(10)),
        Paint()..color = p.textPrimary.withValues(alpha: p.isDark ? 0.04 : 0.035),
      );
      if (xe - plot.left > 60) _text(canvas, 'Learning', Offset(plot.left + 8, plot.top - 4), caption);
    }

    // Normal band.
    if (w.band != null) {
      final r = Rect.fromLTRB(plot.left, l.y(w.band!.$2), plot.right, l.y(w.band!.$1));
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(8)),
        Paint()..color = w.colors.first.withValues(alpha: p.isDark ? 0.14 : 0.12),
      );
      if (w.bandLabel != null) {
        _text(canvas, w.bandLabel!, Offset(plot.right - 10, r.bottom - 18),
            caption.copyWith(color: p.ink(w.colors.first), fontWeight: FontWeight.w600), align: TextAlign.right, backing: true);
      }
    }
    if (w.centerLine != null) {
      final yy = l.y(w.centerLine!);
      dashedLine(canvas, Offset(plot.left, yy), Offset(plot.right, yy),
          Paint()..color = p.textSecondary.withValues(alpha: 0.45)..strokeWidth = 1);
    }
    if (w.threshold != null) {
      final yy = l.y(w.threshold!);
      final ink = p.ink(NTColors.monitor);
      dashedLine(canvas, Offset(plot.left, yy), Offset(plot.right, yy),
          Paint()..color = NTColors.monitor.withValues(alpha: 0.7)..strokeWidth = 1.2);
      if (w.thresholdLabel != null) {
        _text(canvas, w.thresholdLabel!, Offset(plot.right - 10, yy - 18), caption.copyWith(color: ink, fontWeight: FontWeight.w600), align: TextAlign.right, backing: true);
      }
    }

    final pts = [for (final o in w.points) Offset(l.x(o.time), l.y(o.value))];
    final line = smoothPath(pts);
    final area = Path.from(line)
      ..lineTo(pts.last.dx, plot.bottom)
      ..lineTo(pts.first.dx, plot.bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [w.colors.last.withValues(alpha: p.isDark ? 0.22 : 0.14), w.colors.last.withValues(alpha: 0)],
        ).createShader(plot),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(colors: w.colors).createShader(plot),
    );

    for (var i = 0; i < pts.length; i++) {
      final over = w.threshold != null && w.points[i].value >= w.threshold!;
      final c = over ? NTColors.monitor : w.colors.last;
      final isLast = i == pts.length - 1;
      canvas.drawCircle(pts[i], isLast ? 5 : 2.8, Paint()..color = c);
      if (isLast) canvas.drawCircle(pts[i], 2.2, Paint()..color = Colors.white);
    }

    if (active != null) {
      final a = pts[active!];
      canvas.drawLine(Offset(a.dx, plot.top - 6), Offset(a.dx, plot.bottom),
          Paint()..color = p.textPrimary.withValues(alpha: 0.28)..strokeWidth = 1);
      canvas.drawCircle(a, 9, Paint()..color = w.colors.last.withValues(alpha: 0.25));
      canvas.drawCircle(a, 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(a, 3.5, Paint()..color = w.colors.last);
    }

    final y0 = plot.bottom + 6;
    _text(canvas, Dates.shortDate(w.points.first.time), Offset(plot.left, y0), caption);
    _text(canvas, Dates.shortDate(w.points.last.time), Offset(plot.right, y0), caption, align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}
