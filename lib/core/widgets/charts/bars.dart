import 'package:flutter/cupertino.dart';

import '../../theme/palette.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';

class BarItem {
  const BarItem(this.label, this.value, this.colors, {this.best = false});
  final String label;
  final double? value;
  final List<Color> colors;
  final bool best;
}

/// Horizontal comparison bars (used for the single-domain vs combined test).
class ComparisonBars extends StatelessWidget {
  const ComparisonBars({super.key, required this.items, required this.format, this.bestLabel = 'Best'});

  final List<BarItem> items;
  final String Function(double) format;
  final String bestLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final max = items.map((i) => i.value ?? 0).fold<double>(0, (a, b) => b > a ? b : a);
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    item.label,
                    style: NTType.subhead.copyWith(
                      color: p.textPrimary,
                      fontWeight: item.best ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final frac = item.value == null || max == 0 ? 0.0 : (item.value! / max).clamp(0.04, 1.0);
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: 12,
                            decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.textPrimary.withValues(alpha: 0.07)),
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: frac),
                            duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 900),
                            curve: Motion.emphasized,
                            builder: (context, f, _) => Container(
                              width: c.maxWidth * f,
                              height: 12,
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                gradient: LinearGradient(colors: item.colors),
                                shadows: item.best
                                    ? [BoxShadow(color: item.colors.last.withValues(alpha: 0.45), blurRadius: 10)]
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Text(
                    item.value == null ? '—' : format(item.value!),
                    textAlign: TextAlign.right,
                    style: NTType.subhead.copyWith(
                      color: item.value == null ? p.textTertiary : p.textPrimary,
                      fontFeatures: NTType.tabular,
                    ),
                  ),
                ),
                SizedBox(
                  width: 26,
                  child: item.best
                      ? Semantics(
                          label: bestLabel,
                          child: Icon(CupertinoIcons.star_fill, size: 15, color: p.ink(NTColors.amber)),
                        )
                      : null,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
