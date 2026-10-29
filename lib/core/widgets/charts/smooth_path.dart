import 'dart:math' as math;
import 'dart:ui';

/// Monotone cubic interpolation (Fritsch–Carlson): smooth like a spline but
/// never overshoots, so a curve can't invent peaks the data doesn't have.
Path smoothPath(List<Offset> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts.first.dx, pts.first.dy);
  if (pts.length == 1) return path;
  if (pts.length == 2) return path..lineTo(pts[1].dx, pts[1].dy);

  final n = pts.length;
  final dx = [for (var i = 0; i < n - 1; i++) pts[i + 1].dx - pts[i].dx];
  final slope = [for (var i = 0; i < n - 1; i++) dx[i] == 0 ? 0.0 : (pts[i + 1].dy - pts[i].dy) / dx[i]];
  final m = List<double>.filled(n, 0);
  m[0] = slope[0];
  m[n - 1] = slope[n - 2];
  for (var i = 1; i < n - 1; i++) {
    m[i] = slope[i - 1] * slope[i] <= 0 ? 0 : (slope[i - 1] + slope[i]) / 2;
  }
  for (var i = 0; i < n - 1; i++) {
    if (slope[i] == 0) {
      m[i] = 0;
      m[i + 1] = 0;
      continue;
    }
    final a = m[i] / slope[i];
    final b = m[i + 1] / slope[i];
    final s = a * a + b * b;
    if (s > 9) {
      final t = 3 / math.sqrt(s);
      m[i] = t * a * slope[i];
      m[i + 1] = t * b * slope[i];
    }
  }
  for (var i = 0; i < n - 1; i++) {
    final h = dx[i];
    path.cubicTo(
      pts[i].dx + h / 3, pts[i].dy + m[i] * h / 3,
      pts[i + 1].dx - h / 3, pts[i + 1].dy - m[i + 1] * h / 3,
      pts[i + 1].dx, pts[i + 1].dy,
    );
  }
  return path;
}

/// Draws a dashed horizontal line.
void dashedLine(Canvas canvas, Offset a, Offset b, Paint paint, {double dash = 4, double gap = 4}) {
  final total = (b - a).distance;
  final dir = (b - a) / total;
  var d = 0.0;
  while (d < total) {
    final end = math.min(d + dash, total);
    canvas.drawLine(a + dir * d, a + dir * end, paint);
    d = end + gap;
  }
}
