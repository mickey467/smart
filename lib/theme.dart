import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const bg = Color(0xFF0B1220);
  static const card = Color(0xFF17233C);
  static const cardDeep = Color(0xFF111A2E);
  static const stroke = Color(0xFF243452);
  static const text = Color(0xFFEAF0FF);
  static const muted = Color(0xFF8593B3);
  static const accent = Color(0xFF3DD6C6);
  static const lamp = Color(0xFFFFC857);
  static const plug = Color(0xFF5BE49B);
  static const danger = Color(0xFFFF5A67);
  static const warning = Color(0xFFFFA94D);
  static const success = Color(0xFF4ADE80);
  static const info = Color(0xFF6EA8FF);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.accent, brightness: Brightness.dark),
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.text),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.card),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cardDeep,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
    ),
  );
}
