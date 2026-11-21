// Renders the NeuroTrack mark at icon sizes, the adaptive-icon layers and
// the opening animation's stages, for design review.
// Run: flutter test tool/render_logo_sheet_test.dart → build/screenshots/logo_sheet.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/widgets/logo.dart';

void main() {
  test('logo sheet', () async {
    const w = 1400.0, h = 760.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFF2F7F4));
    void mark(double x, double y, double size, {bool background = true, bool fullBleed = false, double ring = 1, double signal = 1, double node = 1, double glow = 1}) {
      canvas.save();
      canvas.translate(x, y);
      NeuroMarkPainter(background: background, fullBleed: fullBleed, ring: ring, signal: signal, node: node, glow: glow).paint(canvas, Size.square(size));
      canvas.restore();
    }

    // Sizes: hero, home-screen icon, list, favicon.
    mark(40, 40, 360);
    mark(440, 40, 180);
    mark(440, 260, 120);
    mark(600, 40, 64);
    mark(600, 120, 48);
    mark(600, 190, 32);
    mark(600, 240, 16);
    // Full-bleed square (what iOS masks), the bare meadow, and the Android
    // adaptive background: the mark scaled into the safe zone with bleed.
    mark(700, 40, 200, fullBleed: true);
    mark(920, 40, 200, fullBleed: true, signal: 0, node: 0);
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(1140, 40, 200, 200));
    canvas.translate(1140 + 28, 40 + 28);
    NeuroMarkPainter(fullBleed: true, bleed: true).paint(canvas, const Size.square(144));
    canvas.restore();
    // Opening animation stages.
    for (var i = 0; i < 6; i++) {
      final t = i / 5;
      double seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
      mark(40 + i * 170.0, 440, 150, ring: seg(0.1, 0.55), signal: seg(0.25, 0.78), node: seg(0.7, 0.92), glow: seg(0.6, 1));
    }
    final image = await recorder.endRecording().toImage(w.round(), h.round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/screenshots')..createSync(recursive: true);
    File('${dir.path}/logo_sheet.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
