import 'package:flutter/rendering.dart';

/// Paints several illustrations in order, so banners can layer art.
class ComboArt extends CustomPainter {
  ComboArt(this.layers);

  final List<CustomPainter> layers;

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in layers) {
      l.paint(canvas, size);
    }
  }

  @override
  bool shouldRepaint(ComboArt old) => true;
}
