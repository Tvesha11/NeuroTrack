import 'package:flutter/painting.dart';

/// Type scale modelled on Apple's Dynamic Type roles.
/// Outfit carries display moments and numbers; Inter carries reading text.
abstract final class NTType {
  static const String displayFamily = 'Outfit';
  static const String textFamily = 'Inter';

  static const display = TextStyle(
      fontFamily: displayFamily, fontSize: 44, fontWeight: FontWeight.w700, height: 1.04, letterSpacing: -1.4);
  static const largeTitle = TextStyle(
      fontFamily: displayFamily, fontSize: 34, fontWeight: FontWeight.w700, height: 1.1, letterSpacing: -0.9);
  static const title1 = TextStyle(
      fontFamily: displayFamily, fontSize: 28, fontWeight: FontWeight.w700, height: 1.14, letterSpacing: -0.6);
  static const title2 = TextStyle(
      fontFamily: displayFamily, fontSize: 22, fontWeight: FontWeight.w600, height: 1.2, letterSpacing: -0.35);
  static const title3 = TextStyle(
      fontFamily: textFamily, fontSize: 19, fontWeight: FontWeight.w600, height: 1.26, letterSpacing: -0.35);
  static const headline = TextStyle(
      fontFamily: textFamily, fontSize: 17, fontWeight: FontWeight.w600, height: 1.3, letterSpacing: -0.3);
  static const body = TextStyle(
      fontFamily: textFamily, fontSize: 16, fontWeight: FontWeight.w400, height: 1.46, letterSpacing: -0.2);
  static const callout = TextStyle(
      fontFamily: textFamily, fontSize: 15, fontWeight: FontWeight.w400, height: 1.42, letterSpacing: -0.15);
  static const subhead = TextStyle(
      fontFamily: textFamily, fontSize: 14, fontWeight: FontWeight.w500, height: 1.36, letterSpacing: -0.1);
  static const footnote = TextStyle(
      fontFamily: textFamily, fontSize: 13, fontWeight: FontWeight.w400, height: 1.38, letterSpacing: -0.05);
  static const caption = TextStyle(
      fontFamily: textFamily, fontSize: 12, fontWeight: FontWeight.w500, height: 1.3);
  static const overline = TextStyle(
      fontFamily: textFamily, fontSize: 11, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: 1.1);
  static const metric = TextStyle(
      fontFamily: displayFamily, fontSize: 40, fontWeight: FontWeight.w600, height: 1.0, letterSpacing: -1.2);
  static const metricSmall = TextStyle(
      fontFamily: displayFamily, fontSize: 24, fontWeight: FontWeight.w600, height: 1.0, letterSpacing: -0.6);

  /// Tabular figures keep timers and counters from jittering.
  static const tabular = [FontFeature.tabularFigures()];
}
