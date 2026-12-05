import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Tema SNDQ Admin — Navy & Crimson (light + dark), dioptimalkan untuk
/// dashboard desktop web (sidebar + tabel + kartu KPI).
///
/// Sumber token: `design/admin/sndq_design_system.md` (versi 2.0.0).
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
        primaryContainer: AppColors.surfaceMuted,
        onPrimaryContainer: AppColors.onSurface,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onPrimary,
        secondaryContainer: AppColors.surfaceMuted,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        error: AppColors.error,
        onError: AppColors.onPrimary,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surfaceContainerLowest,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        inverseSurface: AppColors.inverseSurface,
        onInverseSurface: AppColors.inverseOnSurface,
        inversePrimary: AppColors.inversePrimary,
        surfaceTint: AppColors.primary,
      ),
      // Latar dashboard: canvas off-white.
      scaffoldBackgroundColor: AppColors.surface,
      fontFamily: bodyFamily,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, dark: false),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceContainerLowest,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: headlineFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryContainer,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(44, 44),
          side: const BorderSide(color: AppColors.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: const TextStyle(fontFamily: bodyFamily, color: AppColors.outline),
        labelStyle: const TextStyle(fontFamily: bodyFamily, color: AppColors.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.outlineVariant, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceContainerLowest,
        selectedColor: AppColors.surfaceMuted,
        side: const BorderSide(color: AppColors.outlineVariant),
        labelStyle: const TextStyle(fontFamily: bodyFamily, fontSize: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.inverseSurface,
        contentTextStyle: TextStyle(fontFamily: bodyFamily, color: AppColors.inverseOnSurface),
        behavior: SnackBarBehavior.floating,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(AppColors.surface),
        headingTextStyle: const TextStyle(
          fontFamily: bodyFamily,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          color: AppColors.onSurfaceVariant,
        ),
        dataTextStyle: const TextStyle(
          fontFamily: bodyFamily,
          fontSize: 13,
          color: AppColors.onSurface,
        ),
        dividerThickness: 1,
      ),
      // Sidebar aktif menggunakan navy (primary); indikasi via ListTile tidak
      // memakai ThemeData selector — dikontrol langsung di widget shell.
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
        primaryContainer: AppColors.midnightSoft,
        onPrimaryContainer: AppColors.onPrimary,
        secondary: AppColors.secondaryContainer,
        onSecondary: AppColors.onSecondaryContainer,
        secondaryContainer: AppColors.midnightSoft,
        onSecondaryContainer: AppColors.onPrimary,
        error: AppColors.error,
        onError: AppColors.onPrimary,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.inverseSurface,
        onSurface: AppColors.inverseOnSurface,
        onSurfaceVariant: AppColors.inverseOnSurface,
        outline: AppColors.outline,
        outlineVariant: AppColors.midnightSoft,
        inverseSurface: AppColors.surface,
        onInverseSurface: AppColors.onSurface,
        inversePrimary: AppColors.inversePrimary,
        surfaceTint: AppColors.primaryContainer,
      ),
      scaffoldBackgroundColor: AppColors.inverseSurface,
      fontFamily: bodyFamily,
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
      ),
      cardTheme: CardThemeData(
        color: AppColors.midnightSoft,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.10)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryContainer,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: bodyFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.midnightSoft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.inverseOnSurface.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryContainer, width: 2),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.inverseOnSurface.withValues(alpha: 0.10),
        thickness: 1,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(AppColors.inverseSurface),
        headingTextStyle: TextStyle(
          fontFamily: bodyFamily,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          color: AppColors.inverseOnSurface.withValues(alpha: 0.72),
        ),
        dataTextStyle: const TextStyle(
          fontFamily: bodyFamily,
          fontSize: 13,
          color: AppColors.inverseOnSurface,
        ),
        dividerThickness: 1,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, {required bool dark}) {
    final headlineColor = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    final bodyColor = dark ? AppColors.inverseOnSurface : AppColors.onSurface;
    final muted = dark
        ? AppColors.inverseOnSurface.withValues(alpha: 0.72)
        : AppColors.onSurfaceVariant;

    return base.copyWith(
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
      bodySmall: base.bodySmall?.copyWith(fontFamily: bodyFamily, color: muted),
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
      labelSmall: base.labelSmall?.copyWith(fontFamily: bodyFamily, color: muted),
    );
  }
}