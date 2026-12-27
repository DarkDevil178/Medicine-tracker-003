import 'package:flutter/material.dart';

import 'app_themes.dart';

export 'app_themes.dart' show AppColors, AppPalette, appThemes, buildTheme, themeById;

/// The current theme's colours, plus the eight graph colours.
class Pal {
  final AppPalette a;
  const Pal(this.a);

  static Pal of(BuildContext c) => Pal(AppColors.of(c));

  static const _light = [
    Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894), Color(0xFFF2A600), //
    Color(0xFFEE7FAC), Color(0xFF008A17), Color(0xFF6A4CE2), Color(0xFFEC4647),
  ];
  static const _dark = [
    Color(0xFF338CED), Color(0xFFE76624), Color(0xFF00A888), Color(0xFFD28E05), //
    Color(0xFFE24D8B), Color(0xFF0AAC23), Color(0xFF9887EF), Color(0xFFEB6263),
  ];

  bool get dark => a.isDark;
  Color get page => a.background;
  Color get surface => a.surface;
  Color get ink => a.text;
  Color get mute => a.textSecondary;
  Color get line => a.line;
  Color get accent => a.accent;
  Color get accentSoft => a.accentSoft;
  Color get warn => StatusColors.refill;
  Color get warnInk => dark ? StatusColors.refill : const Color(0xFF8A5A00);
  Color get good => StatusColors.taken;
  Color get goodInk => dark ? StatusColors.taken : const Color(0xFF0B6B47);
  List<Color> get series => dark ? _dark : _light;

  /// Grey for "Everything else".
  Color get rest => dark ? const Color(0xFF73757E) : const Color(0xFF9A9CA5);
  Color sub(int? i) => i == null || i < 0 ? rest : series[i % 8];
}

const colorNames = ['Blue', 'Orange', 'Teal', 'Yellow', 'Pink', 'Green', 'Violet', 'Red'];
