import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Tema **Sanadiq POS — Navy & Crimson**.
///
/// Headline: Plus Jakarta Sans. Body & label: Inter.
class AppTheme {
  AppTheme._();

  static const String headlineFamily = 'Plus Jakarta Sans';
  static const String bodyFamily = 'Inter';

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onPrimary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onPrimary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryContainer,
        error: AppColors.error,
        onError: AppColors.onPrimary,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        inverseSurface: AppColors.inverseSurface,
        onInverseSurface: AppColors.inverseOnSurface,
        inversePrimary: AppColors.inversePrimary,
        surfaceTint: AppColors.primary,
      ),
      scaffoldBackgroundColor: AppColors.surface,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, dark: false),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.inverseSurface,
        foregroundColor: AppColors.inverseOnSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: headlineFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.inverseOnSurface,
        ),
        iconTheme: IconThemeData(color: AppColors.inverseOnSurface),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // CTA utama: crimson dengan teks putih.
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryContainer,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(fontFamily: bodyFamily, color: AppColors.outline),
        labelStyle: const TextStyle(fontFamily: bodyFamily, color: AppColors.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.inverseSurface,
        indicatorColor: AppColors.primaryContainer.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: bodyFamily,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AppColors.primaryContainer
                : AppColors.inverseOnSurface.withValues(alpha: 0.68),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.inverseOnSurface.withValues(alpha: 0.68),
          );
        }),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.outlineVariant, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.inverseSurface,
        contentTextStyle: TextStyle(fontFamily: bodyFamily, color: AppColors.inverseOnSurface),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        selectedColor: AppColors.primaryContainer,
        side: const BorderSide(color: AppColors.outlineVariant),
        labelStyle: const TextStyle(fontFamily: bodyFamily, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: const TextStyle(
          fontFamily: headlineFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: bodyFamily,
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.primaryContainer,
        onPrimary: AppColors.onPrimaryContainer,
        primaryContainer: AppColors.primary,
        onPrimaryContainer: AppColors.onPrimary,
        secondary: AppColors.secondaryContainer,
        onSecondary: AppColors.onSecondaryContainer,
        secondaryContainer: AppColors.secondary,
        onSecondaryContainer: AppColors.onPrimary,
        tertiary: AppColors.tertiaryContainer,
        onTertiary: AppColors.onTertiaryContainer,
        tertiaryContainer: AppColors.tertiary,
        onTertiaryContainer: AppColors.onPrimary,
        error: AppColors.error,
        onError: AppColors.onPrimary,
        errorContainer: AppColors.error,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.inverseSurface,
        onSurface: AppColors.inverseOnSurface,
        onSurfaceVariant: AppColors.inverseOnSurface,
        outline: AppColors.outline,
        outlineVariant: AppColors.outline,
        inverseSurface: AppColors.surface,
        onInverseSurface: AppColors.onSurface,
        inversePrimary: AppColors.inversePrimary,
        surfaceTint: AppColors.primaryContainer,
      ),
      scaffoldBackgroundColor: AppColors.inverseSurface,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, dark: true),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.midnightSoft,
        foregroundColor: AppColors.inverseOnSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: headlineFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.inverseOnSurface,
        ),
        iconTheme: IconThemeData(color: AppColors.inverseOnSurface),
      ),
      cardTheme: CardThemeData(
        color: AppColors.midnightSoft,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.10)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryContainer,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.midnightSoft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryContainer, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.midnightSoft,
        indicatorColor: AppColors.primaryContainer.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: bodyFamily,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AppColors.primaryContainer
                : AppColors.inverseOnSurface.withValues(alpha: 0.68),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.inverseOnSurface.withValues(alpha: 0.68),
          );
        }),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.inverseOnSurface.withValues(alpha: 0.10),
        thickness: 1,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, {required bool dark}) {
    final headlineColor = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    final bodyColor = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    final mutedColor =
        dark ? AppColors.inverseOnSurface.withValues(alpha: 0.72) : AppColors.onSurfaceVariant;

    return base.copyWith(
      // Headline → Plus Jakarta Sans
      displayLarge: base.displayLarge?.copyWith(fontFamily: headlineFamily, color: headlineColor),
      displayMedium: base.displayMedium?.copyWith(fontFamily: headlineFamily, color: headlineColor),
      displaySmall: base.displaySmall?.copyWith(fontFamily: headlineFamily, color: headlineColor),
      headlineLarge: base.headlineLarge?.copyWith(
        fontFamily: headlineFamily,
        fontWeight: FontWeight.w700,
        color: headlineColor,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontFamily: headlineFamily,
        fontWeight: FontWeight.w700,
        color: headlineColor,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontFamily: headlineFamily,
        fontWeight: FontWeight.w700,
        color: headlineColor,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontFamily: headlineFamily,
        fontWeight: FontWeight.w700,
        color: headlineColor,
      ),
      // Body & label → Inter
      titleMedium: base.titleMedium?.copyWith(
        fontFamily: bodyFamily,
        fontWeight: FontWeight.w600,
        color: bodyColor,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontFamily: bodyFamily,
        fontWeight: FontWeight.w600,
        color: bodyColor,
      ),
      bodyLarge: base.bodyLarge?.copyWith(fontFamily: bodyFamily, color: bodyColor),
      bodyMedium: base.bodyMedium?.copyWith(fontFamily: bodyFamily, color: bodyColor),
      bodySmall: base.bodySmall?.copyWith(fontFamily: bodyFamily, color: mutedColor),
      labelLarge: base.labelLarge?.copyWith(
        fontFamily: bodyFamily,
        fontWeight: FontWeight.w600,
        color: bodyColor,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontFamily: bodyFamily,
        fontWeight: FontWeight.w500,
        color: bodyColor,
      ),
      labelSmall: base.labelSmall?.copyWith(fontFamily: bodyFamily, color: mutedColor),
    );
  }
}
