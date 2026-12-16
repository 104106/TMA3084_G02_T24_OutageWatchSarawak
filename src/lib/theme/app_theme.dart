import 'package:flutter/material.dart';

/// Semantic alert palette ensuring WCAG 2.2 AA (>= 4.5:1) contrast for
/// inline error banners and persistent amber offline warnings.
class AppAlertPalette extends ThemeExtension<AppAlertPalette> {
  final Color offlineBackground;
  final Color offlineBorder;
  final Color offlineForeground;
  final Color errorBackground;
  final Color errorBorder;
  final Color errorForeground;

  const AppAlertPalette({
    required this.offlineBackground,
    required this.offlineBorder,
    required this.offlineForeground,
    required this.errorBackground,
    required this.errorBorder,
    required this.errorForeground,
  });

  static const light = AppAlertPalette(
    offlineBackground: Color(0xFFFDE68A),
    offlineBorder: Color(0xFFD97706),
    offlineForeground: Color(0xFF1C1B1F),
    errorBackground: Color(0xFFFEF2F2),
    errorBorder: Color(0xFFDC2626),
    errorForeground: Color(0xFF991B1B),
  );

  static const dark = AppAlertPalette(
    offlineBackground: Color(0xFF3B2506),
    offlineBorder: Color(0xFFFDB913),
    offlineForeground: Color(0xFFFDE68A),
    errorBackground: Color(0xFF3F1219),
    errorBorder: Color(0xFFF87171),
    errorForeground: Color(0xFFFECACA),
  );

  @override
  AppAlertPalette copyWith({
    Color? offlineBackground,
    Color? offlineBorder,
    Color? offlineForeground,
    Color? errorBackground,
    Color? errorBorder,
    Color? errorForeground,
  }) =>
      AppAlertPalette(
        offlineBackground: offlineBackground ?? this.offlineBackground,
        offlineBorder: offlineBorder ?? this.offlineBorder,
        offlineForeground: offlineForeground ?? this.offlineForeground,
        errorBackground: errorBackground ?? this.errorBackground,
        errorBorder: errorBorder ?? this.errorBorder,
        errorForeground: errorForeground ?? this.errorForeground,
      );

  @override
  AppAlertPalette lerp(ThemeExtension<AppAlertPalette>? other, double t) {
    if (other is! AppAlertPalette) return this;
    return AppAlertPalette(
      offlineBackground:
          Color.lerp(offlineBackground, other.offlineBackground, t)!,
      offlineBorder: Color.lerp(offlineBorder, other.offlineBorder, t)!,
      offlineForeground:
          Color.lerp(offlineForeground, other.offlineForeground, t)!,
      errorBackground: Color.lerp(errorBackground, other.errorBackground, t)!,
      errorBorder: Color.lerp(errorBorder, other.errorBorder, t)!,
      errorForeground: Color.lerp(errorForeground, other.errorForeground, t)!,
    );
  }
}

/// Crisp, flat Material Design 3 high-contrast themes aligned with
/// Sarawak Energy Berhad (SEB) utility branding (WCAG 2.2 AA >= 4.5:1).
class AppTheme {
  static const Color sebHydroBlue = Color(0xFF005DAA);
  static const Color sebEnergyGold = Color(0xFFFDB913);
  static const Color scaffoldBackground = Color(0xFFF5F7FA);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFDDE3EA);
  static const Color inputFill = Color(0xFFF8FAFC);
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color primaryText = Color(0xFF1C1B1F);
  static const Color secondaryText = Color(0xFF4B5563);

  static ThemeData get lightTheme {
    final base = ColorScheme.fromSeed(
      seedColor: sebHydroBlue,
      brightness: Brightness.light,
    );
    final colorScheme = base.copyWith(
      primary: sebHydroBlue,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDCEBFA),
      onPrimaryContainer: const Color(0xFF002A52),
      secondary: sebEnergyGold,
      onSecondary: primaryText,
      surface: scaffoldBackground,
      surfaceContainer: cardSurface,
      surfaceContainerHigh: const Color(0xFFEEF2F6),
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      outline: inputBorder,
      outlineVariant: cardBorder,
      error: const Color(0xFFB91C1C),
      onError: Colors.white,
      errorContainer: const Color(0xFFFEF2F2),
      onErrorContainer: const Color(0xFF991B1B),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      alerts: AppAlertPalette.light,
      fillColor: inputFill,
    );
  }

  static ThemeData get darkTheme {
    final base = ColorScheme.fromSeed(
      seedColor: sebHydroBlue,
      brightness: Brightness.dark,
    );
    final colorScheme = base.copyWith(
      primary: const Color(0xFF60A5FA),
      onPrimary: const Color(0xFF0B1320),
      secondary: sebEnergyGold,
      onSecondary: primaryText,
      surface: const Color(0xFF0F172A),
      surfaceContainer: const Color(0xFF1E293B),
      surfaceContainerHigh: const Color(0xFF283548),
      onSurface: const Color(0xFFF8FAFC),
      onSurfaceVariant: const Color(0xFFCBD5E1),
      outline: const Color(0xFF64748B),
      outlineVariant: const Color(0xFF334155),
      error: const Color(0xFFFCA5A5),
      onError: const Color(0xFF450A0A),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      alerts: AppAlertPalette.dark,
      fillColor: const Color(0xFF1E293B),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppAlertPalette alerts,
    required Color fillColor,
  }) {
    final fieldRadius = BorderRadius.circular(10);
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [alerts],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surfaceContainer,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fillColor,
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.onSurfaceVariant,
        labelStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withOpacity(0.8),
        ),
        helperStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
        errorStyle: TextStyle(
          color: colorScheme.error,
          fontWeight: FontWeight.w500,
        ),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: colorScheme.outline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: colorScheme.outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: colorScheme.error, width: 1.25),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }
}
