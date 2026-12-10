import 'package:flutter/material.dart';

/// JovaSoft identity tokens, shared with BoolLab: white canvas, near-black
/// ink for primary actions, soft grey cards, hairline borders and a single
/// blue accent. Semantic greens/reds are only used for verdicts.
class AppColors {
  AppColors._();

  static const Color ink = Color(0xFF111111);
  static const Color body = Color(0xFF374151);
  static const Color muted = Color(0xFF5F6670);
  static const Color mutedSoft = Color(0xFF9CA3AF);
  static const Color line = Color(0xFF6B7280);

  static const Color canvas = Color(0xFFFFFFFF);
  static const Color surfaceCard = Color(0xFFF5F5F5);
  static const Color surfaceSoft = Color(0xFFF8F9FA);
  static const Color hairline = Color(0xFFE5E7EB);

  static const Color accent = Color(0xFF3B82F6);
  static const Color accentStrong = Color(0xFF2563EB);
  static const Color accentDeep = Color(0xFF1D4ED8);
  static const Color accentSoft = Color(0xFFE6EFFE);

  static const Color success = Color(0xFF059669);
  static const Color successDeep = Color(0xFF065F46);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color error = Color(0xFFDC2626);
  static const Color errorDeep = Color(0xFF991B1B);
  static const Color errorSoft = Color(0xFFFEF2F2);
}
