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
      // Android adaptive icon: launchers show only the centre ~2/3 and may
      // zoom, so the whole scene goes in the background layer, scaled into
      // the safe zone over a full-size meadow; the foreground stays empty.
      await save('app_icon_background.png', await renderMarkPng(1024, backdrop: true, scale: 0.72));
      await save('app_icon_foreground.png', await renderMarkPng(1024, transparent: true));
      // Native splash: squircle tile.
      await save('splash_logo.png', await renderMarkPng(768, fullBleed: false, background: true, scale: 0.72));
      // Android 12+ splash icon is masked to the centre circle (2/3 wide).
      await save('splash_android12.png', await renderMarkPng(1152, backdrop: true, scale: 0.68));
      // Marketing / README.
      await save('logo.png', await renderMarkPng(1024, fullBleed: false, background: true));
    });
  });
}
