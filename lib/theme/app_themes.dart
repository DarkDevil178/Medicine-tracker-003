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
  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, accent2],
      );

  /// Translucent card fill.
  Color get glass => isDark
      ? surface.withValues(alpha: 0.62)
      : Colors.white.withValues(alpha: 0.72);
  Color get glassBorder => isDark
      ? Colors.white.withValues(alpha: 0.09)
      : Colors.white.withValues(alpha: 0.9);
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
  static const taken = Color(0xFF34D399);
  static const missed = Color(0xFFFF5470);
  static const skipped = Color(0xFF8B8FA8);
  static const refill = Color(0xFFFFB547);
}

const appThemes = <AppThemeDef>[
  AppThemeDef(
    'neon',
    'Neon glass',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFF3F4FB),
      background2: Color(0xFFE7EAFA),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFFE8317A),
      accent2: Color(0xFF1E8FE0),
      text: Color(0xFF161A33),
      textSecondary: Color(0xFF646A8C),
      glow1: Color(0xFFFFB3D2),
      glow2: Color(0xFFB3DDFF),
      profileColors: [
        Color(0xFFFF3D8B), Color(0xFF2EA8FF), Color(0xFFB06BFF),
        Color(0xFF2FD6B9), Color(0xFFFFB547),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF12152B),
      background2: Color(0xFF232850),
      surface: Color(0xFF2A2F58),
      accent: Color(0xFFFF3D8B),
      accent2: Color(0xFF2EA8FF),
      text: Color(0xFFF4F5FC),
      textSecondary: Color(0xFF9AA0C3),
      glow1: Color(0xFFFF3D8B),
      glow2: Color(0xFF2EA8FF),
      profileColors: [
        Color(0xFFFF3D8B), Color(0xFF2EA8FF), Color(0xFFB06BFF),
        Color(0xFF2FE0C5), Color(0xFFFFB547),
      ],
    ),
  ),
  AppThemeDef(
    'blush',
    'Blush',
    AppPalette(
      brightness: Brightness.light,
      background: Color(0xFFFCE5E6),
      background2: Color(0xFFDDEEF8),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF6229EE),
      accent2: Color(0xFF9267FE),
      text: Color(0xFF161926),
      textSecondary: Color(0xFF6E7288),
      glow1: Color(0xFFF7C6D9),
      glow2: Color(0xFFC9B8FF),
      profileColors: [
        Color(0xFF6229EE), Color(0xFF9267FE), Color(0xFFF49AB0),
        Color(0xFF5BB8E8), Color(0xFFF5B85B),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF15172A),
      background2: Color(0xFF24204A),
      surface: Color(0xFF2A2650),
      accent: Color(0xFF7B4DFF),
      accent2: Color(0xFFC39FF7),
      text: Color(0xFFF4F5FC),
      textSecondary: Color(0xFFA3A7BD),
      glow1: Color(0xFF6229EE),
      glow2: Color(0xFFF49AB0),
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
      background2: Color(0xFFECEAF6),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF383847),
      accent2: Color(0xFF6B5FA8),
      text: Color(0xFF20202F),
      textSecondary: Color(0xFF6B6488),
      glow1: Color(0xFFFEDE63),
      glow2: Color(0xFF9EE1FE),
      profileColors: [
        Color(0xFFFEDE63), Color(0xFFFFA15C), Color(0xFFC3F481),
        Color(0xFFC39FF7), Color(0xFF9EE1FE),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF1B1B28),
      background2: Color(0xFF2A2A3D),
      surface: Color(0xFF383847),
      accent: Color(0xFFC3F481),
      accent2: Color(0xFF9EE1FE),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFB4B4C6),
      glow1: Color(0xFFC39FF7),
      glow2: Color(0xFF9EE1FE),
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
      background2: Color(0xFFECEBF4),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF7567C9),
      accent2: Color(0xFFE77FA8),
      text: Color(0xFF18191E),
      textSecondary: Color(0xFF5E5E6B),
      glow1: Color(0xFFC9F2C6),
      glow2: Color(0xFFFFD1E2),
      profileColors: [
        Color(0xFF8BC187), Color(0xFFFFAAC9), Color(0xFFFDD27A),
        Color(0xFF7567C9),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF131418),
      background2: Color(0xFF1F2028),
      surface: Color(0xFF26262F),
      accent: Color(0xFF8BC187),
      accent2: Color(0xFF7567C9),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFA3A3B0),
      glow1: Color(0xFF8BC187),
      glow2: Color(0xFFFFAAC9),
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
      background2: Color(0xFFE4EBFA),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF3A6FD8),
      accent2: Color(0xFF7C9CFF),
      text: Color(0xFF24293E),
      textSecondary: Color(0xFF5A6075),
      glow1: Color(0xFFBFD6FF),
      glow2: Color(0xFFFFD3CB),
      profileColors: [
        Color(0xFF8EBBFF), Color(0xFFF1AA9B), Color(0xFF9FE1CB),
        Color(0xFFFAC775), Color(0xFFC39FF7),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF1C2033),
      background2: Color(0xFF2B3252),
      surface: Color(0xFF323A5C),
      accent: Color(0xFF8EBBFF),
      accent2: Color(0xFFB9A6FF),
      text: Color(0xFFF4F5FC),
      textSecondary: Color(0xFFC2C6D6),
      glow1: Color(0xFF8EBBFF),
      glow2: Color(0xFFF1AA9B),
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
      background2: Color(0xFFF6E6E2),
      surface: Color(0xFFFFFFFF),
      accent: Color(0xFF48426D),
      accent2: Color(0xFF8A6FB3),
      text: Color(0xFF312C51),
      textSecondary: Color(0xFF6E6890),
      glow1: Color(0xFFF0C38E),
      glow2: Color(0xFFF1AA9B),
      profileColors: [
        Color(0xFFF0C38E), Color(0xFFF1AA9B), Color(0xFF9EE1FE),
        Color(0xFFC3F481),
      ],
    ),
    AppPalette(
      brightness: Brightness.dark,
      background: Color(0xFF2A2547),
      background2: Color(0xFF3D3766),
      surface: Color(0xFF4A4472),
      accent: Color(0xFFF0C38E),
      accent2: Color(0xFFF1AA9B),
      text: Color(0xFFFFFFFF),
      textSecondary: Color(0xFFC9C4E6),
      glow1: Color(0xFFF0C38E),
      glow2: Color(0xFFF1AA9B),
      profileColors: [
        Color(0xFFF0C38E), Color(0xFFF1AA9B), Color(0xFF9EE1FE),
        Color(0xFFC3F481),
      ],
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

/// Soft gradient backdrop with two glowing blobs, behind every page.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child, this.palette});
  final Widget child;
  final AppPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? AppColors.of(context);
    final glowA = p.isDark ? 0.28 : 0.55;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.background, p.background2],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-1.1, -0.95),
                    radius: 1.1,
                    colors: [p.glow1.withValues(alpha: glowA), p.glow1.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(1.2, 0.35),
                    radius: 1.0,
                    colors: [p.glow2.withValues(alpha: glowA * 0.85), p.glow2.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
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
    surface: p.isDark ? Color.alphaBlend(p.surface.withValues(alpha: 0.9), p.background) : p.surface,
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
  final radius18 = BorderRadius.circular(18);
  final pill = const StadiumBorder();
  final text = base.textTheme.apply(
    bodyColor: p.text,
    displayColor: p.text,
    fontFamily: appFont,
  );
  return base.copyWith(
    extensions: [AppColors(p)],
    scaffoldBackgroundColor: Colors.transparent,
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
        side: BorderSide(color: p.textSecondary.withValues(alpha: 0.35)),
        backgroundColor: p.glass,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: pill,
        foregroundColor: p.isDark ? p.accent2 : p.accent,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.text),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.accent,
      foregroundColor: readableOn(p.accent),
      shape: const StadiumBorder(),
      elevation: 6,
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
      selectedColor: p.accent,
      checkmarkColor: readableOn(p.accent),
      labelStyle: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600, color: p.text),
      secondaryLabelStyle: TextStyle(fontFamily: appFont, fontWeight: FontWeight.w700, color: readableOn(p.accent)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.glass,
        selectedBackgroundColor: p.accent,
        selectedForegroundColor: readableOn(p.accent),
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
