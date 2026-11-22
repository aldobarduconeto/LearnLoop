import 'package:flutter/material.dart';
import 'views/widgets/colors.dart';

class AppTheme {
  static ThemeData light() => forBrightness(Brightness.light);
  static ThemeData dark({bool oled = false}) =>
      forBrightness(Brightness.dark, oled: oled);

  static ThemeData forBrightness(Brightness brightness, {bool oled = false}) {
    final dark = brightness == Brightness.dark;
    final isOled = dark && oled;

    final baseScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: brightness,
    );

    final colors = baseScheme.copyWith(
      primary: dark ? const Color(0xFF818CF8) : primaryColor,
      onPrimary: dark ? const Color(0xFF0F172A) : Colors.white,
      primaryContainer: isOled
          ? const Color(0xFF131526)
          : dark
              ? const Color(0xFF1E2240)
              : const Color(0xFFEEF2FF),
      onPrimaryContainer: dark
          ? const Color(0xFFE0E7FF)
          : const Color(0xFF312E81),
      secondary: dark ? greenColor : const Color(0xFF0D9488),
      onSecondary: Colors.white,
      secondaryContainer: isOled
          ? const Color(0xFF082218)
          : dark
              ? const Color(0xFF063A29)
              : const Color(0xFFD1FAE5),
      onSecondaryContainer: dark
          ? const Color(0xFFA7F3D0)
          : const Color(0xFF064E3B),
      tertiary: dark ? purpleColor : const Color(0xFF7C3AED),
      surface: isOled
          ? Colors.black
          : dark
              ? surfaceColor
              : Colors.white,
      surfaceContainerLow: isOled
          ? const Color(0xFF060606)
          : dark
              ? const Color(0xFF131B2B)
              : const Color(0xFFF8FAFC),
      surfaceContainerHighest: isOled
          ? const Color(0xFF101010)
          : dark
              ? surfaceLightColor
              : const Color(0xFFF1F5F9),
      outlineVariant: isOled
          ? const Color(0xFF222222)
          : dark
              ? const Color(0xFF232F42)
              : const Color(0xFFE2E8F0),
    );

    final border = isOled
        ? const Color(0xFF1F1F1F)
        : colors.outlineVariant.withValues(alpha: dark ? 0.35 : 0.60);

    final scaffoldBg = isOled
        ? Colors.black
        : dark
            ? backgroundColor
            : const Color(0xFFF8FAFC);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          height: 1.25,
        ),
        headlineMedium: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          height: 1.3,
        ),
        headlineSmall: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          height: 1.4,
        ),
        titleSmall: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
        bodyLarge: TextStyle(fontSize: 15, height: 1.55),
        bodyMedium: TextStyle(fontSize: 14, height: 1.5),
        bodySmall: TextStyle(fontSize: 12.5, height: 1.45),
        labelLarge: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
      cardTheme: CardThemeData(
        color: isOled ? Colors.black : (dark ? colors.surface : Colors.white),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        elevation: dark ? 0 : 0.5,
        shadowColor: const Color(0x0A000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: 1.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isOled
            ? const Color(0xFF0A0A0A)
            : (dark ? colors.surfaceContainerLow : Colors.white),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.primary, width: 1.6),
        ),
        hintStyle: TextStyle(
          fontSize: 13.5,
          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: colors.onSurface,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colors.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isOled ? Colors.black : colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colors.primary.withValues(alpha: dark ? 0.20 : 0.12),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? colors.primary : colors.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? colors.primary : colors.onSurfaceVariant,
          );
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          side: WidgetStateProperty.all(BorderSide(color: border)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isOled ? const Color(0xFF0F0F0F) : colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isOled ? const Color(0xFF0A0A0A) : colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    );
  }
}
