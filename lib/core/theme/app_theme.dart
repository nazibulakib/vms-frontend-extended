import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Typography
  static const String bodyFont = 'Plus Jakarta Sans';
  static const String displayFont = 'Outfit';
  static const String monoFont = 'JetBrains Mono';

  // Stark Group Official Design Guideline Palette
  static const Color starkNavy = Color(0xFF002D62);
  static const Color starkNavyDark = Color(0xFF00224A);
  static const Color starkBlue = Color(0xFF0052CC);
  static const Color starkBlueDark = Color(0xFF0747A6);
  static const Color starkBlueLight = Color(0xFFDEEBFF);
  static const Color sidebarMuted = Color(0xFFB0BDD6);

  // Surface & Canvas
  static const Color canvas = Color(0xFFF4F6F9);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF8F9FA);

  // Typography Colors
  static const Color ink = Color(0xFF172B4D);
  static const Color mutedInk = Color(0xFF5E6C84);
  static const Color subtleInk = Color(0xFF7A869A);

  // Borders
  static const Color border = Color(0xFFDFE1E6);
  static const Color borderFocus = Color(0xFF0052CC);

  // Status Badges (as shown in the guideline mockup)
  static const Color statusConnectedBg = Color(0xFFE3FCEF);
  static const Color statusConnectedText = Color(0xFF006644);

  static const Color statusDisconnectedBg = Color(0xFFFFEBE6);
  static const Color statusDisconnectedText = Color(0xFFDE350B);
  static const Color statusDisconnectedBorder = Color(0xFFFFBDAD);

  static const Color statusWarningBg = Color(0xFFFFFBEB);
  static const Color statusWarningText = Color(0xFFB54708);
  static const Color statusWarningBorder = Color(0xFFFFE7A0);

  static const Color statusDisabledBg = Color(0xFFF4F5F7);
  static const Color statusDisabledText = Color(0xFF5E6C84);

  // Legacy aliases for backward compatibility if referenced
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
  static const double cardRadius = 12.0;
  static const double controlRadius = 8.0;

  // Box Shadows
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A091E42), blurRadius: 14, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x05091E42), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> hoverShadow = [
    BoxShadow(color: Color(0x14091E42), blurRadius: 20, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A0052CC), blurRadius: 6, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> floatingShadow = [
    BoxShadow(color: Color(0x18091E42), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static TextStyle monoStyle({
    Color color = ink,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.2,
  }) {
    return TextStyle(
      fontFamily: monoFont,
      fontFamilyFallback: const [bodyFont, 'monospace'],
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle displayStyle({
    Color color = ink,
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -0.3,
    double? height,
  }) {
    return TextStyle(
      fontFamily: displayFont,
      fontFamilyFallback: const [bodyFont, 'sans-serif'],
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: starkBlue,
      primary: starkBlue,
      onPrimary: Colors.white,
      secondary: starkNavy,
      surface: surface,
      brightness: Brightness.light,
    );

    const fallback = <String>[
      bodyFont,
      'Inter',
      '-apple-system',
      'BlinkMacSystemFont',
      'Segoe UI',
      'Roboto',
      'Helvetica Neue',
      'sans-serif',
    ];

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: bodyFont,
      fontFamilyFallback: fallback,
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
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          color: ink,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          height: 1.25,
        ),
        headlineMedium: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          color: ink,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          color: ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        titleMedium: TextStyle(
          color: ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: ink, fontSize: 14, height: 1.5),
        bodyMedium: TextStyle(color: mutedInk, fontSize: 13, height: 1.5),
        bodySmall: TextStyle(color: subtleInk, fontSize: 12),
        labelLarge: TextStyle(
          color: ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: TextStyle(
          color: mutedInk,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          color: ink,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: ink, size: 20),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: const TextStyle(color: mutedInk, fontSize: 13),
        hintStyle: const TextStyle(color: subtleInk, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: borderFocus, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: statusDisconnectedText),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(
            color: statusDisconnectedText,
            width: 1.8,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: starkBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: starkBlue,
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: starkBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: border),
        ),
      ),
      dataTableTheme: const DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(surfaceAlt),
        dividerThickness: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: const TextStyle(
          fontFamily: displayFont,
          fontFamilyFallback: fallback,
          color: ink,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: starkNavy,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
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
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.02, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
