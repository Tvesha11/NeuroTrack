import 'package:flutter/widgets.dart';

/// Spacing scale on a 4pt grid.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 44;

  /// Horizontal page gutter.
  static const double gutter = 20;
}

/// Corner radii. Rendered as continuous (superellipse) corners, like iOS.
abstract final class Radii {
  static const double xs = 10;
  static const double sm = 14;
  static const double md = 20;
  static const double lg = 26;
  static const double xl = 32;
  static const double pill = 999;
}

/// Motion tokens. Durations scale with distance; curves decelerate on entry.
abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration slower = Duration(milliseconds: 800);

  static const Curve emphasized = Cubic(0.2, 0.8, 0.2, 1.0);
  static const Curve spring = Cubic(0.34, 1.36, 0.64, 1.0);
  static const Curve exit = Cubic(0.4, 0.0, 1.0, 1.0);
}

/// Two layouts from one codebase: phones get the app — large titles and the
/// floating capsule tab bar; browsers, tablets and desktops (≥ 840 wide)
/// get a website — a glass top bar, centred multi-column content and a
/// footer.
abstract final class Layout {
  static const double wideBreakpoint = 840;

  /// Maximum width of website content.
  static const double maxContent = 1180;

  /// Comfortable reading width for long text and forms on wide screens.
  static const double maxReading = 720;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

  /// Horizontal padding that centres [maxContent] on wide screens.
  static double sideInset(BuildContext context, {double max = maxContent}) {
    final width = MediaQuery.sizeOf(context).width;
    return width > max + Space.huge * 2 ? (width - max) / 2 : Space.huge;
  }

  /// Columns for a responsive grid of cards.
  static int columns(double width, {double minTile = 300}) => (width / minTile).floor().clamp(1, 4);
}

/// Sizes of the floating app chrome, used to keep content clear of it.
abstract final class Chrome {
  static const double navBarHeight = 66;
  static const double headerHeight = 52;

  /// Height of the website top bar.
  static const double webBarHeight = 72;

  /// Distance between the bottom of the screen and the capsule nav bar.
  static double navBarGap(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return safe > 0 ? safe - 2 : 16;
  }

  /// Scroll padding so the last item can rise above the nav bar.
  static double bottomInset(BuildContext context) =>
      Layout.isWide(context) ? Space.huge : navBarGap(context) + navBarHeight + 28;
}
