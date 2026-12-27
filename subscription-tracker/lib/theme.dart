import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A gradient sky plus the one accent that goes with it.
class Mood {
  final String id, name;
  final Color top, mid, glow;

  /// Sits between [mid] and [glow], so the blend stays rich and never greys.
  final Color haze;

  /// Button and highlight fill. [accentInk] is the same hue dark enough for
  /// text on a light page.
  final Color accent, accentInk;
  const Mood(this.id, this.name, this.top, this.mid, this.haze, this.glow, this.accent, this.accentInk);
}

const moods = [
  Mood('dusk', 'Dusk', Color(0xFF06161D), Color(0xFF125660), Color(0xFFB2496E), Color(0xFFFF9068), //
      Color(0xFFFF9C78), Color(0xFFAF4218)),
  Mood('forest', 'Forest', Color(0xFF06140E), Color(0xFF17573A), Color(0xFF4FA24B), Color(0xFFD3EC6E), //
      Color(0xFFCBE86A), Color(0xFF466400)),
  Mood('cobalt', 'Cobalt', Color(0xFF070F25), Color(0xFF1F429E), Color(0xFF3F7DF0), Color(0xFF86D6FF), //
      Color(0xFF8FD0FF), Color(0xFF1751B5)),
  Mood('rose', 'Rose', Color(0xFF190911), Color(0xFF71203F), Color(0xFFDB4C70), Color(0xFFFFAA92), //
      Color(0xFFFF8FA8), Color(0xFFAD2450)),
];

Mood moodById(String id) => moods.firstWhere((m) => m.id == id, orElse: () => moods.first);

/// Colours for the current page: neutrals for the mode, accent from the mood.
class Pal extends ThemeExtension<Pal> {
  final bool dark;
  final Mood mood;
  const Pal(this.dark, this.mood);

  static Pal of(BuildContext c) => Theme.of(c).extension<Pal>()!;

  static const ink0 = Color(0xFF0C1417);
  static const white = Color(0xFFF7FAFA);

  Color get page => dark ? const Color(0xFF0B1013) : const Color(0xFFF1F4F4);
  Color get surface => dark ? const Color(0xFF151C20) : const Color(0xFFFCFDFD);
  Color get raised => dark ? const Color(0xFF1F282D) : const Color(0xFFE6EBEB);
  Color get ink => dark ? const Color(0xFFEFF4F4) : ink0;
  Color get mute => dark ? const Color(0xFF97A5AA) : const Color(0xFF54646A);
  Color get line => dark ? const Color(0x14FFFFFF) : const Color(0x140C1417);

  Color get accent => mood.accent;
  Color get onAccent => ink0;

  /// Accent for text and icons on the page.
  Color get accentInk => dark ? mood.accent : mood.accentInk;
  Color get accentSoft => accentInk.withValues(alpha: dark ? 0.16 : 0.1);
  Color get warnInk => dark ? const Color(0xFFFFC65C) : const Color(0xFF855600);
  Color get goodInk => dark ? const Color(0xFF6FDDA8) : const Color(0xFF0C6B45);
  Color get badInk => dark ? const Color(0xFFFF9A94) : const Color(0xFFB3261E);

  /// Subscription colours. One set for both modes, so a card never changes.
  static const series = [
    Color(0xFF4A98F2), Color(0xFFF47A3C), Color(0xFF14B99B), Color(0xFFEBA81E), //
    Color(0xFFEE7FAC), Color(0xFF3FB34F), Color(0xFF9887EF), Color(0xFFEE5F5B),
  ];
  static const rest = Color(0xFF8C979C);
  static Color sub(int? i) => i == null || i < 0 ? rest : series[i % 8];

  @override
  Pal copyWith() => this;
  @override
  Pal lerp(ThemeExtension<Pal>? o, double t) => t < 0.5 ? this : (o as Pal? ?? this);
}

const colorNames = ['Blue', 'Orange', 'Teal', 'Yellow', 'Pink', 'Green', 'Violet', 'Red'];

// Radii: sheets 32, cards 24, fields and tiles 16, anything you press is a pill.
const rSheet = 32.0, rCard = 24.0, rField = 16.0;

const lightBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
);
const darkBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData buildTheme(bool dark, String look) {
  final p = Pal(dark, moodById(look));
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: p.accentInk,
    onPrimary: dark ? Pal.ink0 : Pal.white,
    primaryContainer: p.accentSoft,
    onPrimaryContainer: p.ink,
    secondary: p.accentInk,
    onSecondary: dark ? Pal.ink0 : Pal.white,
    secondaryContainer: p.raised,
    onSecondaryContainer: p.ink,
    error: p.badInk,
    onError: dark ? Pal.ink0 : Pal.white,
    surface: p.surface,
    onSurface: p.ink,
    onSurfaceVariant: p.mute,
    outline: p.mute,
    outlineVariant: p.line,
    surfaceTint: Colors.transparent,
    surfaceContainerHigh: p.surface,
    surfaceContainerHighest: p.raised,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Geist');
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(rField), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    extensions: [p],
    scaffoldBackgroundColor: p.page,
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rSheet)),
      titleTextStyle: TextStyle(
          fontFamily: 'Geist', fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: p.ink),
      contentTextStyle: TextStyle(fontFamily: 'Geist', fontSize: 15, height: 1.45, color: p.mute),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accentInk,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: 'Geist', fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: TextStyle(color: p.mute, fontWeight: FontWeight.w400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: border(p.line),
      enabledBorder: border(p.line),
      focusedBorder: border(p.accentInk, 2),
      errorBorder: border(p.badInk),
      focusedErrorBorder: border(p.badInk, 2),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? (dark ? Pal.ink0 : Pal.white) : p.mute),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accentInk : p.raised),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 6,
      activeTrackColor: p.accentInk,
      inactiveTrackColor: p.raised,
      thumbColor: p.accentInk,
      overlayColor: p.accentSoft,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rField)),
      contentTextStyle:
          TextStyle(fontFamily: 'Geist', fontSize: 15, fontWeight: FontWeight.w500, color: p.page),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

/// The gradient sky: deep at the top, a warm glow low on the right.
/// [t] (0 to 1) drifts the glow slowly; 0 is still.
class SkyPainter extends CustomPainter {
  final Mood m;
  final double t;
  const SkyPainter(this.m, {this.t = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [m.top, Color.lerp(m.top, m.mid, 0.55)!, m.mid],
            stops: const [0, 0.45, 1],
          ).createShader(r));
    final a = t * math.pi * 2;
    void glow(double x, double y, double radius, List<Color> colors, List<double> stops) {
      final o = Offset(size.width * x, size.height * y);
      canvas.drawRect(
          r,
          Paint()
            ..shader = RadialGradient(colors: colors, stops: stops)
                .createShader(Rect.fromCircle(center: o, radius: size.width * radius)));
    }

    final lift = Color.lerp(m.mid, Pal.white, 0.14)!;
    glow(-0.05 + 0.06 * math.sin(a), 0.42 + 0.04 * math.cos(a), 0.9,
        [lift.withValues(alpha: 0.5), lift.withValues(alpha: 0.2), lift.withValues(alpha: 0)], const [0, 0.5, 1]);
    glow(0.92 + 0.07 * math.cos(a), 1.02 + 0.03 * math.sin(a), 1.12, [
      m.glow,
      Color.lerp(m.glow, m.haze, 0.35)!.withValues(alpha: 0.94),
      m.haze.withValues(alpha: 0.66),
      m.haze.withValues(alpha: 0.22),
      m.haze.withValues(alpha: 0),
    ], const [0, 0.24, 0.5, 0.76, 1]);
  }

  @override
  bool shouldRepaint(SkyPainter o) => o.t != t || o.m.id != m.id;
}
