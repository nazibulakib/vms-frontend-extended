import 'package:flutter/material.dart';
import 'package:vms_frontend/core/theme/design_tokens.dart';

export 'design_tokens.dart';

class AppTheme {
  AppTheme._();

  // Typography
  static const String bodyFont = StarkTokens.uiFontFamily;
  static const String displayFont = StarkTokens.displayFontFamily;
  static const String monoFont = StarkTokens.monoFontFamily;

  static const List<String> bodyFontFallback = <String>[
    bodyFont,
    'Inter',
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Roboto',
    'Helvetica Neue',
    'sans-serif',
  ];

  static const List<String> displayFontFallback = <String>[
    displayFont,
    bodyFont,
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'sans-serif',
  ];

  // Executive Palette Anchors (Light-calibrated static aliases preserved
  // for non-context call sites during incremental widget updates)
  static const Color starkNavy = Color(0xFF06152E);
  static const Color starkNavyDark = Color(0xFF040E21);
  static const Color starkBlue = Color(0xFF2563EB);
  static const Color starkBlueDark = Color(0xFF1D4ED8);
  static const Color starkBlueLight = Color(0xFFBFDBFE);
  static const Color starkBlueSoft = Color(0xFFEFF6FF);
  static const Color sidebarMuted = Color(0xFF9FB2CE);

  // Surface & Canvas
  static const Color canvas = Color(0xFFF5F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF8FAFC);

  // Typography Colors
  static const Color ink = Color(0xFF0F172A);
  static const Color mutedInk = Color(0xFF475569);
  static const Color subtleInk = Color(0xFF64748B);

  // Borders
  static const Color border = Color(0xD9E2E8F0);
  static const Color borderSubtle = Color(0xFFF1F5F9);
  static const Color borderFocus = Color(0xFF2563EB);

  // Status Badges (aligned with 10% fill / 25% border spec)
  static const Color statusConnectedBg = Color(0x1A059669);
  static const Color statusConnectedText = Color(0xFF059669);

  static const Color statusDisconnectedBg = Color(0x1ADC2626);
  static const Color statusDisconnectedText = Color(0xFFDC2626);
  static const Color statusDisconnectedBorder = Color(0x40DC2626);

  static const Color statusWarningBg = Color(0x1AD97706);
  static const Color statusWarningText = Color(0xFFD97706);
  static const Color statusWarningBorder = Color(0x40D97706);

  static const Color statusDisabledBg = Color(0x14475569);
  static const Color statusDisabledText = Color(0xFF475569);

  // Legacy aliases
  static const Color navy = starkNavy;
  static const Color teal = starkBlue;
  static const Color tealDark = starkBlueDark;
  static const Color tealLight = starkBlueLight;
  static const Color statusActive = statusConnectedText;
  static const Color statusActiveBg = statusConnectedBg;
  static const Color statusMaintenance = statusDisconnectedText;
  static const Color statusMaintenanceBg = statusDisconnectedBg;
  static const Color statusInactive = statusDisabledText;
  static const Color statusInactiveBg = statusDisabledBg;

  // Geometry & Elevation
  static const double cardRadius = StarkTokens.radiusCard;
  static const double controlRadius = StarkTokens.radiusControl;

  // Multi-layered ambient shadows
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> hoverShadow = [
    BoxShadow(color: Color(0x142563EB), blurRadius: 28, offset: Offset(0, 12)),
    BoxShadow(color: Color(0x0D0F172A), blurRadius: 16, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> floatingShadow = [
    BoxShadow(color: Color(0x1F050811), blurRadius: 28, offset: Offset(0, 12)),
  ];

  static BoxDecoration surfaceDecoration({
    Color color = surface,
    Color borderColor = border,
    double radius = cardRadius,
    List<BoxShadow>? shadow = cardShadow,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor),
      boxShadow: shadow,
    );
  }

  static TextStyle monoStyle({
    Color? color,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.15,
    bool tabularFigures = true,
  }) {
    return TextStyle(
      fontFamily: monoFont,
      fontFamilyFallback: const ['JetBrains Mono', 'ui-monospace', 'monospace'],
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      fontFeatures: tabularFigures ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle displayStyle({
    Color? color,
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w700,
    double? letterSpacing,
    double? height,
    bool tabularFigures = false,
  }) {
    return StarkTokens.displayStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      tabularFigures: tabularFigures,
    );
  }

  static TextStyle fieldLabelStyle({
    Color color = ink,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontFamilyFallback: bodyFontFallback,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: 0.12,
    );
  }

  static ThemeData get lightTheme =>
      _buildTheme(StarkPalette.light, Brightness.light);

  static ThemeData get darkTheme =>
      _buildTheme(StarkPalette.dark, Brightness.dark);

  static ThemeData _buildTheme(StarkPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      primary: p.primary,
      onPrimary: Colors.white,
      secondary: p.brandNavyLight,
      surface: p.surface,
      onSurface: p.ink,
      error: p.danger,
      onError: Colors.white,
      brightness: brightness,
    );

    final inputFill = isDark ? p.surfaceNested : p.surface;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      fontFamily: bodyFont,
      fontFamilyFallback: bodyFontFallback,
      extensions: <ThemeExtension<dynamic>>[p],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: _SmoothPageTransitionsBuilder(),
          TargetPlatform.macOS: _SmoothPageTransitionsBuilder(),
          TargetPlatform.windows: _SmoothPageTransitionsBuilder(),
          TargetPlatform.linux: _SmoothPageTransitionsBuilder(),
          TargetPlatform.fuchsia: _SmoothPageTransitionsBuilder(),
        },
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFontFallback,
          color: p.ink,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.65,
          height: 1.2,
        ),
        headlineMedium: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFontFallback,
          color: p.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.25,
        ),
        titleLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFontFallback,
          color: p.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.32,
        ),
        titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontFamilyFallback: bodyFontFallback,
          color: p.ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.14,
        ),
        bodyLarge: TextStyle(
          color: p.ink,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: p.mutedInk,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          color: p.subtleInk,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: p.ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.05,
        ),
        labelSmall: TextStyle(
          color: p.mutedInk,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.66,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFontFallback,
          color: p.ink,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        iconTheme: IconThemeData(color: p.ink, size: 20),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hoverColor: p.hoverSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        labelStyle: TextStyle(
          color: p.mutedInk,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: p.primary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: p.subtleInk, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.primary, width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.danger, width: 2.0),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.primary.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.72),
          minimumSize: const Size(40, 42),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? p.ink : p.primary,
          backgroundColor: isDark ? p.surfaceNested.withValues(alpha: 0.5) : null,
          minimumSize: const Size(40, 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          side: BorderSide(color: p.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.mutedInk,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.border),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(p.surfaceNested),
        dataRowColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return p.primarySoft.withValues(alpha: isDark ? 0.55 : 0.72);
          }
          return Colors.transparent;
        }),
        dividerThickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceNested,
        selectedColor: p.primarySoft,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.mutedInk,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? p.surfaceElevated : starkNavy,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? p.border : Colors.white.withValues(alpha: 0.12),
          ),
          boxShadow: floatingShadow,
        ),
        textStyle: const TextStyle(
          fontFamily: bodyFont,
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      scrollbarTheme: ScrollbarThemeData(
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
        thumbColor: WidgetStatePropertyAll(p.mutedInk.withValues(alpha: 0.28)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
          side: BorderSide(color: p.border),
        ),
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: displayFontFallback,
          color: p.ink,
          fontSize: 17.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.28,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StarkTokens.radiusNested),
          side: BorderSide(color: p.border),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surfaceElevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StarkTokens.radiusNested),
              side: BorderSide(color: p.border),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? p.surfaceElevated : starkNavy,
        contentTextStyle: const TextStyle(
          fontFamily: bodyFont,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: DividerThemeData(
        color: p.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.brandNavy,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StarkTokens.radiusDialog),
          side: BorderSide(color: p.border),
        ),
      ),
    );
  }
}

class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: StarkTokens.easeOut,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.018),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
