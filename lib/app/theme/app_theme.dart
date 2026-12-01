import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  // Brand accents
  static const primary = Color(0xFFB4F72E); // Pepe Neon Lime
  static const primaryDark = Color(0xFF4D7C0F); // Olive lime (legacy secondary accent)
  static const ink = Color(0xFF111111); // High-contrast black ink & border
  static const onPrimary = Color(0xFF111111);

  // Dark Theme tokens (Neobrutalist Pure Black)
  static const darkBackground = Color(0xFF0D0D0D);
  static const darkSurface = Color(0xFF1A1A1A);
  static const darkSurfaceElevated = Color(0xFF242424);
  static const darkBorder = Color(0xFF2E2E2E);
  static const darkHardShadow = Color(0xFF424242);
  static const darkTextPrimary = Color(0xFFFFFFFF);
  static const darkTextSecondary = Color(0xFFA1A1AA);

  // Light Theme tokens (Neobrutalist Sport)
  static const lightBackground = Color(0xFFF7F4EB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFE5E2D7);
  static const lightProgressTrack = Color(0xFFE5E2D7);
  static const lightBorder = Color(0xFF111111);
  static const lightTextPrimary = Color(0xFF111111);
  static const lightTextSecondary = Color(0xFF4B5563);

  // Semantic accents
  static const water = Color(0xFF38BDF8);
  static const protein = Color(0xFFF97316);
  static const carbs = Color(0xFFFBBF24);
  static const fat = Color(0xFFEC4899);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFF43F5E);
  static const success = Color(0xFFB4F72E);
  static const successGreen = Color(0xFF10B981);

  // Backwards-compatibility aliases
  static const background = darkBackground;
  static const surface = darkSurface;
  static const surfaceStrong = darkSurfaceElevated;
  static const border = darkBorder;
  static const textPrimary = darkTextPrimary;
  static const textSecondary = darkTextSecondary;
  static const accent = primary;
}

/// Shared decoration helpers supporting both Neobrutalist Light and Dark themes.
abstract final class AppDecorations {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Primary card decoration: crisp border + hard offset shadow (3, 4) in both Light and Dark modes.
  static BoxDecoration primaryCard(
    BuildContext context, {
    Color? color,
    double radius = 18,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      color: color ?? (dark ? AppColors.darkSurface : AppColors.lightSurface),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark ? AppColors.darkHardShadow : AppColors.ink,
        width: 1.8,
      ),
      boxShadow: [
        BoxShadow(
          color: dark ? AppColors.darkHardShadow : AppColors.ink,
          offset: const Offset(3, 4),
          blurRadius: 0,
        ),
      ],
    );
  }

  /// Subtle card / chip / quick-action decoration: crisp 1.5px border without offset shadow.
  static BoxDecoration subtleBox(
    BuildContext context, {
    Color? color,
    double radius = 14,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      color: color ??
          (dark ? AppColors.darkSurfaceElevated : AppColors.lightSurface),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark ? AppColors.darkBorder : AppColors.ink,
        width: 1.5,
      ),
    );
  }

  /// Highlighted Pepe lime pill / badge with black border and #111111 contrast in both modes.
  static BoxDecoration limePill(
    BuildContext context, {
    double radius = 12,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark ? const Color(0xFF000000) : AppColors.ink,
        width: 1.5,
      ),
    );
  }

  /// Progress track color (#E5E2D7 warm cream in light mode, #242424 neutral charcoal in dark mode).
  static Color progressTrack(BuildContext context) {
    return isDark(context)
        ? AppColors.darkSurfaceElevated
        : AppColors.lightProgressTrack;
  }

  /// High-contrast accent ink for icons/text on card surface (#FFFFFF / #1A1A1A).
  static Color accentInk(BuildContext context) {
    return isDark(context) ? AppColors.primary : AppColors.ink;
  }

  /// High-contrast ink for icons/text placed directly on Pepe lime (#B4F72E).
  static Color onLime(BuildContext context) => AppColors.ink;

  /// Wraps primary FilledButtons with the hard offset shadow (3, 4) in both Light and Dark modes.
  static BoxDecoration primaryButtonShadow(
    BuildContext context, {
    double radius = 14,
  }) {
    final dark = isDark(context);
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: dark ? AppColors.darkHardShadow : AppColors.ink,
          offset: const Offset(3, 4),
          blurRadius: 0,
        ),
      ],
    );
  }
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const pill = 999.0;
}

abstract final class AppTheme {
  static TextTheme _buildTextTheme({
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final base = ThemeData(brightness: Brightness.light).textTheme;
    final jakarta = GoogleFonts.plusJakartaSansTextTheme(base);

    return jakarta.copyWith(
      displayLarge: jakarta.displayLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: jakarta.displayMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displaySmall: jakarta.displaySmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineLarge: jakarta.headlineLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: jakarta.headlineMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: jakarta.headlineSmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      titleLarge: jakarta.titleLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: jakarta.titleMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleSmall: jakarta.titleSmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      bodyLarge: jakarta.bodyLarge?.copyWith(
        color: textPrimary,
        fontSize: 16,
        height: 1.45,
      ),
      bodyMedium: jakarta.bodyMedium?.copyWith(
        color: textSecondary,
        fontSize: 14,
        height: 1.4,
      ),
      bodySmall: jakarta.bodySmall?.copyWith(
        color: textSecondary,
        fontSize: 12,
        height: 1.35,
      ),
      labelLarge: jakarta.labelLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelMedium: jakarta.labelMedium?.copyWith(
        color: textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelSmall: jakarta.labelSmall?.copyWith(
        color: textSecondary,
        fontSize: 11,
        letterSpacing: 0.1,
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = const ColorScheme.dark(
      primary: Color(0xFFB4F72E),
      onPrimary: Color(0xFF111111),
      secondary: Color(0xFFB4F72E),
      onSecondary: Color(0xFF111111),
      primaryContainer: Color(0xFFB4F72E),
      onPrimaryContainer: Color(0xFF111111),
      secondaryContainer: Color(0xFFB4F72E),
      onSecondaryContainer: Color(0xFF111111),
      surface: Color(0xFF1A1A1A),
      surfaceContainer: Color(0xFF1A1A1A),
      surfaceContainerHigh: Color(0xFF242424),
      surfaceContainerHighest: Color(0xFF242424),
      onSurface: Color(0xFFFFFFFF),
      onSurfaceVariant: Color(0xFFA1A1AA),
      outline: Color(0xFF2E2E2E),
      outlineVariant: Color(0xFF2E2E2E),
      error: Color(0xFFF43F5E),
      onError: Color(0xFFFFFFFF),
    );

    final textTheme = _buildTextTheme(
      textPrimary: const Color(0xFFFFFFFF),
      textSecondary: const Color(0xFFA1A1AA),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0D0D0D),
      canvasColor: const Color(0xFF0D0D0D),
      cardColor: const Color(0xFF1A1A1A),
      dividerColor: const Color(0xFF2E2E2E),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFF0D0D0D),
        foregroundColor: const Color(0xFFFFFFFF),
        iconTheme: const IconThemeData(color: Color(0xFFFFFFFF)),
        actionsIconTheme: const IconThemeData(color: Color(0xFFFFFFFF)),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFFFFFFFF),
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF1A1A1A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF424242), width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB4F72E),
          foregroundColor: const Color(0xFF111111),
          elevation: 0,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF424242), width: 1.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFFFFFFFF),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFF1A1A1A),
          foregroundColor: const Color(0xFFFFFFFF),
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF242424),
          foregroundColor: const Color(0xFFFFFFFF),
          elevation: 0,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFFB4F72E),
        foregroundColor: const Color(0xFF111111),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF424242), width: 1.8),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFB4F72E);
            }
            return const Color(0xFF1A1A1A);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF111111);
            }
            return const Color(0xFFFFFFFF);
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
          ),
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF111111);
          }
          return const Color(0xFFFFFFFF);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFFB4F72E);
          }
          return const Color(0xFF242424);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Color(0xFF2E2E2E)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1A1A1A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF2E2E2E), width: 1.8),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF0D0D0D),
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1A1A1A),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFB4F72E), width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF43F5E), width: 1.5),
        ),
        labelStyle: const TextStyle(color: Color(0xFFA1A1AA)),
        hintStyle: const TextStyle(color: Color(0xFFA1A1AA)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor: const Color(0xFF1A1A1A),
        selectedColor: const Color(0xFFB4F72E),
        side: const BorderSide(color: Color(0xFF2E2E2E), width: 1.5),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFFFFFFF),
        ),
        secondaryLabelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF111111),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  static ThemeData light() {
    final colorScheme = const ColorScheme.light(
      primary: Color(0xFFB4F72E),
      onPrimary: Color(0xFF111111),
      secondary: Color(0xFFB4F72E),
      onSecondary: Color(0xFF111111),
      primaryContainer: Color(0xFFB4F72E),
      onPrimaryContainer: Color(0xFF111111),
      secondaryContainer: Color(0xFFB4F72E),
      onSecondaryContainer: Color(0xFF111111),
      surface: Color(0xFFFFFFFF),
      surfaceContainer: Color(0xFFFFFFFF),
      surfaceContainerHigh: Color(0xFFE5E2D7),
      surfaceContainerHighest: Color(0xFFE5E2D7),
      onSurface: Color(0xFF111111),
      onSurfaceVariant: Color(0xFF4B5563),
      outline: Color(0xFF111111),
      outlineVariant: Color(0xFF111111),
      error: Color(0xFFF43F5E),
      onError: Color(0xFFFFFFFF),
    );

    final textTheme = _buildTextTheme(
      textPrimary: const Color(0xFF111111),
      textSecondary: const Color(0xFF4B5563),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF7F4EB),
      canvasColor: const Color(0xFFF7F4EB),
      cardColor: const Color(0xFFFFFFFF),
      dividerColor: const Color(0xFF111111).withValues(alpha: 0.14),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFFF7F4EB),
        foregroundColor: const Color(0xFF111111),
        iconTheme: const IconThemeData(color: Color(0xFF111111)),
        actionsIconTheme: const IconThemeData(color: Color(0xFF111111)),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF111111),
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF111111), width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB4F72E),
          foregroundColor: const Color(0xFF111111),
          elevation: 0,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF111111), width: 1.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF111111),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFFFFFFFF),
          foregroundColor: const Color(0xFF111111),
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF111111), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFFFFF),
          foregroundColor: const Color(0xFF111111),
          elevation: 0,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: Color(0xFF111111), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFFB4F72E),
        foregroundColor: const Color(0xFF111111),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF111111), width: 1.8),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFB4F72E);
            }
            return const Color(0xFFFFFFFF);
          }),
          foregroundColor: const WidgetStatePropertyAll(Color(0xFF111111)),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Color(0xFF111111), width: 1.5),
          ),
          textStyle: WidgetStatePropertyAll(
            GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return const Color(0xFF111111);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFFB4F72E);
          }
          return const Color(0xFFE5E2D7);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Color(0xFF111111)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF111111), width: 1.8),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFFF7F4EB),
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF111111),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF111111), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF111111), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF111111), width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF43F5E), width: 1.5),
        ),
        labelStyle: const TextStyle(color: Color(0xFF4B5563)),
        hintStyle: const TextStyle(color: Color(0xFF4B5563)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor: const Color(0xFFFFFFFF),
        selectedColor: const Color(0xFFB4F72E),
        side: const BorderSide(color: Color(0xFF111111), width: 1.5),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF111111),
        ),
        secondaryLabelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF111111),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}
