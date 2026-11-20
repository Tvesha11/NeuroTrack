import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the app's real fonts (Inter, Nunito, Outfit, Cupertino icons) so widget
/// tests lay text out as it appears on devices, rather than with the
/// test font whose glyphs are all full-width boxes.
Future<void> loadAppFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  const weights = ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'];
  await family('Inter', [for (final w in weights) 'assets/fonts/Inter-$w.ttf']);
  await family('Outfit', [for (final w in weights) 'assets/fonts/Outfit-$w.ttf']);
  await family('Nunito', [for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) 'assets/fonts/Nunito-$w.ttf']);
  final home = Platform.environment['HOME'];
  final cache = Directory('$home/.pub-cache/hosted/pub.dev');
  if (cache.existsSync()) {
    final icons = cache.listSync().whereType<Directory>().where((d) => d.path.contains('cupertino_icons-'));
    if (icons.isNotEmpty) {
      await family('packages/cupertino_icons/CupertinoIcons', ['${icons.first.path}/assets/CupertinoIcons.ttf']);
    }
  }
}
