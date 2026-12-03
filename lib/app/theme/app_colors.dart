// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Centralized color palette for light and dark library themes.
abstract final class AppColors {
  static const Color primary = Color(0xFF1E3A5F);
  static const Color primaryContainer = Color(0xFFD6E4F7);
  static const Color secondary = Color(0xFFB4691E);
  static const Color secondaryContainer = Color(0xFFFBE5CE);

  // Light surface & text
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF16202C);
  static const Color lightTextSecondary = Color(0xFF5A6778);
  static const Color lightBorder = Color(0xFFDCE2EC);

  // Dark surface & text
  static const Color darkPrimary = Color(0xFF8DB7F0);
  static const Color darkBackground = Color(0xFF0F151D);
  static const Color darkSurface = Color(0xFF18222F);
  static const Color darkTextPrimary = Color(0xFFF0F4F8);
  static const Color darkTextSecondary = Color(0xFFA0AEC0);
  static const Color darkBorder = Color(0xFF2B3A4D);

  // Semantic
  static const Color error = Color(0xFFC62828);
  static const Color darkError = Color(0xFFEF5350);
  static const Color success = Color(0xFF2E7D32);
}
