import 'package:flutter/material.dart';

/// THE STYLE FILE. Change the look of the whole app here.
class AppStyle {
  // Colors
  static const primary = Color(0xFF4F46E5);
  static const secondary = Color(0xFF14B8A6);
  static const danger = Color(0xFFDC2626);
  static const lightBackground = Color(0xFFF8F8FC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const darkBackground = Color(0xFF0F0F14);
  static const darkSurface = Color(0xFF1A1A22);

  // Glass tint over the live camera
  static const cameraTint = Color(0x59E5735A);

  // Any Google Fonts name: 'Inter', 'Poppins', 'Nunito', 'Roboto'...
  static const fontFamily = 'Inter';

  // Default theme: ThemeMode.system, ThemeMode.light or ThemeMode.dark
  static const themeMode = ThemeMode.system;

  // Shape and spacing
  static const radius = 14.0;
  static const spacing = 16.0;

  // Animation
  static const fast = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 600);
  static const splashMinimum = Duration(milliseconds: 1400);
  static const curve = Curves.easeOutCubic;
}
