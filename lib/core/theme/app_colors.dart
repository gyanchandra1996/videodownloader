import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Dark palette (Deep Navy & Charcoal)
  static const Color darkBackground = Color(0xFF0A0F1E);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkCard = Color(0xFF151E32);
  static const Color darkCardElevated = Color(0xFF1C2740);
  static const Color darkBorder = Color(0xFF253252);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Light palette
  static const Color lightBackground = Color(0xFFF4F6FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFF8FAFC);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // Brand accents
  static const Color electricBlue = Color(0xFF3B82F6);
  static const Color softPurple = Color(0xFF8B5CF6);
  static const Color cyanAccent = Color(0xFF06B6D4);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color roseAccent = Color(0xFFF43F5E);

  // Semantic
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Accent color presets for Settings
  static const List<Color> accentPresets = [
    electricBlue,
    softPurple,
    cyanAccent,
    emeraldAccent,
    Color(0xFFEC4899),
    amberAccent,
  ];

  // Platform colors
  static const Color youtube = Color(0xFFFF0033);
  static const Color instagram = Color(0xFFE1306C);
  static const Color facebook = Color(0xFF1877F2);
  static const Color twitter = Color(0xFF1DA1F2);
  static const Color vimeo = Color(0xFF1AB7EA);
  static const Color googleDrive = Color(0xFF34A853);
  static const Color telegram = Color(0xFF26A5E4);
  static const Color directMedia = Color(0xFF8B5CF6);
}
