import 'package:flutter/material.dart';

/// Khmer manuscript-inspired palette.
///
/// Colors evoke the look of Sastra Slëk Rëet — palm-leaf manuscripts:
/// aged parchment cream, palm-leaf brown, ochre gold, and ink sepia.
class AppColors {
  AppColors._();

  // Backgrounds — aged palm leaf / parchment
  static const Color parchment = Color(0xFFF5EDD7);
  static const Color parchmentLight = Color(0xFFFBF6E4);
  static const Color parchmentDark = Color(0xFFE8DBB5);

  // Primary — palm-leaf brown / sepia ink
  static const Color sepia = Color(0xFF6B4423);
  static const Color sepiaDark = Color(0xFF3D2817);
  static const Color sepiaSoft = Color(0xFF8B5A2B);

  // Accent — temple ochre / monk-robe gold
  static const Color ochre = Color(0xFFC49B5C);
  static const Color ochreDeep = Color(0xFFA8772E);

  // Decorative red — used sparingly, as in manuscript flourishes
  static const Color manuscriptRed = Color(0xFFB33A3A);

  // Text
  static const Color inkPrimary = Color(0xFF3D2817);
  static const Color inkSecondary = Color(0xFF6B4423);
  static const Color inkMuted = Color(0xFF8A7355);

  // Bubbles
  static const Color userBubble = Color(0xFF6B4423);
  static const Color userBubbleText = Color(0xFFFBF6E4);
  static const Color assistantBubble = Color(0xFFFBF6E4);
  static const Color assistantBubbleText = Color(0xFF3D2817);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);

    return base.copyWith(
      colorScheme: const ColorScheme.light(
        primary: AppColors.sepia,
        onPrimary: AppColors.parchmentLight,
        secondary: AppColors.ochre,
        onSecondary: AppColors.sepiaDark,
        surface: AppColors.parchmentLight,
        onSurface: AppColors.inkPrimary,
        error: AppColors.manuscriptRed,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: AppColors.parchment,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.parchment,
        foregroundColor: AppColors.inkPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: AppColors.inkPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      textTheme: _textTheme(base.textTheme),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.parchmentLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: const TextStyle(color: AppColors.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.parchmentDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.parchmentDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.ochreDeep, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.sepia,
          foregroundColor: AppColors.parchmentLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.sepia),
      dividerColor: AppColors.parchmentDark,
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
          displayMedium: base.displayMedium?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w700,
          ),
          headlineLarge: base.headlineLarge?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w700,
          ),
          headlineMedium: base.headlineMedium?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w600,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w600,
          ),
          titleLarge: base.titleLarge?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: base.titleMedium?.copyWith(
            color: AppColors.inkPrimary,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: base.bodyLarge?.copyWith(
            color: AppColors.inkPrimary,
            height: 1.45,
          ),
          bodyMedium: base.bodyMedium?.copyWith(
            color: AppColors.inkPrimary,
            height: 1.45,
          ),
          bodySmall: base.bodySmall?.copyWith(color: AppColors.inkSecondary),
          labelLarge:
              base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        )
        .apply(
          bodyColor: AppColors.inkPrimary,
          displayColor: AppColors.inkPrimary,
        );
  }
}
