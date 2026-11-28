import 'package:flutter/material.dart';

/// Colours for one theme in one mode (light or dark).
class AppPalette {
  final Brightness brightness;
  final Color background;
  final Color? background2; // optional second colour for a soft gradient
  final Color surface;
  final Color accent;
  final Color text;
  final Color textSecondary;
  final List<Color> profileColors;

  const AppPalette({
    required this.brightness,
    required this.background,
    this.background2,
    required this.surface,
    required this.accent,
    required this.text,
    required this.textSecondary,
    required this.profileColors,
  });

  Color get onAccent => readableOn(accent);
}

/// Dark ink or white, whichever reads better on [c].
Color readableOn(Color c) =>
    c.computeLuminance() > 0.45 ? const Color(0xFF161926) : Colors.white;

class AppThemeDef {
  final String id;
  final String name;
  final AppPalette light;
  final AppPalette dark;
  const AppThemeDef(this.id, this.name, this.light, this.dark);
}

/// Fixed status colours, the same in every theme.
class StatusColors {
  static const taken = Color(0xFF4CC38A);
  static const missed = Color(0xFFE5484D);
  static const skipped = Color(0xFF8B8D98);
  static const refill = Color(0xFFF5A524);
}

const appThemes = <AppThemeDef>[
  AppThemeDef(
    'blush',
    'Blush',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFCE5E6),
      background2: Color(0xFFDDEEF8),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF6229EE),
      text: Color(0xFF161926),
      textSecondary: Color(0xFF7B7F92),
      profileColors: [
        Color(0xFF6229EE), Color(0xFF9267FE), Color(0xFFF49AB0),
        Color(0xFF5BB8E8), Color(0xFFF5B85B),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF161926),
      surface: Color(0xFF22253A),
      accent: Color(0xFF9267FE),
      text: Color(0xFFF4F5FC),
      textSecondary: Color(0xFFA3A7BD),
      profileColors: [
        Color(0xFF9267FE), Color(0xFFC39FF7), Color(0xFFF49AB0),
        Color(0xFF8EBBFF), Color(0xFFFDD27A),
      ],
    ),
  ),
  AppThemeDef(
    'pastel',
    'Pastel pop',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF4F4F8),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF383847),
      text: Color(0xFF20202F),
      textSecondary: Color(0xFF6B6488),
      profileColors: [
        Color(0xFFFEDE63), Color(0xFFFFA15C), Color(0xFFC3F481),
        Color(0xFFC39FF7), Color(0xFF9EE1FE),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF20202F),
      surface: Color(0xFF383847),
      accent: Color(0xFFC3F481),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFB4B4C6),
      profileColors: [
        Color(0xFFFEDE63), Color(0xFFFFA15C), Color(0xFFC3F481),
        Color(0xFFC39FF7), Color(0xFF9EE1FE),
      ],
    ),
  ),
  AppThemeDef(
    'night',
    'Bold night',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF5F5F7),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF7567C9),
      text: Color(0xFF18191E),
      textSecondary: Color(0xFF5E5E6B),
      profileColors: [
        Color(0xFF8BC187), Color(0xFFFFAAC9), Color(0xFFFDD27A),
        Color(0xFF7567C9),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF18191E),
      surface: Color(0xFF22222A),
      accent: Color(0xFF8BC187),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFA3A3B0),
      profileColors: [
        Color(0xFF8BC187), Color(0xFFFFAAC9), Color(0xFFFDD27A),
        Color(0xFF7567C9),
      ],
    ),
  ),
  AppThemeDef(
    'midnight',
    'Midnight blue',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF4F5FC),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF3A6FD8),
      text: Color(0xFF24293E),
      textSecondary: Color(0xFF5A6075),
      profileColors: [
        Color(0xFF8EBBFF), Color(0xFFF1AA9B), Color(0xFF9FE1CB),
        Color(0xFFFAC775), Color(0xFFC39FF7),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF24293E),
      surface: Color(0xFF2F3550),
      accent: Color(0xFF8EBBFF),
      text: Color(0xFFF4F5FC),
      textSecondary: Color(0xFFCCCCCC),
      profileColors: [
        Color(0xFF8EBBFF), Color(0xFFF1AA9B), Color(0xFF9FE1CB),
        Color(0xFFFAC775), Color(0xFFC39FF7),
      ],
    ),
  ),
  AppThemeDef(
    'plum',
    'Plum peach',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFBF6F0),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF48426D),
      text: Color(0xFF312C51),
      textSecondary: Color(0xFF6E6890),
      profileColors: [
        Color(0xFFF0C38E), Color(0xFFF1AA9B), Color(0xFF9EE1FE),
        Color(0xFFC3F481),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF312C51),
      surface: Color(0xFF48426D),
      accent: Color(0xFFF0C38E),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFC9C4E6),
      profileColors: [
        Color(0xFFF0C38E), Color(0xFFF1AA9B), Color(0xFF9EE1FE),
        Color(0xFFC3F481),
      ],
    ),
  ),
];

AppThemeDef themeById(String id) =>
    appThemes.firstWhere((t) => t.id == id, orElse: () => appThemes.first);

ThemeData buildTheme(AppPalette p) {
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent,
    onSecondary: p.onAccent,
    error: StatusColors.missed,
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.text,
    onSurfaceVariant: p.textSecondary,
    outline: p.textSecondary.withValues(alpha: 0.5),
    outlineVariant: p.textSecondary.withValues(alpha: 0.25),
    surfaceContainerLowest: p.surface,
    surfaceContainerLow: p.surface,
    surfaceContainer: p.surface,
    surfaceContainerHigh: p.surface,
    surfaceContainerHighest: Color.alphaBlend(
        p.textSecondary.withValues(alpha: 0.12), p.surface),
    secondaryContainer: p.accent.withValues(alpha: 0.18),
    onSecondaryContainer: p.text,
    primaryContainer: p.accent.withValues(alpha: 0.18),
    onPrimaryContainer: p.text,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
  );
  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
  );
}
