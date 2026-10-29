import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/game_info.dart';
import '../../theme/typography.dart';

/// Tile illustrations for each task, drawn in white on the task gradient.
CustomPainter gameArt(GameId id) => switch (id) {
      GameId.tapTempo => _TapTempoArt(),
      GameId.pathTilt => _PathTiltArt(),
      GameId.keyRhythm => _KeyRhythmArt(),
      GameId.sequenceRecall => _SequenceArt(),
      GameId.symbolSprint => _SymbolArt(),
      GameId.colorClash => _ColorClashArt(),
    };

Paint _stroke(double w, double a) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = Colors.white.withValues(alpha: a);

Paint _fill(double a) => Paint()..color = Colors.white.withValues(alpha: a);

Paint _blur(double a, double s) => Paint()
  ..color = Colors.white.withValues(alpha: a)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, s);

class _TapTempoArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide;
    final y = size.height * 0.56;
    for (final (x, lit) in [(size.width * 0.58, true), (size.width * 0.84, false)]) {
      final c = Offset(x, y);
      for (var i = 3; i >= 1; i--) {
        canvas.drawCircle(c, u * (0.07 + i * 0.045), _stroke(1.2, lit ? 0.32 / i : 0.12));
      }
      if (lit) canvas.drawCircle(c, u * 0.1, _blur(0.5, 10));
      canvas.drawCircle(c, u * 0.075, _fill(lit ? 0.95 : 0.4));
    }
    // Rhythm ticks.
    for (var i = 0; i < 9; i++) {
      final x = size.width * (0.46 + i * 0.055);
      final h = u * (0.05 + (i.isEven ? 0.07 : 0.035));
      canvas.drawLine(Offset(x, size.height * 0.2), Offset(x, size.height * 0.2 + h), _stroke(3, 0.5));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PathTiltArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.62, -10)
      ..cubicTo(size.width * 1.05, size.height * 0.25, size.width * 0.3, size.height * 0.45, size.width * 0.66, size.height * 0.7)
      ..cubicTo(size.width * 0.85, size.height * 0.85, size.width * 0.78, size.height * 0.95, size.width * 0.7, size.height + 10);
    canvas.drawPath(path, _stroke(size.shortestSide * 0.16, 0.16));
    canvas.drawPath(path, _stroke(1.4, 0.6)..strokeWidth = 1.6);
    final ball = Offset(size.width * 0.63, size.height * 0.46);
    canvas.drawCircle(ball, size.shortestSide * 0.09, _blur(0.55, 10));
    canvas.drawCircle(
      ball,
      size.shortestSide * 0.06,
      Paint()
        ..shader = const RadialGradient(center: Alignment(-0.4, -0.4), colors: [Colors.white, Color(0xFFCCFBF1)])
            .createShader(Rect.fromCircle(center: ball, radius: size.shortestSide * 0.06)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _KeyRhythmArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide * 0.085;
    final gap = k * 0.28;
    final origin = Offset(size.width * 0.4, size.height * 0.22);
    const lit = {(0, 2), (1, 4), (2, 1)};
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 6; col++) {
        final o = origin + Offset(col * (k + gap) + row * k * 0.35, row * (k + gap));
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(o.dx, o.dy, k, k), Radius.circular(k * 0.28));
        final on = lit.contains((row, col));
        if (on) canvas.drawRRect(r.inflate(3), _blur(0.5, 6));
        canvas.drawRRect(r, on ? _fill(0.95) : _stroke(1.2, 0.4));
      }
    }
    final y = origin.dy + 3 * (k + gap) + k * 0.4;
    for (var i = 0; i < 7; i++) {
      final w = k * (0.6 + (i * 37 % 5) * 0.18);
      final x = origin.dx + i * k * 0.95;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, 5), const Radius.circular(3)), _fill(0.55));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SequenceArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide * 0.15;
    final gap = cell * 0.22;
    final origin = Offset(size.width - 3 * cell - 2 * gap - size.width * 0.06, size.height * 0.12);
    Offset at(int r, int c) => origin + Offset(c * (cell + gap) + cell / 2, r * (cell + gap) + cell / 2);
    const order = [(0, 1), (1, 2), (2, 0)];
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: at(r, c), width: cell, height: cell), Radius.circular(cell * 0.28));
        final idx = order.indexOf((r, c));
        if (idx >= 0) {
          canvas.drawRRect(rr.inflate(4), _blur(0.45, 8));
          canvas.drawRRect(rr, _fill(0.95));
        } else {
          canvas.drawRRect(rr, _fill(0.16));
        }
      }
    }
    final line = Path()..moveTo(at(0, 1).dx, at(0, 1).dy);
    for (final (r, c) in order.skip(1)) {
      line.lineTo(at(r, c).dx, at(r, c).dy);
    }
    canvas.drawPath(line, _stroke(2, 0.55));
    for (var i = 0; i < order.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: NTType.headline.copyWith(color: const Color(0xFFB4532F), fontSize: cell * 0.42, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final c = at(order[i].$1, order[i].$2);
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SymbolArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide * 0.075;
    void circle(Offset c) => canvas.drawCircle(c, u, _stroke(2.4, 0.85));
    void square(Offset c) => canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: u * 1.8, height: u * 1.8), Radius.circular(u * 0.3)),
        _stroke(2.4, 0.6));
    void tri(Offset c) => canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - u)
          ..lineTo(c.dx + u, c.dy + u * 0.8)
          ..lineTo(c.dx - u, c.dy + u * 0.8)
          ..close(),
        _stroke(2.4, 0.6));
    void diamond(Offset c) => canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - u)
          ..lineTo(c.dx + u, c.dy)
          ..lineTo(c.dx, c.dy + u)
          ..lineTo(c.dx - u, c.dy)
          ..close(),
        _stroke(2.4, 0.5));
    circle(Offset(size.width * 0.56, size.height * 0.22));
    tri(Offset(size.width * 0.86, size.height * 0.3));
    square(Offset(size.width * 0.7, size.height * 0.5));
    diamond(Offset(size.width * 0.52, size.height * 0.58));
    final x = Offset(size.width * 0.86, size.height * 0.62);
    canvas.drawCircle(x, u * 1.7, _blur(0.4, 10));
    canvas.drawCircle(x, u * 1.25, _fill(0.95));
    final arm = u * 0.55;
    final cross = Paint()
      ..color = const Color(0xFFE5486B)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(x + Offset(-arm, -arm), x + Offset(arm, arm), cross);
    canvas.drawLine(x + Offset(arm, -arm), x + Offset(-arm, arm), cross);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ColorClashArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fs = size.shortestSide * 0.16;
    const words = [
      ('BLUE', Color(0xFFFFE066), -0.12, 0.5, 0.16),
      ('RED', Color(0xFFFFFFFF), 0.08, 0.66, 0.42),
      ('GREEN', Color(0xFFFFD1E8), -0.04, 0.46, 0.64),
    ];
    for (final (text, color, angle, x, y) in words) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: NTType.displayFamily,
            fontSize: fs,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: color,
            shadows: [Shadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8, offset: const Offset(0, 3))],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(size.width * x, size.height * y);
      canvas.rotate(angle * math.pi / 2);
      tp.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
