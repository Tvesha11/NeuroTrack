import 'package:flutter/painting.dart';

/// Type scale modelled on Apple's Dynamic Type roles.
/// Nunito — rounded, chunky, friendly — carries titles, headings, buttons
/// and numbers; Inter carries reading text, so long copy and research
/// detail stay crisp.
abstract final class NTType {
  static const String displayFamily = 'Nunito';
  static const String textFamily = 'Inter';

  static const display = TextStyle(
      fontFamily: displayFamily, fontSize: 44, fontWeight: FontWeight.w900, height: 1.06, letterSpacing: -1.0);
  static const largeTitle = TextStyle(
      fontFamily: displayFamily, fontSize: 34, fontWeight: FontWeight.w900, height: 1.1, letterSpacing: -0.6);
  static const title1 = TextStyle(
      fontFamily: displayFamily, fontSize: 28, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.4);
  static const title2 = TextStyle(
      fontFamily: displayFamily, fontSize: 22, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -0.2);
  static const title3 = TextStyle(
      fontFamily: displayFamily, fontSize: 19, fontWeight: FontWeight.w800, height: 1.26, letterSpacing: -0.1);
  static const headline = TextStyle(
      fontFamily: displayFamily, fontSize: 17, fontWeight: FontWeight.w800, height: 1.3, letterSpacing: -0.1);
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
      fontFamily: displayFamily, fontSize: 11.5, fontWeight: FontWeight.w900, height: 1.2, letterSpacing: 1.2);
  static const metric = TextStyle(
      fontFamily: displayFamily, fontSize: 40, fontWeight: FontWeight.w900, height: 1.0, letterSpacing: -1.0);
  static const metricSmall = TextStyle(
      fontFamily: displayFamily, fontSize: 24, fontWeight: FontWeight.w800, height: 1.0, letterSpacing: -0.4);

  /// Tabular figures keep timers and counters from jittering.
  static const tabular = [FontFeature.tabularFigures()];
}

/// The type the measurement tasks were validated with (Outfit display +
/// Inter text). Task screens use these so stimuli — e.g. the Colour Clash
/// word — look identical across sessions and app versions. Do not edit.
abstract final class TaskType {
  static const String displayFamily = 'Outfit';
  static const String textFamily = 'Inter';

  static const display = TextStyle(
      fontFamily: displayFamily, fontSize: 44, fontWeight: FontWeight.w700, height: 1.04, letterSpacing: -1.4);
  static const title1 = TextStyle(
      fontFamily: displayFamily, fontSize: 28, fontWeight: FontWeight.w700, height: 1.14, letterSpacing: -0.6);
  static const title3 = TextStyle(
      fontFamily: textFamily, fontSize: 19, fontWeight: FontWeight.w600, height: 1.26, letterSpacing: -0.35);
  static const headline = TextStyle(
      fontFamily: textFamily, fontSize: 17, fontWeight: FontWeight.w600, height: 1.3, letterSpacing: -0.3);
  static const callout = TextStyle(
      fontFamily: textFamily, fontSize: 15, fontWeight: FontWeight.w400, height: 1.42, letterSpacing: -0.15);
  static const subhead = TextStyle(
      fontFamily: textFamily, fontSize: 14, fontWeight: FontWeight.w500, height: 1.36, letterSpacing: -0.1);
  static const footnote = TextStyle(
      fontFamily: textFamily, fontSize: 13, fontWeight: FontWeight.w400, height: 1.38, letterSpacing: -0.05);
  static const caption = TextStyle(
      fontFamily: textFamily, fontSize: 12, fontWeight: FontWeight.w500, height: 1.3);
  static const metric = TextStyle(
      fontFamily: displayFamily, fontSize: 40, fontWeight: FontWeight.w600, height: 1.0, letterSpacing: -1.2);
  static const body = TextStyle(
      fontFamily: textFamily, fontSize: 16, fontWeight: FontWeight.w400, height: 1.46, letterSpacing: -0.2);

  static const tabular = NTType.tabular;
}
