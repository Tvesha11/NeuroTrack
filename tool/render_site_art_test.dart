// Renders Jugnu on a transparent background for the website's static pages
// (privacy policy and account deletion, in web/), so they carry the same
// companion the app draws in code.
// Run: flutter test tool/render_site_art_test.dart   → web/site/img/jugnu-*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/widgets/companion.dart';

void main() {
  test('Site art', () async {
    const size = 360.0;
    for (final (name, mood) in [('happy', CompanionMood.happy), ('calm', CompanionMood.calm)]) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      // Full glow, wings mid-flutter. Not `lit`: that adds sparkles, which read as the generic AI flare.
      CompanionPainter(mood: mood, growth: 1, lit: false, flutter: 0.4, pulse: 0.6).paint(canvas, const Size.square(size));
      final image = await recorder.endRecording().toImage(size.round(), size.round());
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('web/site/img')..createSync(recursive: true);
      File('${dir.path}/jugnu-$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    }
  });
}
