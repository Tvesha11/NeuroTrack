import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'palette.dart';
import 'typography.dart';

ThemeData buildNeuroTheme(NTPalette p) {
  final brightness = p.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(seedColor: NTColors.violet, brightness: brightness).copyWith(
    primary: p.accent,
    onPrimary: Colors.white,
    secondary: NTColors.cyan,
    surface: p.bg,
    onSurface: p.textPrimary,
    onSurfaceVariant: p.textSecondary,
    outline: p.hairline,
    outlineVariant: p.hairline,
    error: p.ink(NTColors.rose),
  );

  final textTheme = const TextTheme(
    displayLarge: NTType.display,
    headlineLarge: NTType.largeTitle,
    headlineMedium: NTType.title1,
    headlineSmall: NTType.title2,
    titleLarge: NTType.title3,
    titleMedium: NTType.headline,
    titleSmall: NTType.subhead,
    bodyLarge: NTType.body,
    bodyMedium: NTType.callout,
    bodySmall: NTType.footnote,
    labelLarge: NTType.subhead,
    labelMedium: NTType.caption,
    labelSmall: NTType.overline,
  ).apply(bodyColor: p.textPrimary, displayColor: p.textPrimary);

  const transitions = PageTransitionsTheme(builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  });

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    fontFamily: NTType.textFamily,
    textTheme: textTheme,
    extensions: [p],
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: p.textPrimary.withValues(alpha: 0.04),
    pageTransitionsTheme: transitions,
    dividerTheme: DividerThemeData(color: p.hairline, thickness: 0.7, space: 0.7),
    iconTheme: IconThemeData(color: p.textPrimary, size: 22),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: 0.28),
      selectionHandleColor: p.accent,
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: p.accent,
      textTheme: CupertinoTextThemeData(
        textStyle: NTType.body.copyWith(color: p.textPrimary),
        dateTimePickerTextStyle: NTType.title3.copyWith(color: p.textPrimary, fontWeight: FontWeight.w500),
        pickerTextStyle: NTType.title3.copyWith(color: p.textPrimary, fontWeight: FontWeight.w500),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? const Color(0xFF1C2444) : const Color(0xFF141B38),
      contentTextStyle: NTType.subhead.copyWith(color: Colors.white),
      shape: const StadiumBorder(),
      elevation: 0,
    ),
  );
}

/// iOS-style physics everywhere, no Android overscroll glow, mouse drag on web.
class NeuroScrollBehavior extends MaterialScrollBehavior {
  const NeuroScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
