// Renders Jugnu (every mood and growth stage) and the Today meadow scene
// (weathers, progress, night, growth) to PNGs for design review.
// Run: flutter test tool/render_companion_test.dart
//   → build/screenshots/companion_sheet.png, build/screenshots/meadow_sheet.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/widgets/companion.dart';
import 'package:neurotrack/core/widgets/meadow_scene.dart';
import 'package:neurotrack/data/models/mood_entry.dart';

void main() {
  test('Companion sheet', () async {
    const cell = 220.0;
    const cols = 6;
    final rows = [
      for (final m in CompanionMood.values) (m, 1.0, false),
      (CompanionMood.happy, 0.0, false),
      (CompanionMood.happy, 0.35, false),
      (CompanionMood.happy, 0.7, false),
      (CompanionMood.happy, 1.0, true),
      (CompanionMood.bright, 1.0, true),
      (CompanionMood.calm, 1.0, true),
    ];
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final height = (rows.length / cols).ceil() * cell;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, cell * cols, 2 * cell),
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9ED3F7), Color(0xFF8CCB6E)]).createShader(Rect.fromLTWH(0, 0, cell * cols, 2 * cell)),
    );
    for (var i = 0; i < rows.length; i++) {
      final (mood, growth, lit) = rows[i];
      canvas.save();
      canvas.translate((i % cols) * cell + 20, (i ~/ cols) * cell + 20);
      CompanionPainter(mood: mood, growth: growth, lit: lit).paint(canvas, const Size.square(cell - 40));
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage((cell * cols).round(), height.round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/screenshots')..createSync(recursive: true);
    File('${dir.path}/companion_sheet.png').writeAsBytesSync(data!.buffer.asUint8List());
  });

  test('Meadow sheet', () async {
    const w = 393.0, h = 330.0;
    final cases = [
      (Weather.sunny, 0.0, false, 3, false),
      (Weather.partly, 0.5, false, 8, false),
      (Weather.cloudy, 0.0, false, 12, false),
      (Weather.rainy, 0.0, false, 16, false),
      (Weather.stormy, 0.33, false, 20, false),
      (Weather.rainy, 1.0, true, 20, false),
      (null, 0.0, false, 0, true),
      (Weather.partly, 0.5, false, 9, true),
      (Weather.rainy, 0.3, false, 20, true),
    ];
    const cols = 3;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (var i = 0; i < cases.length; i++) {
      final (weather, clearing, rainbow, days, night) = cases[i];
      canvas.save();
      canvas.translate((i % cols) * (w + 10), (i ~/ cols) * (h + 10));
      canvas.clipRect(const Rect.fromLTWH(0, 0, w, h));
      MeadowPainter(
        weather: weather,
        clearing: clearing,
        rainbow: rainbow,
        days: days,
        night: night,
        companionX: 0.5,
        animation: const AlwaysStoppedAnimation(0.3),
      ).paint(canvas, const Size(w, h));
      final size = h * 0.32;
      canvas.translate(w * 0.5 - size / 2, MeadowPainter.frontTop(0.5) * h - size * 0.93);
      CompanionPainter(mood: CompanionMood.fromWeather(weather), growth: (days / 14).clamp(0, 1), lit: days >= 15).paint(canvas, Size.square(size));
      canvas.restore();
    }
    final rows = (cases.length / cols).ceil();
    final image = await recorder.endRecording().toImage(((w + 10) * cols).round(), ((h + 10) * rows).round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/screenshots/meadow_sheet.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}
