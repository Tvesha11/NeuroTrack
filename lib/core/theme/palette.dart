import 'package:flutter/material.dart';

/// Fixed brand and semantic colours — the "Calm" palette: Apple-style
/// system blues, ocean teal and mint on soft neutral greys, with one warm
/// peach for the cognition domain. Hues sit next to each other on the
/// colour wheel (sky→blue, teal→mint) so every gradient stays quiet.
/// Theme-dependent colours live in [NTPalette].
abstract final class NTColors {
  static const ocean = Color(0xFF3A8DDE);
  static const blue = Color(0xFF0A84FF);
  static const mist = Color(0xFF9CC8F2);
  static const deepBlue = Color(0xFF2F6BD6);
  static const sky = Color(0xFF5AB8F5);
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

  /// Signature gradient used for the logo and brand moments: clear sky
  /// through system blue to ocean teal.
  static const brand = [Color(0xFF5AB8F5), Color(0xFF2F86EB), Color(0xFF34B5AE)];

  /// Primary buttons. Deep enough for white labels (≥ 4.5:1).
  static const brandButton = [Color(0xFF1F78E0), Color(0xFF0A5FC2)];
  static const aurora = [Color(0xFF9CC8F2), Color(0xFF5AB8F5), Color(0xFF3DBFB0)];

  // Domain gradients — sleep is a night-sky blue, movement is a lagoon,
  // cognition is a soft sunrise.
  static const sleep = [Color(0xFF4F7FE0), Color(0xFF8DB8F2)];
  static const movement = [Color(0xFF3FA8E8), Color(0xFF4FCFBF)];
  static const cognition = [Color(0xFFF7AE7C), Color(0xFFF0969F)];

  // Status colours (always paired with an icon and a label in the UI).
  static const stable = Color(0xFF34C38F);
  static const improved = Color(0xFF3FA2F0);
  static const shift = Color(0xFFF2B84B);
  static const monitor = Color(0xFFEE7A8A);
  static const learning = Color(0xFF8FA6C4);

  // Calm banner gradients. White text sits on the first (deepest) stop —
  // every first stop is ≥ 4.5:1 against white.
  static const bannerCheckIn = [Color(0xFF1C5FB0), Color(0xFF2F82CC), Color(0xFF4AB4C2)];
  static const bannerExperiment = [Color(0xFF17507A), Color(0xFF2A6FA8), Color(0xFF2A9C96)];
  static const bannerScience = [Color(0xFF1A2E4A), Color(0xFF24507E), Color(0xFF2F7FA8)];
  static const bannerSleep = [Color(0xFF111A2E), Color(0xFF1F3563), Color(0xFF3A5E9C)];
  static const bannerInsights = [Color(0xFF145A66), Color(0xFF1E7686), Color(0xFF2F86C8)];
  static const bannerNight = [Color(0xFF15223C), Color(0xFF233F6C), Color(0xFF3A6198)];

  // Small icon tiles (GradientIcon) for lists and settings.
  static const tileOcean = [Color(0xFF6FA8F2), Color(0xFF2F6BD6)];
  static const tileSky = [Color(0xFF6CC6F5), Color(0xFF3A8DDE)];
  static const tileMint = [Color(0xFF5ED8B8), Color(0xFF2A9FAE)];
  static const tileWarm = [Color(0xFFF9B88A), Color(0xFFEB8A8E)];
  static const tileBlush = [Color(0xFFF4B0C4), Color(0xFFD5768F)];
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
  final Color bg;
  final Color bgDeep;
  final Color surface;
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
    bg: Color(0xFF0C1015),
    bgDeep: Color(0xFF07090D),
    surface: Color(0xFF1A1E25),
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

  static const light = NTPalette(
    isDark: false,
    bg: Color(0xFFF5F6F8),
    bgDeep: Color(0xFFEAEDF1),
    surface: Color(0xFFFFFFFF),
    glassFill: Color(0xA6FFFFFF),
    glassFillStrong: Color(0xD1FFFFFF),
    glassBorder: Color(0xE6FFFFFF),
    glassRim: Color(0xFFFFFFFF),
    glassGloss: Color(0x99FFFFFF),
    glassShade: Color(0x0D1D2A3A),
    hairline: Color(0x141D1D1F),
    textPrimary: Color(0xFF1D1D1F),
    textSecondary: Color(0xFF4A4D55),
    textTertiary: Color(0xFF62666E),
    accent: Color(0xFF0066CC),
    shadow: Color(0x1F1D2A3A),
    scrim: Color(0x591D1D1F),
    auroraStrength: 0.6,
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
