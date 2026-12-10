import 'package:flutter/material.dart';
import 'app_colors.dart';

const heading = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontWeight: FontWeight.w700,
    fontSize: 24,
    color: AppColors.text);

const digits = TextStyle(
    fontFamily: 'Inter',
    fontSize: 48,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    fontFeatures: [FontFeature.tabularFigures()]);

BoxDecoration cardBox() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
      boxShadow: const [
        BoxShadow(color: Color(0x0A111C18), blurRadius: 12, offset: Offset(0, 4))
      ],
    );

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.blue,
          surface: AppColors.surface),
      navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white, indicatorColor: AppColors.mint),
      inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    );
