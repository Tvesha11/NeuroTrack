import 'package:flutter/material.dart';

/// Fixed brand and semantic colours — the "Serene Glass" palette: soft,
/// luminous hues paired with their neighbours on the colour wheel (iris→sky,
/// sky→sea-glass, apricot→blush) so every gradient feels calm rather than
/// loud. Theme-dependent colours live in [NTPalette].
abstract final class NTColors {
  static const iris = Color(0xFF7C7FF5);
  static const violet = Color(0xFF8B7CF6);
  static const lavender = Color(0xFFB0A1FF);
  static const indigo = Color(0xFF6672EE);
  static const sky = Color(0xFF58AEF2);
  static const cyan = Color(0xFF4FC6E0);
  static const teal = Color(0xFF45CDBE);
  static const emerald = Color(0xFF3FCB97);
  static const amber = Color(0xFFF4BC52);
  static const orange = Color(0xFFF9A26C);
  static const coral = Color(0xFFF58E86);
  static const rose = Color(0xFFEE6F8C);
  static const pink = Color(0xFFF291B8);
  static const midnight = Color(0xFF0B1124);
  static const navy = Color(0xFF0E1430);

  /// Signature gradient used for the logo and brand moments: dawn iris
  /// through cornflower to sea-glass.
  static const brand = [Color(0xFF8F7BF7), Color(0xFF6A9AF6), Color(0xFF52CDD0)];

  /// Primary buttons. Deep enough for white labels (≥ 4.5:1).
  static const brandButton = [Color(0xFF6B5DEC), Color(0xFF4669DE)];
  static const aurora = [Color(0xFFB0A1FF), Color(0xFF58AEF2), Color(0xFF45CDBE)];

  // Domain gradients — sleep is dusk iris, movement is a lagoon,
  // cognition is a warm sunrise.
  static const sleep = [Color(0xFF7B83F6), Color(0xFFB39DFF)];
  static const movement = [Color(0xFF4DA9F0), Color(0xFF4FD3C2)];
  static const cognition = [Color(0xFFFBA873), Color(0xFFF28DB2)];

  // Status colours (always paired with an icon and a label in the UI).
  static const stable = Color(0xFF3FCB97);
  static const improved = Color(0xFF58AEF2);
  static const shift = Color(0xFFF4BC52);
  static const monitor = Color(0xFFF2788E);
  static const learning = Color(0xFFAE9BFF);

  // Twilight banner gradients. White text sits on the first (deepest)
  // stop — every first stop is ≥ 4.5:1 against white.
  static const bannerCheckIn = [Color(0xFF4E55D8), Color(0xFF7B5BE0), Color(0xFFCB78B4)];
  static const bannerExperiment = [Color(0xFF2F3A8F), Color(0xFF3F55CF), Color(0xFF1F8F9A)];
  static const bannerScience = [Color(0xFF1E2A66), Color(0xFF2F3A8F), Color(0xFF6A4FD0)];
  static const bannerSleep = [Color(0xFF141B45), Color(0xFF2C3488), Color(0xFF6A56CF)];
  static const bannerInsights = [Color(0xFF155E6B), Color(0xFF246F9E), Color(0xFF4E55D8)];
  static const bannerNight = [Color(0xFF1E2A66), Color(0xFF3D3F9E), Color(0xFF6A4FD0)];

  // Small icon tiles (GradientIcon) for lists and settings.
  static const tileIris = [Color(0xFF9D8CFA), Color(0xFF6672EE)];
  static const tileSky = [Color(0xFF6CC0F7), Color(0xFF4A7FE8)];
  static const tileMint = [Color(0xFF5ED8B0), Color(0xFF2FA6B8)];
  static const tileWarm = [Color(0xFFFBB27E), Color(0xFFF07F9C)];
  static const tileBlush = [Color(0xFFF7A1C4), Color(0xFFD0659B)];
  static const tileSlate = [Color(0xFF8A94B8), Color(0xFF4E587C)];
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
    bg: Color(0xFF0A1020),
    bgDeep: Color(0xFF060A16),
    surface: Color(0xFF151C33),
    glassFill: Color(0x14FFFFFF),
    glassFillStrong: Color(0x22FFFFFF),
    glassBorder: Color(0x1FFFFFFF),
    glassRim: Color(0x6BFFFFFF),
    glassGloss: Color(0x1AFFFFFF),
    glassShade: Color(0x1F000000),
    hairline: Color(0x1CFFFFFF),
    textPrimary: Color(0xFFF2F5FF),
    textSecondary: Color(0xFFAAB3D2),
    textTertiary: Color(0xFF8590B3),
    accent: Color(0xFFABA6FF),
    shadow: Color(0x80000000),
    scrim: Color(0xA6050913),
    auroraStrength: 1,
  );

  static const light = NTPalette(
    isDark: false,
    bg: Color(0xFFF3F5FB),
    bgDeep: Color(0xFFE7EBF6),
    surface: Color(0xFFFFFFFF),
    glassFill: Color(0x9EFFFFFF),
    glassFillStrong: Color(0xCCFFFFFF),
    glassBorder: Color(0xE6FFFFFF),
    glassRim: Color(0xFFFFFFFF),
    glassGloss: Color(0x99FFFFFF),
    glassShade: Color(0x0F3A4485),
    hairline: Color(0x170E1430),
    textPrimary: Color(0xFF0E1430),
    textSecondary: Color(0xFF454E70),
    textTertiary: Color(0xFF5E6789),
    accent: Color(0xFF5650E0),
    shadow: Color(0x262A3170),
    scrim: Color(0x660E1430),
    auroraStrength: 0.78,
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
