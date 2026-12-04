import 'package:flutter/material.dart';

/// Chahut's palette: a late-night bar. Near-black ground, paper cards,
/// one vermilion accent, muted pack colours.
class Palette {
  static const ground = Color(0xFF141215);
  static const surface = Color(0xFF221E24);
  static const surfaceHigh = Color(0xFF2D2830);
  /// Borders and switch tracks: 3:1 against the ground and the surface.
  static const line = Color(0xFF7A7179);

  /// Hairlines between panels.
  static const hairline = Color(0x29FFFFFF);
  static const paper = Color(0xFFF6F2EC);
  static const ink = Color(0xFF141215);
  static const inkSoft = Color(0xFF5A5259);
  static const text = Color(0xFFF2EDE7);
  static const muted = Color(0xFFB3AAB1);
  static const accent = Color(0xFFFF5A36);
  static const champagne = Color(0xFFE3C58F);

  /// The one neutral tone for packs, modes and avatars.
  static const sand = Color(0xFFD9CFC2);

  /// Marks 18+ content, and nothing else.
  static const wine = Color(0xFF7A1F30);
  static const backCard1 = Color(0xFF3A3439);
  static const backCard2 = Color(0xFF4A434C);

  /// One colour per kind of card, during the game.
  static const cardClassic = Color(0xFF1F5C46);
  static const cardRule = Color(0xFFD4A12A);
  static const cardAdult = wine;
  static const cardGame = accent;

  /// Online status dot.
  static const online = Color(0xFF5FBF8F);
}

/// Ink on light colours, paper on dark ones.
Color onColor(Color c) => c.computeLuminance() < 0.2 ? Palette.paper : Palette.ink;

class Fonts {
  static const display = 'Manrope';
  static const body = 'DMSans';
}

class TextStyles {
  static const title = TextStyle(
    fontFamily: Fonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    height: 1.08,
    letterSpacing: -0.6,
    color: Palette.text,
  );

  static const hero = TextStyle(
    fontFamily: Fonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    height: 1.06,
    letterSpacing: -0.8,
    color: Palette.text,
  );

  static const section = TextStyle(
    fontFamily: Fonts.display,
    fontWeight: FontWeight.w600,
    fontSize: 15,
    color: Palette.text,
  );

  static const label = TextStyle(
    fontFamily: Fonts.body,
    fontWeight: FontWeight.w700,
    fontSize: 14,
    color: Palette.text,
  );

  static const body = TextStyle(
    fontFamily: Fonts.body,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 1.45,
    color: Palette.text,
  );

  static const small = TextStyle(
    fontFamily: Fonts.body,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    color: Palette.muted,
  );

  static const button = TextStyle(
    fontFamily: Fonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    color: Palette.ink,
  );

  static const cardText = TextStyle(
    fontFamily: Fonts.body,
    fontWeight: FontWeight.w600,
    fontSize: 23,
    height: 1.25,
    letterSpacing: -0.2,
    color: Palette.ink,
  );
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Palette.accent,
    onPrimary: Palette.ink,
    secondary: Palette.champagne,
    onSecondary: Palette.ink,
    surface: Palette.surface,
    onSurface: Palette.text,
    error: Palette.accent,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.ground,
    fontFamily: Fonts.body,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Palette.accent,
      selectionColor: Color(0x55FF5A36),
      selectionHandleColor: Palette.accent,
    ),
  );
}
