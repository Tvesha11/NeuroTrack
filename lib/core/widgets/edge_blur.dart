import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Progressive blur that frosts content as it slides under the floating
/// chrome. Flutter has no variable-radius blur, so stacked bands with
/// increasing sigma approximate one, topped with a soft colour fade.
class EdgeBlur extends StatelessWidget {
  const EdgeBlur.bottom({super.key, required this.height, this.fade = 0.6}) : top = false;
  const EdgeBlur.top({super.key, required this.height, this.fade = 0.5}) : top = true;

  final double height;
  final bool top;
  final double fade;

  static const _sigmas = [1.2, 2.4, 4.5, 8.0];

  @override
  Widget build(BuildContext context) {
    final bg = context.nt.bg;
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            for (var i = 0; i < _sigmas.length; i++)
              Positioned(
                left: 0,
                right: 0,
                top: top ? 0 : height * i / _sigmas.length,
                bottom: top ? height * i / _sigmas.length : 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: _sigmas[i], sigmaY: _sigmas[i]),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: top ? Alignment.bottomCenter : Alignment.topCenter,
                    end: top ? Alignment.topCenter : Alignment.bottomCenter,
                    colors: [bg.withValues(alpha: 0), bg.withValues(alpha: fade)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
