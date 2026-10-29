import 'package:flutter/material.dart';

import '../../theme/palette.dart';
import 'smooth_path.dart';

/// Compact trend line with a soft area fill and a glowing latest point.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.colors,
    this.height = 42,
    this.strokeWidth = 2.4,
    this.fill = true,
    this.band,
  });

  final List<double> values;
  final List<Color> colors;
  final double height;
  final double strokeWidth;
  final bool fill;

  /// Optional (low, high) range shaded behind the line.
  final (double, double)? band;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _SparkPainter(values, colors, strokeWidth, fill, band, context.nt),
          ),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.colors, this.strokeWidth, this.fill, this.band, this.p);

  final List<double> values;
  final List<Color> colors;
  final double strokeWidth;
  final bool fill;
  final (double, double)? band;
  final NTPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final pad = strokeWidth + 3;
    final area = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);
    if (values.isEmpty) {
      dashedLine(canvas, area.centerLeft, area.centerRight, Paint()..color = p.textTertiary.withValues(alpha: 0.5)..strokeWidth = 1.5);
      return;
    }
    var lo = values.reduce((a, b) => a < b ? a : b);
    var hi = values.reduce((a, b) => a > b ? a : b);
    if (band != null) {
      lo = lo < band!.$1 ? lo : band!.$1;
      hi = hi > band!.$2 ? hi : band!.$2;
    }
    if (hi - lo < 1e-9) {
      hi += 1;
      lo -= 1;
    }
    double y(double v) => area.bottom - (v - lo) / (hi - lo) * area.height;
    final pts = [
      for (var i = 0; i < values.length; i++)
        Offset(values.length == 1 ? area.center.dx : area.left + area.width * i / (values.length - 1), y(values[i])),
    ];

    if (band != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(area.left, y(band!.$2), area.right, y(band!.$1)), const Radius.circular(4)),
        Paint()..color = colors.first.withValues(alpha: 0.1),
      );
    }

    final line = smoothPath(pts);
    if (fill && pts.length > 1) {
      final areaPath = Path.from(line)
        ..lineTo(pts.last.dx, size.height)
        ..lineTo(pts.first.dx, size.height)
        ..close();
      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.last.withValues(alpha: p.isDark ? 0.3 : 0.2), colors.last.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(colors: colors.length > 1 ? colors : [colors.first, colors.first]).createShader(area),
    );
    final last = pts.last;
    canvas.drawCircle(last, strokeWidth * 3, Paint()..color = colors.last.withValues(alpha: 0.25));
    canvas.drawCircle(last, strokeWidth * 1.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      last,
      strokeWidth * 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.9
        ..color = colors.last,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values || old.colors != colors || old.p != p;
}
