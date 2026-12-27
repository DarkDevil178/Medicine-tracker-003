import 'package:flutter/material.dart';

/// One rule for the whole app: only subscriptions get colour. Buttons, tabs
/// and text stay in ink, so every coloured thing on screen is money leaving.
class Pal {
  final bool dark;
  final Color page, surface, ink, mute, line, warn;
  final List<Color> series;
  const Pal(this.dark, this.page, this.surface, this.ink, this.mute, this.line, this.warn, this.series);

  static const light = Pal(
    false,
    Color(0xFFF1F3F8), Color(0xFFFFFFFF), Color(0xFF161D33), Color(0xFF5A637C), //
    Color(0xFFDCE1EC), Color(0xFF8A5A00),
    [
      Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894), Color(0xFFF2A600), //
      Color(0xFFEE7FAC), Color(0xFF008A17), Color(0xFF6A4CE2), Color(0xFFEC4647),
    ],
  );
  static const night = Pal(
    true,
    Color(0xFF12172A), Color(0xFF1B2138), Color(0xFFEEF1FA), Color(0xFF9AA4C0), //
    Color(0xFF2C3452), Color(0xFFFBC04A),
    [
      Color(0xFF338CED), Color(0xFFE76624), Color(0xFF00A888), Color(0xFFD28E05), //
      Color(0xFFE24D8B), Color(0xFF0AAC23), Color(0xFF9887EF), Color(0xFFEB6263),
    ],
  );

  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? night : light;

  /// Grey for "Everything else".
  Color get rest => dark ? const Color(0xFF6B7492) : const Color(0xFF9AA3B8);
  Color sub(int? i) => i == null || i < 0 ? rest : series[i % 8];
}

const colorNames = ['Blue', 'Orange', 'Teal', 'Yellow', 'Pink', 'Green', 'Violet', 'Red'];

ThemeData buildTheme(Pal p) {
  final scheme = ColorScheme(
    brightness: p.dark ? Brightness.dark : Brightness.light,
    primary: p.ink,
    onPrimary: p.page,
    primaryContainer: p.line,
    onPrimaryContainer: p.ink,
    secondary: p.ink,
    onSecondary: p.page,
    secondaryContainer: p.line,
    onSecondaryContainer: p.ink,
    error: p.dark ? const Color(0xFFFF8A8A) : const Color(0xFFB3261E),
    onError: p.dark ? p.page : Colors.white,
    surface: p.surface,
    onSurface: p.ink,
    onSurfaceVariant: p.mute,
    outline: p.mute,
    outlineVariant: p.line,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Jakarta');
  return base.copyWith(
    scaffoldBackgroundColor: p.page,
    dividerColor: p.line,
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.page,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle:
          TextStyle(fontFamily: 'Jakarta', fontSize: 19, fontWeight: FontWeight.w700, color: p.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.line,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Jakarta',
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.ink : p.mute,
          )),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.ink : p.mute)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(64, 48),
        side: BorderSide(color: p.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.ink,
      foregroundColor: p.page,
      elevation: 2,
      extendedTextStyle:
          const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: TextStyle(color: p.mute),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ink, width: 2)),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.ink,
      inactiveTrackColor: p.line,
      thumbColor: p.ink,
      overlayColor: p.ink.withValues(alpha: 0.1),
      trackHeight: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(fontFamily: 'Jakarta', color: p.page, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
