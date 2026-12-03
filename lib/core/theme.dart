import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Colors that change between light and dark mode.
class Palette {
  final Color bg;
  final Color surface;
  final Color field;
  final Color divider;
  final Color text;
  final Color muted;
  final Color lightBlue;
  final Color bubbleMe;
  final Color bubbleOther;
  final Color dangerBg;
  final Color lightPurple;

  const Palette({
    required this.bg,
    required this.surface,
    required this.field,
    required this.divider,
    required this.text,
    required this.muted,
    required this.lightBlue,
    required this.bubbleMe,
    required this.bubbleOther,
    required this.dangerBg,
    required this.lightPurple,
  });

  static const Palette light = Palette(
    bg: Color(0xFFF3F6FD),
    surface: Colors.white,
    field: Color(0xFFF1F5FF),
    divider: Color(0xFFEFF2F8),
    text: Color(0xFF14213D),
    muted: Color(0xFF7B8794),
    lightBlue: Color(0xFFDCE9FF),
    bubbleMe: Color(0xFFBFD8FF),
    bubbleOther: Colors.white,
    dangerBg: Color(0xFFFFE3E6),
    lightPurple: Color(0xFFF0E0FF),
  );

  static const Palette dark = Palette(
    bg: Color(0xFF0D1220),
    surface: Color(0xFF151B2B),
    field: Color(0xFF1E2538),
    divider: Color(0xFF242C42),
    text: Color(0xFFE8EEFF),
    muted: Color(0xFF8E9AB3),
    lightBlue: Color(0xFF1C2E57),
    bubbleMe: Color(0xFF2B4FA0),
    bubbleOther: Color(0xFF1E2538),
    dangerBg: Color(0xFF3A1B24),
    lightPurple: Color(0xFF2E1F4A),
  );
}

class AppColors {
  /// Set by the app root whenever the active theme changes.
  static bool dark = false;

  static Palette get _p => dark ? Palette.dark : Palette.light;

  // Brand colors (same in both modes)
  static const Color blue = Color(0xFF1E6BFF);
  static const Color deepBlue = Color(0xFF0B3FCC);
  static const Color purple = Color(0xFF8E2DE2);
  static const Color online = Color(0xFF2ECC71);
  static const Color danger = Color(0xFFE53935);

  // Theme dependent colors
  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get field => _p.field;
  static Color get divider => _p.divider;
  static Color get text => _p.text;
  static Color get muted => _p.muted;
  static Color get lightBlue => _p.lightBlue;
  static Color get bubbleMe => _p.bubbleMe;
  static Color get bubbleOther => _p.bubbleOther;
  static Color get dangerBg => _p.dangerBg;
  static Color get lightPurple => _p.lightPurple;

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E6BFF), Color(0xFF8E2DE2)],
  );

  static const LinearGradient backdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2A7BFF), Color(0xFF5B3FE0), Color(0xFF9B3FE8)],
  );
}

/// Light / Dark / System choice, remembered between launches.
class ThemeController {
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.dark);

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      switch (p.getString('themeMode')) {
        case 'light':
          mode.value = ThemeMode.light;
          break;
        case 'system':
          mode.value = ThemeMode.system;
          break;
        default:
          mode.value = ThemeMode.dark;
      }
    } catch (_) {}
  }

  static Future<void> set(ThemeMode m) async {
    mode.value = m;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('themeMode', m.name);
    } catch (_) {}
  }
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue, brightness: b)
      .copyWith(
    primary: AppColors.blue,
    secondary: AppColors.purple,
    surface: p.surface,
    onSurface: p.text,
    onSurfaceVariant: p.muted,
    outlineVariant: p.divider,
    surfaceContainerLow: p.surface,
    surfaceContainer: p.surface,
    surfaceContainerHigh: p.surface,
    surfaceContainerHighest: p.field,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    dividerColor: p.divider,
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      indicatorColor: p.lightBlue,
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
