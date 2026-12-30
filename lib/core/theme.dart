import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_style.dart';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? AppStyle.darkBackground : AppStyle.lightBackground;
  final surface = dark ? AppStyle.darkSurface : AppStyle.lightSurface;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppStyle.primary,
        brightness: brightness,
      ).copyWith(
        primary: AppStyle.primary,
        onPrimary: Colors.white,
        secondary: AppStyle.secondary,
        error: AppStyle.danger,
        surface: surface,
      );
  final base = ThemeData(colorScheme: scheme);
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppStyle.radius),
  );

  return base.copyWith(
    scaffoldBackgroundColor: background,
    textTheme: GoogleFonts.getTextTheme(AppStyle.fontFamily, base.textTheme),
    appBarTheme: AppBarTheme(backgroundColor: background),
    cardTheme: CardThemeData(color: surface, shape: shape),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppStyle.radius),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: shape,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    // Makes Clerk's sign-in screens follow your colors.
    extensions: [
      ClerkThemeExtension(
        colors: ClerkThemeColors(
          background: surface,
          altBackground: background,
          borderSide: scheme.outlineVariant,
          text: scheme.onSurface,
          icon: scheme.onSurfaceVariant,
          lightweightText: scheme.onSurfaceVariant,
          error: AppStyle.danger,
          accent: AppStyle.primary,
        ),
      ),
    ],
  );
}

/// Light/dark choice, remembered on the device.
final themeMode = ValueNotifier<ThemeMode>(AppStyle.themeMode);

Future<void> loadThemeMode() async {
  final saved = (await SharedPreferences.getInstance()).getString('theme');
  themeMode.value = ThemeMode.values.asNameMap()[saved] ?? AppStyle.themeMode;
}

Future<void> saveThemeMode(ThemeMode mode) async {
  themeMode.value = mode;
  await (await SharedPreferences.getInstance()).setString('theme', mode.name);
}
