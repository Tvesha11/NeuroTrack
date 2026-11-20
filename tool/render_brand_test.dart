// Exports the NeuroTrack brand assets from the same painter the app uses.
// Run: flutter test tool/render_brand_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:neurotrack/core/widgets/logo.dart';

void main() {
  testWidgets('export brand assets', (tester) async {
    await tester.runAsync(() async {
      final dir = Directory('assets/branding')..createSync(recursive: true);
      Future<void> save(String name, List<int> bytes) => File('${dir.path}/$name').writeAsBytes(bytes);

      // iOS / legacy Android / web icon: full-bleed square, the OS masks corners.
      await save('app_icon.png', await renderMarkPng(1024));
      // Android adaptive background: the sky-to-meadow tile alone.
      await save('app_icon_background.png', await renderMarkPng(1024, tileOnly: true));
      // Android adaptive foreground: mark only, inside the 66% safe zone.
      await save('app_icon_foreground.png', await renderMarkPng(1024, fullBleed: false, background: false, scale: 0.62));
      // Native splash: squircle tile.
      await save('splash_logo.png', await renderMarkPng(768, fullBleed: false, background: true, scale: 0.72));
      // Android 12+ splash icon sits in a circle: keep it inside 2/3.
      await save('splash_android12.png', await renderMarkPng(1152, fullBleed: false, background: false, scale: 0.55));
      // Marketing / README.
      await save('logo.png', await renderMarkPng(1024, fullBleed: false, background: true));
    });
  });
}
