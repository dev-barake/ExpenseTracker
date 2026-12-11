import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  static const _themeKey = 'dark_theme_enabled';
  ThemeMode mode = ThemeMode.dark;

  ThemeController() {
    _load();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final dark = preferences.getBool(_themeKey);
    if (dark == null) return;
    mode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void toggle() {
    mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    SharedPreferences.getInstance().then((preferences) {
      preferences.setBool(_themeKey, mode == ThemeMode.dark);
    });
  }
}

class AppTheme {
  static ThemeData light() => _theme(
        brightness: Brightness.light,
        scaffold: const Color(0xfff4f7fb),
        surface: const Color(0xffffffff),
        surfaceContainer: const Color(0xffedf1f8),
        primary: const Color(0xff6252ff),
        onPrimary: const Color(0xffffffff),
        primaryContainer: const Color(0xffe8e5ff),
        onPrimaryContainer: const Color(0xff2d276e),
        secondary: const Color(0xff0bb7c8),
        onSecondary: const Color(0xff082f34),
        secondaryContainer: const Color(0xffc9f5f7),
        onSecondaryContainer: const Color(0xff07545c),
        tertiary: const Color(0xffff6b7a),
        onTertiary: const Color(0xffffffff),
        tertiaryContainer: const Color(0xffffe0e4),
        onTertiaryContainer: const Color(0xff7f2632),
        lime: const Color(0xff77b82a),
        limeContainer: const Color(0xffdef7bd),
        onSurface: const Color(0xff172033),
        onSurfaceVariant: const Color(0xff626b7a),
        outline: const Color(0xffccd3df),
      );

  static ThemeData dark() => _theme(
        brightness: Brightness.dark,
        scaffold: const Color(0xff0b1020),
        surface: const Color(0xff11182a),
        surfaceContainer: const Color(0xff1b2437),
        primary: const Color(0xff968cff),
        onPrimary: const Color(0xff17134f),
        primaryContainer: const Color(0xff3a3478),
        onPrimaryContainer: const Color(0xffeceaff),
        secondary: const Color(0xff45d6e3),
        onSecondary: const Color(0xff07363b),
        secondaryContainer: const Color(0xff15545a),
        onSecondaryContainer: const Color(0xffc5fbff),
        tertiary: const Color(0xffff8a98),
        onTertiary: const Color(0xff631c27),
        tertiaryContainer: const Color(0xff74323d),
        onTertiaryContainer: const Color(0xffffe1e5),
        lime: const Color(0xffb2e66f),
        limeContainer: const Color(0xff3c5a20),
        onSurface: const Color(0xffedf2ff),
        onSurfaceVariant: const Color(0xffb7c0d2),
        outline: const Color(0xff4c5870),
      );

  static ThemeData _theme({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color surfaceContainer,
    required Color primary,
    required Color onPrimary,
    required Color primaryContainer,
    required Color onPrimaryContainer,
    required Color secondary,
    required Color onSecondary,
    required Color secondaryContainer,
    required Color onSecondaryContainer,
    required Color tertiary,
    required Color onTertiary,
    required Color tertiaryContainer,
    required Color onTertiaryContainer,
    required Color lime,
    required Color limeContainer,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color outline,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: tertiary,
      onTertiary: onTertiary,
      tertiaryContainer: tertiaryContainer,
      onTertiaryContainer: onTertiaryContainer,
      error: isDark ? const Color(0xffffb4bb) : const Color(0xffc52f50),
      onError: isDark ? const Color(0xff601929) : const Color(0xffffffff),
      errorContainer:
          isDark ? const Color(0xff74313a) : const Color(0xffffdde2),
      onErrorContainer:
          isDark ? const Color(0xffffe5e8) : const Color(0xff74172a),
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant:
          isDark ? const Color(0xff303a50) : const Color(0xffdee4ed),
      surfaceContainerHighest:
          isDark ? const Color(0xff253047) : const Color(0xffdde5f0),
      surfaceContainerHigh: surfaceContainer,
      surfaceContainer: surfaceContainer,
      surfaceContainerLow:
          isDark ? const Color(0xff11182a) : const Color(0xfff8fafc),
      inverseSurface: onSurface,
      onInverseSurface: surface,
      shadow: isDark ? const Color(0xff000000) : const Color(0xff7c8799),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffold,
      dividerColor: outline,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: outline.withAlpha(isDark ? 55 : 35)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? surfaceContainer : const Color(0xfff8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        labelStyle: TextStyle(color: onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tertiary,
        foregroundColor: onTertiary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor:
            isDark ? const Color(0xff303a50) : const Color(0xffdde4ef),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: outline),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
