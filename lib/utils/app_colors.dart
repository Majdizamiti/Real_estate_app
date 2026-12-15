import 'package:flutter/material.dart';

class AppColors {
  static bool isDark = false;

  static const Color primary = Color(0xFF4C4DDC);
  static const Color primaryDark = Color(0xFF2B2A9B);

  static Color get primaryLight =>
      isDark ? const Color(0xFF27285C) : const Color(0xFFEFEFFD);

  static Color get background =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFF7F9FC);

  static Color get surface =>
      isDark ? const Color(0xFF1E293B) : Colors.white;

  static Color get surfaceElevated =>
      isDark ? const Color(0xFF283548) : const Color(0xFFF3F2FC);

  static Color get textPrimary =>
      isDark ? const Color(0xFFF1F5F9) : const Color(0xFF1E293B);

  static Color get textSecondary =>
      isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);

  static Color get textMuted =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF94A3B8);

  static const Color accentBlue = Color(0xFF38BDF8);
  static const Color accentOrange = Color(0xFFFF7A00);

  static Color get cardShadow =>
      isDark ? const Color(0x40000000) : const Color(0x0F000000);

  static Color get inputBorder =>
      isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  static Color get inputBackground =>
      isDark ? const Color(0xFF162032) : const Color(0xFFF8FAFC);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF4C4DDC),
      Color(0xFF6B6CFF),
    ],
  );
}
