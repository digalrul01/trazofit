import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  static const primary = Color(0xFF0A0A0A);
  static const primaryDark = primary;
  static const ink = Color(0xFF0A0A0A);
  static const onPrimary = Color(0xFFFFFFFF);
  static const dataLime = Color(0xFFB4F000);

  // Light Theme tokens
  static const lightBackground = Color(0xFFFFFFFF);
  static const lightSurface = Color(0xFFF5F5F4);
  static const lightSurfaceElevated = Color(0xFFF5F5F4);
  static const lightProgressTrack = Color(0xFFE7E5E4);
  static const lightBorder = Color(0xFFE7E5E4);
  static const lightTextPrimary = Color(0xFF0A0A0A);
  static const lightTextSecondary = Color(0xFF57534E);

  static const darkBackground = Color(0xFF0A0A0A);
  static const darkSurface = Color(0xFF171717);
  static const darkSurfaceElevated = Color(0xFF262626);
  static const darkBorder = Color(0xFF262626);
  static const darkHardShadow = darkBorder;
  static const darkTextPrimary = Color(0xFFFAFAFA);
  static const darkTextSecondary = Color(0xFFA8A29E);
  static const darkMacroSecondary = Color(0xFFD6D3D1);

  // Monochrome data and semantic tokens
  static const protein = Color(0xFF0A0A0A);
  static const carbs = Color(0xFF57534E);
  static const fat = Color(0xFFA8A29E);
  static const water = Color(0xFF57534E);
  static const warning = Color(0xFF57534E);
  static const destructive = Color(0xFFDC2626);
  static const destructiveDark = Color(0xFFF87171);
  static const error = destructive;
  static const errorSurface = Color(0xFFF5F5F4);
  static const success = primary;
  static const successGreen = primaryDark;

  // Backwards-compatibility aliases
  static const background = darkBackground;
  static const surface = darkSurface;
  static const surfaceStrong = darkSurfaceElevated;
  static const border = darkBorder;
  static const textPrimary = darkTextPrimary;
  static const textSecondary = darkTextSecondary;
  static const accent = primary;
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.limeFill,
    required this.limeTextAccent,
    required this.onLime,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.floatingBarBackground,
    required this.floatingBarBorder,
    required this.floatingBarSelectedBackground,
    required this.floatingBarSelectedForeground,
    required this.floatingBarUnselectedForeground,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color limeFill;
  final Color limeTextAccent;
  final Color onLime;
  final Color protein;
  final Color carbs;
  final Color fat;
  final Color floatingBarBackground;
  final Color floatingBarBorder;
  final Color floatingBarSelectedBackground;
  final Color floatingBarSelectedForeground;
  final Color floatingBarUnselectedForeground;

  static const light = AppThemeTokens(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceElevated: AppColors.lightSurfaceElevated,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    limeFill: AppColors.primary,
    limeTextAccent: AppColors.primary,
    onLime: AppColors.onPrimary,
    protein: AppColors.protein,
    carbs: AppColors.carbs,
    fat: AppColors.fat,
    floatingBarBackground: AppColors.lightBackground,
    floatingBarBorder: AppColors.lightBorder,
    floatingBarSelectedBackground: AppColors.primary,
    floatingBarSelectedForeground: AppColors.onPrimary,
    floatingBarUnselectedForeground: AppColors.lightTextSecondary,
  );

  static const dark = AppThemeTokens(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkSurfaceElevated,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    limeFill: AppColors.darkTextPrimary,
    limeTextAccent: AppColors.darkTextPrimary,
    onLime: AppColors.darkBackground,
    protein: AppColors.darkTextPrimary,
    carbs: AppColors.darkMacroSecondary,
    fat: AppColors.darkTextSecondary,
    floatingBarBackground: AppColors.darkSurface,
    floatingBarBorder: AppColors.darkBorder,
    floatingBarSelectedBackground: AppColors.darkTextPrimary,
    floatingBarSelectedForeground: AppColors.darkBackground,
    floatingBarUnselectedForeground: AppColors.darkTextSecondary,
  );

  @override
  AppThemeTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? limeFill,
    Color? limeTextAccent,
    Color? onLime,
    Color? protein,
    Color? carbs,
    Color? fat,
    Color? floatingBarBackground,
    Color? floatingBarBorder,
    Color? floatingBarSelectedBackground,
    Color? floatingBarSelectedForeground,
    Color? floatingBarUnselectedForeground,
  }) {
    return AppThemeTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      limeFill: limeFill ?? this.limeFill,
      limeTextAccent: limeTextAccent ?? this.limeTextAccent,
      onLime: onLime ?? this.onLime,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      floatingBarBackground:
          floatingBarBackground ?? this.floatingBarBackground,
      floatingBarBorder: floatingBarBorder ?? this.floatingBarBorder,
      floatingBarSelectedBackground:
          floatingBarSelectedBackground ?? this.floatingBarSelectedBackground,
      floatingBarSelectedForeground:
          floatingBarSelectedForeground ?? this.floatingBarSelectedForeground,
      floatingBarUnselectedForeground:
          floatingBarUnselectedForeground ??
          this.floatingBarUnselectedForeground,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      limeFill: Color.lerp(limeFill, other.limeFill, t)!,
      limeTextAccent: Color.lerp(limeTextAccent, other.limeTextAccent, t)!,
      onLime: Color.lerp(onLime, other.onLime, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbs: Color.lerp(carbs, other.carbs, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
      floatingBarBackground: Color.lerp(
        floatingBarBackground,
        other.floatingBarBackground,
        t,
      )!,
      floatingBarBorder: Color.lerp(
        floatingBarBorder,
        other.floatingBarBorder,
        t,
      )!,
      floatingBarSelectedBackground: Color.lerp(
        floatingBarSelectedBackground,
        other.floatingBarSelectedBackground,
        t,
      )!,
      floatingBarSelectedForeground: Color.lerp(
        floatingBarSelectedForeground,
        other.floatingBarSelectedForeground,
        t,
      )!,
      floatingBarUnselectedForeground: Color.lerp(
        floatingBarUnselectedForeground,
        other.floatingBarUnselectedForeground,
        t,
      )!,
    );
  }
}

/// Shared clean decoration helpers supporting Light, Dark, and System themes.
abstract final class AppDecorations {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static AppThemeTokens tokens(BuildContext context) =>
      Theme.of(context).extension<AppThemeTokens>() ??
      (isDark(context) ? AppThemeTokens.dark : AppThemeTokens.light);

  /// Primary card decoration: clean surface (#F5F6F8 / #17191E), 20px radius, 1px hairline border, no heavy offset shadows.
  static BoxDecoration primaryCard(
    BuildContext context, {
    Color? color,
    double radius = AppRadius.card,
  }) {
    final t = tokens(context);
    return BoxDecoration(
      color: color ?? t.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.border, width: 1.0),
    );
  }

  /// Subtle card / chip / quick-action decoration: crisp 1px border without shadows.
  static BoxDecoration subtleBox(
    BuildContext context, {
    Color? color,
    double radius = AppRadius.lg,
  }) {
    final t = tokens(context);
    final dark = isDark(context);
    return BoxDecoration(
      color: color ?? (dark ? t.surfaceElevated : t.background),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.border, width: 1.0),
    );
  }

  /// Neutral icon holder for informational surfaces.
  static BoxDecoration iconTile(
    BuildContext context, {
    double radius = AppRadius.md,
  }) {
    final t = tokens(context);
    return BoxDecoration(
      color: t.surfaceElevated,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.border, width: 1),
    );
  }

  /// High-contrast primary pill / badge.
  static BoxDecoration limePill(
    BuildContext context, {
    double radius = AppRadius.pill,
  }) {
    return BoxDecoration(
      color: Theme.of(context).colorScheme.primary,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: tokens(context).border, width: 1.0),
    );
  }

  /// Progress track color (#E8EAEE in light mode, #21242B in dark mode).
  static Color progressTrack(BuildContext context) {
    return isDark(context)
        ? AppColors.darkSurfaceElevated
        : AppColors.lightProgressTrack;
  }

  /// Primary color for icons and links.
  static Color accentInk(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  /// Primary color for text and links.
  static Color accentGreenInk(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  /// High-contrast destructive red for text and outlined discard actions.
  static Color destructiveInk(BuildContext context) {
    return isDark(context)
        ? AppColors.destructiveDark
        : AppColors.destructive;
  }

  /// High-contrast destructive red fill for confirm discard buttons (white text).
  static Color destructiveFill(BuildContext context) => AppColors.destructive;

  /// Foreground color for primary actions and selected states.
  static Color onLime(BuildContext context) =>
      Theme.of(context).colorScheme.onPrimary;

  /// Clean flat pill container wrapper (replaces heavy neobrutalist offset shadows).
  static BoxDecoration primaryButtonShadow(
    BuildContext context, {
    double radius = AppRadius.pill,
  }) {
    return BoxDecoration(borderRadius: BorderRadius.circular(radius));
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
  static const card = 20.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const pill = 999.0;
}

class _ChipLabelTextStyle extends TextStyle
    implements WidgetStateProperty<TextStyle> {
  _ChipLabelTextStyle({
    required TextStyle base,
    required this.unselectedColor,
    required this.selectedColor,
  }) : super(
         fontSize: base.fontSize,
         fontWeight: FontWeight.w700,
         fontFamily: base.fontFamily,
         fontFamilyFallback: base.fontFamilyFallback,
         letterSpacing: base.letterSpacing,
         height: base.height,
         color: WidgetStateColor.resolveWith(
           (states) => states.contains(WidgetState.selected)
               ? selectedColor
               : unselectedColor,
         ),
       );

  final Color unselectedColor;
  final Color selectedColor;

  @override
  TextStyle resolve(Set<WidgetState> states) {
    final isSelected = states.contains(WidgetState.selected);
    return copyWith(
      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
      color: isSelected ? selectedColor : unselectedColor,
    );
  }
}

abstract final class AppTheme {
  static ChipThemeData _buildChipTheme(AppThemeTokens t) {
    final baseLabel = GoogleFonts.plusJakartaSans(
      fontSize: 13,
      fontWeight: FontWeight.w700,
    );
    return ChipThemeData(
      shape: const StadiumBorder(),
      color: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return t.limeFill;
        }
        return t.surface;
      }),
      backgroundColor: t.surface,
      selectedColor: t.limeFill,
      checkmarkColor: t.onLime,
      side: BorderSide(color: t.border, width: 1.0),
      iconTheme: IconThemeData(color: t.textPrimary, size: 18),
      labelStyle: _ChipLabelTextStyle(
        base: baseLabel,
        unselectedColor: t.textPrimary,
        selectedColor: t.onLime,
      ),
      secondaryLabelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: t.onLime,
      ),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    );
  }
  static TextTheme _buildTextTheme({
    required Brightness brightness,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final base = ThemeData(brightness: brightness).textTheme;
    final display = GoogleFonts.plusJakartaSansTextTheme(base);
    final body = GoogleFonts.interTextTheme(base);

    return body.copyWith(
      displayLarge: display.displayLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: display.displayMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displaySmall: display.displaySmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineLarge: display.headlineLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: display.headlineMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: display.headlineSmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      titleLarge: display.titleLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: display.titleMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleSmall: display.titleSmall?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      bodyLarge: body.bodyLarge?.copyWith(
        color: textPrimary,
        fontSize: 16,
        height: 1.45,
      ),
      bodyMedium: body.bodyMedium?.copyWith(
        color: textSecondary,
        fontSize: 14,
        height: 1.42,
      ),
      bodySmall: body.bodySmall?.copyWith(
        color: textSecondary,
        fontSize: 12,
        height: 1.38,
      ),
      labelLarge: display.labelLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelMedium: body.labelMedium?.copyWith(
        color: textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelSmall: body.labelSmall?.copyWith(
        color: textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }

  static ThemeData dark() {
    const t = AppThemeTokens.dark;
    const colorScheme = ColorScheme.dark(
      primary: AppColors.darkTextPrimary,
      onPrimary: AppColors.darkBackground,
      secondary: AppColors.darkTextPrimary,
      onSecondary: AppColors.darkBackground,
      primaryContainer: AppColors.darkTextPrimary,
      onPrimaryContainer: AppColors.darkBackground,
      secondaryContainer: AppColors.darkTextPrimary,
      onSecondaryContainer: AppColors.darkBackground,
      surface: AppColors.darkSurface,
      surfaceContainer: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceElevated,
      surfaceContainerHighest: AppColors.darkSurfaceElevated,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorder,
      error: AppColors.destructiveDark,
      onError: AppColors.darkBackground,
    );

    final textTheme = _buildTextTheme(
      brightness: Brightness.dark,
      textPrimary: t.textPrimary,
      textSecondary: t.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      extensions: const [AppThemeTokens.dark],
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      cardColor: t.surface,
      dividerColor: t.border,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: t.background,
        foregroundColor: t.textPrimary,
        iconTheme: IconThemeData(color: t.textPrimary, size: 22),
        actionsIconTheme: IconThemeData(color: t.textPrimary, size: 22),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: t.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: t.border, width: 1.0),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.limeFill,
          foregroundColor: t.onLime,
          elevation: 0,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.limeTextAccent,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.surface,
          foregroundColor: t.textPrimary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: t.border, width: 1.0),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.surfaceElevated,
          foregroundColor: t.textPrimary,
          elevation: 0,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: t.border, width: 1.0),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.darkTextPrimary,
        foregroundColor: AppColors.darkBackground,
        elevation: 0,
        shape: StadiumBorder(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.limeFill;
            }
            return t.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.onLime;
            }
            return t.textPrimary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: t.border, width: 1.0)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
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
            return t.onLime;
          }
          return t.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.limeFill;
          }
          return t.surfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.limeFill;
          }
          return t.textSecondary;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          side: BorderSide(color: t.border, width: 1.0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.background,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: t.border, width: 1.0),
        ),
        contentTextStyle: GoogleFonts.inter(
          color: t.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.textPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: AppColors.error, width: 1.0),
        ),
        labelStyle: TextStyle(color: t.textSecondary),
        hintStyle: TextStyle(color: t.textSecondary),
      ),
      chipTheme: _buildChipTheme(t),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        stopIndicatorRadius: 0,
        trackGap: 0,
        circularTrackPadding: EdgeInsets.zero,
      ),
    );
  }

  static ThemeData light() {
    const t = AppThemeTokens.light;
    const colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.primary,
      onSecondary: AppColors.onPrimary,
      primaryContainer: AppColors.primary,
      onPrimaryContainer: AppColors.onPrimary,
      secondaryContainer: AppColors.primary,
      onSecondaryContainer: AppColors.onPrimary,
      surface: AppColors.lightSurface,
      surfaceContainer: AppColors.lightSurface,
      surfaceContainerHigh: AppColors.lightSurfaceElevated,
      surfaceContainerHighest: AppColors.lightSurfaceElevated,
      onSurface: AppColors.lightTextPrimary,
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline: AppColors.lightBorder,
      outlineVariant: AppColors.lightBorder,
      error: AppColors.destructive,
      onError: AppColors.onPrimary,
    );

    final textTheme = _buildTextTheme(
      brightness: Brightness.light,
      textPrimary: t.textPrimary,
      textSecondary: t.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      extensions: const [AppThemeTokens.light],
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      cardColor: t.surface,
      dividerColor: t.border,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: t.background,
        foregroundColor: t.textPrimary,
        iconTheme: IconThemeData(color: t.textPrimary, size: 22),
        actionsIconTheme: IconThemeData(color: t.textPrimary, size: 22),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: t.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: t.border, width: 1.0),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.limeFill,
          foregroundColor: t.onLime,
          elevation: 0,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.limeTextAccent,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.background,
          foregroundColor: t.textPrimary,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: t.border, width: 1.0),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.surface,
          foregroundColor: t.textPrimary,
          elevation: 0,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: t.border, width: 1.0),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        shape: StadiumBorder(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.limeFill;
            }
            return t.background;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return t.onLime;
            }
            return t.textPrimary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: t.border, width: 1.0)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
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
            return t.onLime;
          }
          return t.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.limeFill;
          }
          return AppColors.lightProgressTrack;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return t.limeFill;
          }
          return t.textSecondary;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          side: BorderSide(color: t.border, width: 1.0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.background,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.textPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: GoogleFonts.inter(
          color: AppColors.lightBackground,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: BorderSide(color: t.textPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: AppColors.error, width: 1.0),
        ),
        labelStyle: TextStyle(color: t.textSecondary),
        hintStyle: TextStyle(color: t.textSecondary),
      ),
      chipTheme: _buildChipTheme(t),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        stopIndicatorRadius: 0,
        trackGap: 0,
        circularTrackPadding: EdgeInsets.zero,
      ),
    );
  }
}
