import 'package:flutter/material.dart';

/// Single source of truth for the app's orange/navy identity, replacing the
/// `Color.fromRGBO(...)` fields that used to be redeclared in every screen.
class AppColors {
  AppColors._();

  static const Color orange = Color(0xFFF18E11);
  static const Color orangeDark = Color(0xFFEC6212);
  static const Color navy = Color(0xFF343665);
  static const Color navyDark = Color(0xFF232539);
}
