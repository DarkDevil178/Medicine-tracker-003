import 'package:flutter/material.dart';

const appFont = 'Jakarta';

/// Colours for one theme in one mode (light or dark).
class AppPalette {
  final Brightness brightness;
  final Color background;
  final Color background2;
  final Color surface; // base of glass cards
  final Color accent;
  final Color accent2; // second gradient stop
  final Color text;
  final Color textSecondary;
  final Color glow1; // soft background blobs
  final Color glow2;
  final List<Color> profileColors;

  const AppPalette({
    required this.brightness,
    required this.background,
    required this.background2,
    required this.surface,
    required this.accent,
    required this.accent2,
    required this.text,
    required this.textSecondary,
    required this.glow1,
    required this.glow2,
    required this.profileColors,
  });

  bool get isDark => brightness == Brightness.dark;
  Color get onAccent => readableOn(Color.lerp(accent, accent2, 0.5)!);
  /// Kept for API compatibility: a flat fill of the single accent.
  LinearGradient get accentGradient => LinearGradient(colors: [accent, accent]);

  /// Accent at low strength, for selected states and tinted tiles.
  Color get accentSoft => accent.withValues(alpha: isDark ? 0.16 : 0.10);

  /// Hairline used for card borders and dividers.
  Color get line => isDark
      ? Colors.white.withValues(alpha: 0.07)
      : const Color(0xFF14161C).withValues(alpha: 0.08);

  /// Translucent card fill.
  Color get glass => surface;
  Color get glassBorder => line;
}

/// Dark ink or white, whichever reads better on [c].
Color readableOn(Color c) =>
    c.computeLuminance() > 0.33 ? const Color(0xFF161926) : Colors.white;

class AppThemeDef {
  final String id;
  final String name;
  final AppPalette light;
  final AppPalette dark;
  const AppThemeDef(this.id, this.name, this.light, this.dark);
}

/// Fixed status colours, the same in every theme.
class StatusColors {
  static const taken = Color(0xFF34D399);
  static const missed = Color(0xFFFF5470);
  static const skipped = Color(0xFF8B8FA8);
  static const refill = Color(0xFFFFB547);
}

const appThemes = <AppThemeDef>[
  AppThemeDef(
    'neon',
    'Graphite rose',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF5F5F6),
      background2: Color(0xFFF5F5F6),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFFC93A62),
      accent2: Color(0xFFC93A62),
      text: Color(0xFF121316),
      textSecondary: Color(0xFF5F626B),
      glow1: Color(0xFFC93A62),
      glow2: Color(0xFFC93A62),
      profileColors: [Color(0xFFC93A62), Color(0xFF2F6FD6), Color(0xFF1F8A70), Color(0xFFB86E12), Color(0xFF6B54C9)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF0F1013),
      background2: Color(0xFF0F1013),
      surface: Color(0xFF18191D),
      accent: Color(0xFFEE6C8E),
      accent2: Color(0xFFEE6C8E),
      text: Color(0xFFF2F2F4),
      textSecondary: Color(0xFF9A9CA5),
      glow1: Color(0xFFEE6C8E),
      glow2: Color(0xFFEE6C8E),
      profileColors: [Color(0xFFEE6C8E), Color(0xFF6FA2F2), Color(0xFF4DC29D), Color(0xFFE5A04B), Color(0xFFA08CF0)],
    ),
  ),
  AppThemeDef(
    'blush',
    'Violet',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF6F5F8),
      background2: Color(0xFFF6F5F8),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF5B3FD9),
      accent2: Color(0xFF5B3FD9),
      text: Color(0xFF15141B),
      textSecondary: Color(0xFF63607A),
      glow1: Color(0xFF5B3FD9),
      glow2: Color(0xFF5B3FD9),
      profileColors: [Color(0xFF5B3FD9), Color(0xFFC2477A), Color(0xFF2C7FB8), Color(0xFF2E8F6A), Color(0xFFB5761A)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF111015),
      background2: Color(0xFF111015),
      surface: Color(0xFF1B1A21),
      accent: Color(0xFF9C86FF),
      accent2: Color(0xFF9C86FF),
      text: Color(0xFFF2F1F6),
      textSecondary: Color(0xFF9E9BB0),
      glow1: Color(0xFF9C86FF),
      glow2: Color(0xFF9C86FF),
      profileColors: [Color(0xFF9C86FF), Color(0xFFEE7FA8), Color(0xFF6DB1E8), Color(0xFF5CC79C), Color(0xFFE2A64F)],
    ),
  ),
  AppThemeDef(
    'pastel',
    'Lime',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF4F5F1),
      background2: Color(0xFFF4F5F1),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF4C7A12),
      accent2: Color(0xFF4C7A12),
      text: Color(0xFF15170F),
      textSecondary: Color(0xFF5D6355),
      glow1: Color(0xFF4C7A12),
      glow2: Color(0xFF4C7A12),
      profileColors: [Color(0xFF4C7A12), Color(0xFFB4531F), Color(0xFF6A4FC4), Color(0xFF1E7FA3), Color(0xFFA8790E)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF111210),
      background2: Color(0xFF111210),
      surface: Color(0xFF1B1C19),
      accent: Color(0xFFB5E36A),
      accent2: Color(0xFFB5E36A),
      text: Color(0xFFF1F3EC),
      textSecondary: Color(0xFF9EA394),
      glow1: Color(0xFFB5E36A),
      glow2: Color(0xFFB5E36A),
      profileColors: [Color(0xFFB5E36A), Color(0xFFF09A6B), Color(0xFFA693F0), Color(0xFF6CC6E6), Color(0xFFE8C25A)],
    ),
  ),
  AppThemeDef(
    'night',
    'Forest',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF3F5F3),
      background2: Color(0xFFF3F5F3),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF2F7A45),
      accent2: Color(0xFF2F7A45),
      text: Color(0xFF121613),
      textSecondary: Color(0xFF5A635C),
      glow1: Color(0xFF2F7A45),
      glow2: Color(0xFF2F7A45),
      profileColors: [Color(0xFF2F7A45), Color(0xFFB0493F), Color(0xFF5A57B8), Color(0xFFA27416), Color(0xFF2A7A93)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF0F1210),
      background2: Color(0xFF0F1210),
      surface: Color(0xFF181C19),
      accent: Color(0xFF6FCB8A),
      accent2: Color(0xFF6FCB8A),
      text: Color(0xFFEEF2EF),
      textSecondary: Color(0xFF98A39B),
      glow1: Color(0xFF6FCB8A),
      glow2: Color(0xFF6FCB8A),
      profileColors: [Color(0xFF6FCB8A), Color(0xFFF08A7F), Color(0xFF9F9CF2), Color(0xFFE3B65B), Color(0xFF6CC1D8)],
    ),
  ),
  AppThemeDef(
    'midnight',
    'Cobalt',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF4F6FA),
      background2: Color(0xFFF4F6FA),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF2F5FD0),
      accent2: Color(0xFF2F5FD0),
      text: Color(0xFF121726),
      textSecondary: Color(0xFF5B6275),
      glow1: Color(0xFF2F5FD0),
      glow2: Color(0xFF2F5FD0),
      profileColors: [Color(0xFF2F5FD0), Color(0xFFC24F42), Color(0xFF2D8A6E), Color(0xFFA97710), Color(0xFF7B57C7)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF0F121A),
      background2: Color(0xFF0F121A),
      surface: Color(0xFF181C27),
      accent: Color(0xFF7FA8FF),
      accent2: Color(0xFF7FA8FF),
      text: Color(0xFFEEF1F8),
      textSecondary: Color(0xFF9AA1B5),
      glow1: Color(0xFF7FA8FF),
      glow2: Color(0xFF7FA8FF),
      profileColors: [Color(0xFF7FA8FF), Color(0xFFF0887B), Color(0xFF62C7A2), Color(0xFFE8BB55), Color(0xFFB19AF0)],
    ),
  ),
  AppThemeDef(
    'plum',
    'Terracotta',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF6F4F2),
      background2: Color(0xFFF6F4F2),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFFB5532F),
      accent2: Color(0xFFB5532F),
      text: Color(0xFF1A1614),
      textSecondary: Color(0xFF675D58),
      glow1: Color(0xFFB5532F),
      glow2: Color(0xFFB5532F),
      profileColors: [Color(0xFFB5532F), Color(0xFF3D6FA8), Color(0xFF3F8A5E), Color(0xFF8E5AB0), Color(0xFFA57A12)],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF131110),
      background2: Color(0xFF131110),
      surface: Color(0xFF1D1A19),
      accent: Color(0xFFF08A5D),
      accent2: Color(0xFFF08A5D),
      text: Color(0xFFF4F0EE),
      textSecondary: Color(0xFFA69D98),
      glow1: Color(0xFFF08A5D),
      glow2: Color(0xFFF08A5D),
      profileColors: [Color(0xFFF08A5D), Color(0xFF7FB0EE), Color(0xFF74C79A), Color(0xFFC59AE8), Color(0xFFE5BE55)],
    ),
  ),
];

AppThemeDef themeById(String id) =>
    appThemes.firstWhere((t) => t.id == id, orElse: () => appThemes.first);

/// Makes the palette reachable from any widget: `AppColors.of(context)`.
class AppColors extends ThemeExtension<AppColors> {
  final AppPalette p;
  const AppColors(this.p);

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!.p;

  @override
  AppColors copyWith({AppPalette? p}) => AppColors(p ?? this.p);

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      t < 0.5 ? this : (other as AppColors? ?? this);
}

/// Flat page background behind every route.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child, this.palette});
  final Widget child;
  final AppPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? AppColors.of(context);
    return ColoredBox(color: p.background, child: child);
  }
}

/// Page transition that paints the backdrop under every route, so pages
/// with transparent scaffolds never show the page beneath them.
class _BackdropTransitions extends PageTransitionsBuilder {
  const _BackdropTransitions();
  static const _inner = FadeForwardsPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    return _inner.buildTransitions(
        route, context, animation, secondaryAnimation, AppBackdrop(child: child));
  }
}

ThemeData buildTheme(AppPalette p) {
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.accent,
    onPrimary: readableOn(p.accent),
    secondary: p.accent2,
    onSecondary: readableOn(p.accent2),
    tertiary: p.accent2,
    error: StatusColors.missed,
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.text,
    onSurfaceVariant: p.textSecondary,
    outline: p.textSecondary.withValues(alpha: 0.45),
    outlineVariant: p.textSecondary.withValues(alpha: 0.22),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: p.glass,
    surfaceContainerLow: p.glass,
    surfaceContainer: p.glass,
    surfaceContainerHigh: p.isDark ? p.surface : Colors.white,
    surfaceContainerHighest: p.isDark
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.08), p.surface)
        : const Color(0xFFF0F1F8),
    secondaryContainer: p.accent.withValues(alpha: 0.18),
    onSecondaryContainer: p.text,
    primaryContainer: p.accent.withValues(alpha: 0.18),
    onPrimaryContainer: p.text,
    shadow: Colors.black,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    fontFamily: appFont,
  );
  // Shape rule: cards 20, inputs and list rows 14, every button a full pill.
  final radius18 = BorderRadius.circular(14);
  final pill = const StadiumBorder();
  final text = base.textTheme.apply(
    bodyColor: p.text,
    displayColor: p.text,
    fontFamily: appFont,
  );
  return base.copyWith(
    extensions: [AppColors(p)],
    scaffoldBackgroundColor: p.background,
    canvasColor: scheme.surface,
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: _BackdropTransitions(),
      TargetPlatform.iOS: _BackdropTransitions(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontFamily: appFont, fontSize: 22, fontWeight: FontWeight.w800, color: p.text,
          letterSpacing: -0.3),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 50),
        foregroundColor: p.text,
        side: BorderSide(color: p.textSecondary.withValues(alpha: 0.28)),
        backgroundColor: Colors.transparent,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: pill,
        foregroundColor: p.accent,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.text),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.accent,
      foregroundColor: readableOn(p.accent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 0,
      highlightElevation: 0,
      extendedTextStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.glass,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: radius18, borderSide: BorderSide(color: p.glassBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: radius18, borderSide: BorderSide(color: p.glassBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: radius18, borderSide: BorderSide(color: p.accent, width: 2)),
      labelStyle: TextStyle(color: p.textSecondary),
      hintStyle: TextStyle(color: p.textSecondary.withValues(alpha: 0.7)),
    ),
    chipTheme: ChipThemeData(
      shape: pill,
      side: BorderSide(color: p.glassBorder),
      backgroundColor: p.glass,
      selectedColor: p.accentSoft,
      checkmarkColor: p.accent,
      labelStyle: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600, color: p.text),
      secondaryLabelStyle: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, color: p.accent),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.glass,
        selectedBackgroundColor: p.accentSoft,
        selectedForegroundColor: p.accent,
        foregroundColor: p.text,
        side: BorderSide(color: p.glassBorder),
        shape: pill,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700),
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius18),
      iconColor: p.textSecondary,
      titleTextStyle: TextStyle(fontFamily: appFont, fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
      subtitleTextStyle: TextStyle(fontFamily: appFont, fontSize: 13, color: p.textSecondary),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : p.textSecondary),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? p.accent : p.textSecondary.withValues(alpha: 0.25)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 6,
      activeTrackColor: p.accent,
      inactiveTrackColor: p.line,
      thumbColor: p.accent,
      overlayColor: p.accentSoft,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      valueIndicatorColor: p.text,
      valueIndicatorTextStyle:
          TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, color: p.surface),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.accent,
      linearTrackColor: p.textSecondary.withValues(alpha: 0.18),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: TextStyle(fontFamily: appFont, fontSize: 20, fontWeight: FontWeight.w800, color: p.text),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: radius18),
      backgroundColor: p.isDark ? Colors.white : p.text,
      contentTextStyle: TextStyle(
          fontFamily: appFont,
          fontWeight: FontWeight.w600,
          color: p.isDark ? const Color(0xFF161A33) : Colors.white),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius18),
      collapsedShape: RoundedRectangleBorder(borderRadius: radius18),
    ),
    dividerTheme: DividerThemeData(color: p.textSecondary.withValues(alpha: 0.15)),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: radius18),
    ),
  );
}
