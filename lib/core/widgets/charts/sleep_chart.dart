import 'package:flutter/material.dart';

import '../../../data/models/sleep_entry.dart';
import '../../theme/palette.dart';
import '../../theme/typography.dart';
import '../../utils/dates.dart';

/// Apple Health-style sleep chart: one capsule per night spanning bedtime to
/// wake time on a 8 pm → noon axis.
class SleepRangeChart extends StatelessWidget {
  const SleepRangeChart({super.key, required this.nights, required this.today, this.days = 7, this.height = 200});

  final List<SleepEntry> nights;
  final DateTime today;
  final int days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final byDay = {for (final n in nights) Dates.key(n.wakeTime): n};
    final slots = [
      for (var i = days - 1; i >= 0; i--) DateTime(today.year, today.month, today.day - i),
    ];
    return Semantics(
      label: 'Sleep times for the last $days nights',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SleepPainter(slots, byDay, context.nt)),
      ),
    );
  }
}

class _SleepPainter extends CustomPainter {
  _SleepPainter(this.slots, this.byDay, this.p);

  final List<DateTime> slots;
  final Map<String, SleepEntry> byDay;
  final NTPalette p;

  static const _span = 16 * 60.0; // 20:00 → 12:00

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(44, 8, size.width - 4, size.height - 24);
    double y(double minutes) => plot.top + (minutes.clamp(0, _span) / _span) * plot.height;
    final label = NTType.caption.copyWith(color: p.textTertiary, fontSize: 11);

    for (final (m, text) in const [(60.0, '9 pm'), (240.0, '12 am'), (420.0, '3 am'), (600.0, '6 am'), (780.0, '9 am')]) {
      final yy = y(m);
      canvas.drawLine(Offset(plot.left, yy), Offset(plot.right, yy), Paint()..color = p.hairline..strokeWidth = 0.7);
      final tp = TextPainter(text: TextSpan(text: text, style: label), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(plot.left - tp.width - 8, yy - tp.height / 2));
    }

    final slotW = plot.width / slots.length;
    final barW = (slotW * 0.42).clamp(8.0, 20.0);
    for (var i = 0; i < slots.length; i++) {
      final day = slots[i];
      final cx = plot.left + slotW * (i + 0.5);
      final isToday = i == slots.length - 1;
      final dayLabel = TextPainter(
        text: TextSpan(
          text: Dates.weekdayLetter(day),
          style: label.copyWith(
            color: isToday ? p.textPrimary : p.textTertiary,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      dayLabel.paint(canvas, Offset(cx - dayLabel.width / 2, plot.bottom + 8));

      final n = byDay[Dates.key(day)];
      if (n == null) {
        canvas.drawCircle(Offset(cx, y(_span / 2)), 2.5, Paint()..color = p.textTertiary.withValues(alpha: 0.4));
        continue;
      }
      final origin = DateTime(day.year, day.month, day.day - 1, 20);
      final top = y(n.bedtime.difference(origin).inMinutes.toDouble());
      final bottom = y(n.wakeTime.difference(origin).inMinutes.toDouble());
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - barW / 2, top, cx + barW / 2, bottom < top + barW ? top + barW : bottom),
        Radius.circular(barW / 2),
      );
      if (isToday) {
        canvas.drawRRect(
          rect.inflate(3),
          Paint()
            ..color = NTColors.lavender.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: NTColors.sleep,
          ).createShader(rect.outerRect),
      );
    }
  }

  @override
  bool shouldRepaint(_SleepPainter old) => true;
}
