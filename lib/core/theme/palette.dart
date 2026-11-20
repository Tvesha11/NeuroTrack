import 'package:flutter/material.dart';

/// Fixed brand and semantic colours — the "Meadow" palette: a clear sky
/// over a green meadow, with sunshine and blossom for warmth. Saturated and
/// friendly rather than clinical, but every text pairing still meets WCAG
/// AA (enforced by test/design_system_test.dart). No violet anywhere.
/// Theme-dependent colours live in [NTPalette].
abstract final class NTColors {
  // Core hues.
  static const meadow = Color(0xFF2FA36B);
  static const meadowDeep = Color(0xFF187A4C);
  static const leaf = Color(0xFF5CC48A);
  static const grass = Color(0xFF8CCB6E);
  static const sky = Color(0xFF4FA7EE);
  static const skyDeep = Color(0xFF2F6FC6);
  static const sun = Color(0xFFF6B93B);
  static const sunDeep = Color(0xFFE58A1F);
  static const blossom = Color(0xFFF27BA0);
  static const peach = Color(0xFFF7A77E);
  static const cream = Color(0xFFFFF8EC);

  // Supporting hues kept from the earlier palette. emerald, coral and rose
  // are also task feedback colours — never change their values (see
  // NTPalette.task).
  static const ocean = Color(0xFF3A8DDE);
  static const blue = Color(0xFF2F7FE0);
  static const mist = Color(0xFF9CCBF2);
  static const deepBlue = Color(0xFF2F6BD6);
  static const cyan = Color(0xFF4CC3E0);
  static const teal = Color(0xFF3DBFB0);
  static const emerald = Color(0xFF34C38F);
  static const amber = Color(0xFFF2B84B);
  static const orange = Color(0xFFF5A56E);
  static const coral = Color(0xFFF2928A);
  static const rose = Color(0xFFEC6F86);
  static const pink = Color(0xFFF0A0BC);
  static const midnight = Color(0xFF0B0F16);
  static const navy = Color(0xFF14202E);

  /// Signature gradient for the logo and brand moments: from the sky down
  /// into the meadow.
  static const brand = [Color(0xFF5DB8F5), Color(0xFF3AAE86), Color(0xFF2E9E68)];

  /// Primary buttons: meadow green, deep enough for white labels (≥ 4.5:1).
  static const brandButton = [Color(0xFF219A5F), Color(0xFF146E44)];

  /// The combined signal in charts: sky into meadow.
  static const aurora = [Color(0xFF8CCBF5), Color(0xFF4FAEEF), Color(0xFF3DB27E)];

  // Domain gradients — sleep is the night sky, movement is the meadow,
  // cognition is blossom at sunrise.
  static const sleep = [Color(0xFF4A74DD), Color(0xFF8AB4F5)];
  static const movement = [Color(0xFF2FA36B), Color(0xFF7BD49A)];
  static const cognition = [Color(0xFFEE6F95), Color(0xFFF7A77E)];

  // Status colours (always paired with an icon and a label in the UI).
  static const stable = Color(0xFF2FB57A);
  static const improved = Color(0xFF3B9BEF);
  static const shift = Color(0xFFF2B13E);
  static const monitor = Color(0xFFEE6E86);
  static const learning = Color(0xFF8FA6C4);

  // Banner gradients. White text sits on the first (deepest) stop — every
  // first stop is ≥ 4.5:1 against white.
  static const bannerCheckIn = [Color(0xFF1A7A4C), Color(0xFF2A9A63), Color(0xFF57BE84)];
  static const bannerExperiment = [Color(0xFF1E5FB4), Color(0xFF3A86D8), Color(0xFF5EB3EA)];
  static const bannerScience = [Color(0xFF1B2C4E), Color(0xFF26508A), Color(0xFF3E7FC0)];
  static const bannerSleep = [Color(0xFF101A33), Color(0xFF1E3466), Color(0xFF3A5E9E)];
  static const bannerInsights = [Color(0xFF14695A), Color(0xFF1F8A70), Color(0xFF4DB38A)];
  static const bannerNight = [Color(0xFF15223C), Color(0xFF233F6C), Color(0xFF3A6198)];
  static const bannerCalm = [Color(0xFF1C4F6E), Color(0xFF2A7A8C), Color(0xFF4FA9A0)];

  // Bold "story" blocks (Insights → Your week). Text spans the whole block,
  // so white is ≥ 4.5:1 on every stop.
  static const blockSky = [Color(0xFF2A68BD), Color(0xFF3473C4)];
  static const blockMeadow = [Color(0xFF1B744C), Color(0xFF1F8253)];
  static const blockBlossom = [Color(0xFFB83A66), Color(0xFFC24670)];

  /// Sunshine block — bright, so it carries dark ink ([sunInk]), not white.
  static const blockSun = [Color(0xFFF6B93B), Color(0xFFFFD27A)];
  static const sunInk = Color(0xFF2B2410);

  // Small icon tiles (GradientIcon) for lists and settings.
  static const tileOcean = [Color(0xFF6FA8F2), Color(0xFF2F6BD6)];
  static const tileSky = [Color(0xFF6CC6F5), Color(0xFF3A8DDE)];
  static const tileMint = [Color(0xFF6BD69A), Color(0xFF23935F)];
  static const tileMeadow = [Color(0xFF8CD87A), Color(0xFF2E9E68)];
  static const tileWarm = [Color(0xFFFFC75A), Color(0xFFF08A2C)];
  static const tileBlush = [Color(0xFFF7A6BF), Color(0xFFE0668C)];
  static const tileSlate = [Color(0xFF9AA6B8), Color(0xFF56627A)];
  static const tileDanger = [Color(0xFFF58E9E), Color(0xFFD9506F)];

  // Apple system colours for the Stroop task — maximally distinct hues.
  static const stroopRed = Color(0xFFFF453A);
  static const stroopBlue = Color(0xFF0A84FF);
  static const stroopGreen = Color(0xFF30D158);
  static const stroopYellow = Color(0xFFFFD60A);
}

/// Theme-dependent semantic tokens, read with `context.nt`.
@immutable
class NTPalette extends ThemeExtension<NTPalette> {
  const NTPalette({
    required this.isDark,
    required this.bg,
    required this.bgDeep,
    required this.surface,
    required this.raised,
    required this.sheet,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassBorder,
    required this.glassRim,
    required this.glassGloss,
    required this.glassShade,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.shadow,
    required this.scrim,
    required this.auroraStrength,
  });

  final bool isDark;

  /// Page background. Light: morning sky; it fades to [bgDeep] — the
  /// meadow — towards the bottom of the screen. Dark: a night meadow.
  final Color bg;
  final Color bgDeep;
  final Color surface;

  /// Raised controls such as the segmented-control thumb.
  final Color raised;

  /// Bottom sheets and dialogs (drawn over a backdrop blur).
  final Color sheet;
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassBorder;
  final Color glassRim;

  /// Top sheen that gives glass its glossy, lit-from-above finish.
  final Color glassGloss;

  /// Soft shade along the lower edge, for depth.
  final Color glassShade;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color shadow;
  final Color scrim;
  final double auroraStrength;

  static const dark = NTPalette(
    isDark: true,
    bg: Color(0xFF0E1726),
    bgDeep: Color(0xFF070C17),
    surface: Color(0xFF172234),
    raised: Color(0xFF2A3A52),
    sheet: Color(0xEB16202F),
    glassFill: Color(0x14FFFFFF),
    glassFillStrong: Color(0x22FFFFFF),
    glassBorder: Color(0x1CFFFFFF),
    glassRim: Color(0x5CFFFFFF),
    glassGloss: Color(0x17FFFFFF),
    glassShade: Color(0x1F000000),
    hairline: Color(0x1CFFFFFF),
    textPrimary: Color(0xFFF3F6FA),
    textSecondary: Color(0xFFB4BFD0),
    textTertiary: Color(0xFF95A2B8),
    accent: Color(0xFF6BD49C),
    shadow: Color(0x80000000),
    scrim: Color(0xA6050A12),
    auroraStrength: 0.8,
  );

  static const light = NTPalette(
    isDark: false,
    bg: Color(0xFFEAF4FB),
    bgDeep: Color(0xFFEEF6E9),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    sheet: Color(0xF2F5F9F6),
    glassFill: Color(0xA8FFFFFF),
    glassFillStrong: Color(0xD6FFFFFF),
    glassBorder: Color(0xE6FFFFFF),
    glassRim: Color(0xFFFFFFFF),
    glassGloss: Color(0x99FFFFFF),
    glassShade: Color(0x0F1E3A4A),
    hairline: Color(0x171E2A40),
    textPrimary: Color(0xFF1E2A40),
    textSecondary: Color(0xFF465270),
    textTertiary: Color(0xFF5A6680),
    accent: Color(0xFF177A4B),
    shadow: Color(0x241E3A5A),
    scrim: Color(0x591E2A40),
    auroraStrength: 0.7,
  );

  /// The measurement stage. Tasks render on this — the exact dark palette
  /// the tasks were validated with — whatever the app theme or palette, so
  /// stimuli look identical from session to session and across app
  /// versions. Do not edit.
  static const task = NTPalette(
    isDark: true,
    bg: Color(0xFF0C1015),
    bgDeep: Color(0xFF07090D),
    surface: Color(0xFF1A1E25),
    raised: Color(0xFF2E3644),
    sheet: Color(0xE61A1E25),
    glassFill: Color(0x12FFFFFF),
    glassFillStrong: Color(0x1FFFFFFF),
    glassBorder: Color(0x1AFFFFFF),
    glassRim: Color(0x5CFFFFFF),
    glassGloss: Color(0x17FFFFFF),
    glassShade: Color(0x1F000000),
    hairline: Color(0x1AFFFFFF),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFAEB4BE),
    textTertiary: Color(0xFF8D949F),
    accent: Color(0xFF64B0FF),
    shadow: Color(0x80000000),
    scrim: Color(0xA605080C),
    auroraStrength: 0.8,
  );

  /// Accessible ink for a vivid accent colour on the current surface
  /// (≥ 4.5:1 on its own tinted pill, verified for every status colour).
  Color ink(Color vivid) => isDark
      ? Color.lerp(vivid, Colors.white, 0.25)!
      : Color.lerp(vivid, NTColors.navy, 0.52)!;

  /// Stroke colour for chart lines and rings: light themes deepen pastel
  /// hues so data stays ≥ 3:1 against frosted white.
  Color stroke(Color vivid) => isDark ? vivid : Color.lerp(vivid, NTColors.navy, 0.18)!;

  @override
  NTPalette copyWith({bool? isDark}) => this;

  @override
  NTPalette lerp(ThemeExtension<NTPalette>? other, double t) {
    if (other is! NTPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return NTPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: l(bg, other.bg),
      bgDeep: l(bgDeep, other.bgDeep),
      surface: l(surface, other.surface),
      raised: l(raised, other.raised),
      sheet: l(sheet, other.sheet),
      glassFill: l(glassFill, other.glassFill),
      glassFillStrong: l(glassFillStrong, other.glassFillStrong),
      glassBorder: l(glassBorder, other.glassBorder),
      glassRim: l(glassRim, other.glassRim),
      glassGloss: l(glassGloss, other.glassGloss),
      glassShade: l(glassShade, other.glassShade),
      hairline: l(hairline, other.hairline),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      accent: l(accent, other.accent),
      shadow: l(shadow, other.shadow),
      scrim: l(scrim, other.scrim),
      auroraStrength: auroraStrength + (other.auroraStrength - auroraStrength) * t,
    );
  }
}

/// A gradient that paints one flat colour. Lets animated decorations move
/// between "solid" and "gradient" states — ShapeDecoration cannot
/// interpolate a colour into a gradient.
LinearGradient solidGradient(Color c) => LinearGradient(colors: [c, c]);

extension NTContext on BuildContext {
  NTPalette get nt => Theme.of(this).extension<NTPalette>() ?? NTPalette.dark;
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}
