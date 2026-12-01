import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Medidas usadas em todo o app, para manter o mesmo ritmo visual.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 10;
  static const double radius = 14;
  static const double radiusLg = 20;
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final primary = isDark ? AppColors.redOnDark : AppColors.red;
    final background = isDark
        ? AppColors.darkBackground
        : AppColors.background;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final surfaceMuted = isDark
        ? AppColors.darkSurfaceMuted
        : AppColors.surfaceMuted;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: isDark ? const Color(0xFF4A1013) : AppColors.redSoft,
      onPrimaryContainer: isDark ? Colors.white : AppColors.redDark,
      secondary: isDark ? AppColors.darkTextPrimary : AppColors.charcoal,
      onSecondary: isDark ? AppColors.charcoal : Colors.white,
      error: isDark ? const Color(0xFFFF8A80) : AppColors.error,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surface,
      surfaceContainer: surfaceMuted,
      surfaceContainerHigh: surfaceMuted,
      surfaceContainerHighest: surfaceMuted,
      outline: border,
      outlineVariant: border,
      shadow: Colors.black,
      inverseSurface: isDark ? AppColors.darkTextPrimary : AppColors.charcoal,
      onInverseSurface: isDark ? AppColors.charcoal : Colors.white,
    );

    TextStyle text(double size, FontWeight weight, Color color,
        {double height = 1.35}) {
      return TextStyle(
        fontFamily: 'Poppins',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    final textTheme = TextTheme(
      displaySmall: text(32, FontWeight.w700, textPrimary, height: 1.15),
      headlineMedium: text(26, FontWeight.w700, textPrimary, height: 1.2),
      headlineSmall: text(22, FontWeight.w700, textPrimary, height: 1.25),
      titleLarge: text(18, FontWeight.w600, textPrimary),
      titleMedium: text(16, FontWeight.w600, textPrimary),
      titleSmall: text(14, FontWeight.w600, textPrimary),
      bodyLarge: text(16, FontWeight.w400, textPrimary, height: 1.5),
      bodyMedium: text(14, FontWeight.w400, textSecondary, height: 1.5),
      bodySmall: text(12.5, FontWeight.w400, textSecondary, height: 1.45),
      labelLarge: text(15, FontWeight.w600, textPrimary),
      labelMedium: text(13, FontWeight.w500, textSecondary),
      labelSmall: text(12, FontWeight.w500, textSecondary),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    final buttonText = text(15, FontWeight.w600, Colors.white);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final filledStyle = FilledButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: isDark
          ? AppColors.darkSurfaceMuted
          : const Color(0xFFE6E6E9),
      disabledForegroundColor: textSecondary,
      minimumSize: const Size(64, 48),
      padding: buttonPadding,
      shape: buttonShape,
      textStyle: buttonText,
      elevation: 0,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      focusColor: primary.withValues(alpha: 0.14),
      hoverColor: textPrimary.withValues(alpha: 0.04),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: textSecondary, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text(18, FontWeight.w600, textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(style: filledStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(64, 48),
          padding: buttonPadding,
          shape: buttonShape,
          side: BorderSide(color: border, width: 1.2),
          textStyle: text(15, FontWeight.w600, textPrimary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: buttonShape,
          textStyle: text(14, FontWeight.w600, primary),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: textPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        disabledBorder: inputBorder(border.withValues(alpha: 0.5)),
        focusedBorder: inputBorder(primary, 2),
        errorBorder: inputBorder(colorScheme.error, 1.2),
        focusedErrorBorder: inputBorder(colorScheme.error, 2),
        labelStyle: text(14, FontWeight.w400, textSecondary),
        floatingLabelStyle: text(14, FontWeight.w500, textPrimary),
        hintStyle: text(14, FontWeight.w400, textSecondary),
        helperStyle: text(12.5, FontWeight.w400, textSecondary),
        errorStyle: text(12.5, FontWeight.w500, colorScheme.error),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        errorMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: isDark ? const Color(0xFF4A1013) : AppColors.redSoft,
        side: BorderSide(color: border),
        shape: const StadiumBorder(),
        labelStyle: text(13.5, FontWeight.w500, textPrimary),
        secondaryLabelStyle: text(13.5, FontWeight.w600, primary),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? const Color(0xFF4A1013) : AppColors.redSoft,
        height: 68,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text(
            12,
            selected ? FontWeight.w600 : FontWeight.w500,
            selected ? textPrimary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : textSecondary,
            size: 24,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        contentTextStyle: text(14, FontWeight.w500, Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        titleTextStyle: text(19, FontWeight.w600, textPrimary),
        contentTextStyle: text(14.5, FontWeight.w400, textSecondary, height: 1.5),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : null,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text(12.5, FontWeight.w500, Colors.white),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
