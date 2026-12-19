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

// 2026-12-14: used by every button below, so they all look the same
const _buttonText = TextStyle(
    fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600, fontSize: 16);

BoxDecoration cardBox() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22), // 2026-12-14: rounder (was 18)
      border: Border.all(color: AppColors.line),
      boxShadow: const [
        // 2026-12-14: softer, wider shadow
        BoxShadow(color: Color(0x0F111C18), blurRadius: 18, offset: Offset(0, 6))
      ],
    );

// 2026-12-14: one place for the text field outline
OutlineInputBorder _fieldBorder(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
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

      // 2026-12-14: pill-shaped, taller buttons (the main change for a friendlier feel)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: const StadiumBorder(),
          textStyle: _buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.line, width: 1.5),
          foregroundColor: AppColors.text,
          textStyle: _buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
          foregroundColor: AppColors.primary,
          textStyle: _buttonText,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: CircleBorder(),
      ),

      navigationBarTheme: const NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.mint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),

      // 2026-12-14: filled, rounder text fields with a green focus outline
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: _fieldBorder(AppColors.line),
        enabledBorder: _fieldBorder(AppColors.line),
        focusedBorder: _fieldBorder(AppColors.primary, 1.8),
        errorBorder: _fieldBorder(AppColors.danger),
        focusedErrorBorder: _fieldBorder(AppColors.danger, 1.8),
      ),

      // 2026-12-14: sliders in the brand green
      sliderTheme: const SliderThemeData(
        trackHeight: 6,
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.line,
        thumbColor: AppColors.primary,
        overlayColor: Color(0x2215803D),
      ),

      // 2026-12-14: bottom sheet with rounded top and a small drag handle
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),

      // 2026-12-14: floating, rounded messages (used by Undo after a swipe delete)
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: TextStyle(fontFamily: 'Inter', color: Colors.white),
        actionTextColor: AppColors.mint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
    );