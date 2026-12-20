import 'package:flutter/material.dart';
import 'app_colors.dart';

// 2026-12-20: heading and digits are now getters, because the text colour changes in dark mode
TextStyle get heading => TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontWeight: FontWeight.w700,
    fontSize: 24,
    color: AppColors.text);

TextStyle get digits => TextStyle(
    fontFamily: 'Inter',
    fontSize: 48,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    fontFeatures: const [FontFeature.tabularFigures()]);

// 2026-12-14: used by every button below, so they all look the same
const _buttonText = TextStyle(
    fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600, fontSize: 16);

BoxDecoration cardBox() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22), // 2026-12-14: rounder (was 18)
      border: Border.all(color: AppColors.line),
      boxShadow: [
        // 2026-12-14: softer, wider shadow (2026-12-20: its colour now follows dark mode)
        BoxShadow(color: AppColors.shadow, blurRadius: 18, offset: const Offset(0, 6))
      ],
    );

// 2026-12-14: one place for the text field outline
OutlineInputBorder _fieldBorder(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );

// 2026-12-20: built again whenever the theme changes, so it reads the current palette
ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: AppColors.dark ? Brightness.dark : Brightness.light, // 2026-12-20
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(
          brightness: AppColors.dark ? Brightness.dark : Brightness.light, // 2026-12-20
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
          side: BorderSide(color: AppColors.line, width: 1.5),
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
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const CircleBorder(),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: AppColors.surface, // 2026-12-20: was Colors.white
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.mint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),

      // 2026-12-14: filled, rounder text fields with a green focus outline
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface, // 2026-12-20: was Colors.white
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: _fieldBorder(AppColors.line),
        enabledBorder: _fieldBorder(AppColors.line),
        focusedBorder: _fieldBorder(AppColors.primary, 1.8),
        errorBorder: _fieldBorder(AppColors.danger),
        focusedErrorBorder: _fieldBorder(AppColors.danger, 1.8),
      ),

      // 2026-12-14: sliders in the brand green
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.line,
        thumbColor: AppColors.primary,
        overlayColor: AppColors.primary.withAlpha(34),
      ),

      // 2026-12-14: bottom sheet with rounded top and a small drag handle
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface, // 2026-12-20: was Colors.white
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),

      // 2026-12-14: floating, rounded messages (used by Undo after a swipe delete)
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.snack, // 2026-12-20: was AppColors.text, which turns light in dark mode
        contentTextStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white),
        actionTextColor: const Color(0xFF86EFAC), // 2026-12-20: a fixed light green that reads on both
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
    );