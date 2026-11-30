import 'package:flutter/material.dart';

/// Centralized spacing, radii, breakpoints, typography, and motion tokens
/// for the Stark Vehicle Management System.
abstract final class StarkTokens {
  // ---------------------------------------------------------------------------
  // 8px Spacing Scale
  // ---------------------------------------------------------------------------
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;

  // ---------------------------------------------------------------------------
  // Geometry & Radii
  // ---------------------------------------------------------------------------
  static const double radiusControl = 10.0;
  static const double radiusNested = 12.0;
  static const double radiusCard = 16.0;
  static const double radiusDialog = 16.0;
  static const double radiusPill = 999.0;

  // ---------------------------------------------------------------------------
  // Responsive Breakpoints & Navigation Dimensions
  // ---------------------------------------------------------------------------
  static const double mobileBreakpoint = 600.0;
  static const double drawerBreakpoint = 1024.0;
  static const double sidebarExpandedWidth = 248.0;
  static const double sidebarCollapsedWidth = 76.0;
  static const double topHeaderHeight = 64.0;

  // ---------------------------------------------------------------------------
  // Motion Curves & Timings
  // ---------------------------------------------------------------------------
  static const Duration microDuration = Duration(milliseconds: 160);
  static const Duration hoverDuration = Duration(milliseconds: 180);
  static const Duration standardDuration = Duration(milliseconds: 240);
  static const Duration themeDuration = Duration(milliseconds: 280);
  static const Duration entranceDuration = Duration(milliseconds: 400);
  static const Duration metricDuration = Duration(milliseconds: 560);
  static const Duration chartDuration = Duration(milliseconds: 700);
  static const Duration pulseDuration = Duration(milliseconds: 1900);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOutCubic;

  // ---------------------------------------------------------------------------
  // Font Families
  // ---------------------------------------------------------------------------
  static const String uiFontFamily = 'Geist';
  static const String displayFontFamily = 'Geist';
  static const String monoFontFamily = 'Geist Mono';

  // ---------------------------------------------------------------------------
  // Typography Helpers
  // ---------------------------------------------------------------------------
  static TextStyle displayStyle({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
    double? height,
    bool tabularFigures = false,
  }) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: const ['Inter', 'sans-serif'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing ?? (-0.025 * fontSize),
      height: height,
      fontFeatures: tabularFigures ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle uiStyle({
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
    double? height,
    bool tabularFigures = false,
  }) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontFamilyFallback: const ['Inter', 'sans-serif'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabularFigures ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle monoStyle({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontFamilyFallback: const [
        'JetBrains Mono',
        'ui-monospace',
        'SFMono-Regular',
        'monospace',
      ],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing ?? 0.15,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Large metric numerals (KPI counters, chart center readouts, BDT totals)
  /// using Geist Mono with tight `-0.025em` display tracking and tabular figures.
  static TextStyle kpiNumericStyle({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return monoStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: -0.025 * fontSize,
    );
  }

  static TextStyle sectionEyebrowStyle(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontFamilyFallback: const ['Inter', 'sans-serif'],
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.66, // ~0.06em at 11px
      color: color,
    );
  }

  static TextStyle fieldLabelStyle(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontFamilyFallback: const ['Inter', 'sans-serif'],
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.12,
      color: color,
    );
  }
}

/// Adaptive color & elevation token extension supporting Executive Light and
/// Deep-Navy OLED Dark themes with smooth `AnimatedTheme` interpolation.
@immutable
class StarkPalette extends ThemeExtension<StarkPalette> {
  const StarkPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceNested,
    required this.surfaceElevated,
    required this.sidebarBg,
    required this.sidebarSurface,
    required this.sidebarBorder,
    required this.primary,
    required this.primaryHover,
    required this.primarySoft,
    required this.primaryBorder,
    required this.brandNavy,
    required this.brandNavyLight,
    required this.ink,
    required this.mutedInk,
    required this.subtleInk,
    required this.border,
    required this.borderSubtle,
    required this.glassHeader,
    required this.hoverSurface,
    required this.ambientShadow,
    required this.tightShadow,
    required this.scrim,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.success,
    required this.successBg,
    required this.successBorder,
    required this.warning,
    required this.warningBg,
    required this.warningBorder,
    required this.danger,
    required this.dangerBg,
    required this.dangerBorder,
    required this.info,
    required this.infoBg,
    required this.infoBorder,
    required this.neutral,
    required this.neutralBg,
    required this.neutralBorder,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceNested;
  final Color surfaceElevated;
  final Color sidebarBg;
  final Color sidebarSurface;
  final Color sidebarBorder;
  final Color primary;
  final Color primaryHover;
  final Color primarySoft;
  final Color primaryBorder;
  final Color brandNavy;
  final Color brandNavyLight;
  final Color ink;
  final Color mutedInk;
  final Color subtleInk;
  final Color border;
  final Color borderSubtle;
  final Color glassHeader;
  final Color hoverSurface;
  final Color ambientShadow;
  final Color tightShadow;
  final Color scrim;
  final Color shimmerBase;
  final Color shimmerHighlight;

  // Semantic Tokens
  final Color success;
  final Color successBg;
  final Color successBorder;
  final Color warning;
  final Color warningBg;
  final Color warningBorder;
  final Color danger;
  final Color dangerBg;
  final Color dangerBorder;
  final Color info;
  final Color infoBg;
  final Color infoBorder;
  final Color neutral;
  final Color neutralBg;
  final Color neutralBorder;

  /// Multi-layered ambient card shadow tailored for surface elevation.
  List<BoxShadow> get cardShadows => [
    BoxShadow(
      color: ambientShadow,
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: tightShadow,
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  /// Expanded elevation shadow applied during interactive card hover.
  List<BoxShadow> get hoverShadows => [
    BoxShadow(
      color: primary.withValues(alpha: 0.08),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: ambientShadow,
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static const StarkPalette light = StarkPalette(
    canvas: Color(0xFFF5F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceNested: Color(0xFFF8FAFC),
    surfaceElevated: Color(0xFFFFFFFF),
    sidebarBg: Color(0xFF06152E),
    sidebarSurface: Color(0xFF0E2347),
    sidebarBorder: Color(0x1FFFFFFF),
    primary: Color(0xFF2563EB),
    primaryHover: Color(0xFF1D4ED8),
    primarySoft: Color(0xFFEFF6FF),
    primaryBorder: Color(0xFFBFDBFE),
    brandNavy: Color(0xFF06152E),
    brandNavyLight: Color(0xFF0F274D),
    ink: Color(0xFF0F172A),
    mutedInk: Color(0xFF475569),
    subtleInk: Color(0xFF64748B),
    border: Color(0xD9E2E8F0),
    borderSubtle: Color(0xFFF1F5F9),
    glassHeader: Color(0xD9FFFFFF),
    hoverSurface: Color(0xFFF1F5F9),
    ambientShadow: Color(0x0D0F172A),
    tightShadow: Color(0x0A0F172A),
    scrim: Color(0x52050811),
    shimmerBase: Color(0xFFE2E8F0),
    shimmerHighlight: Color(0xFFF8FAFC),
    success: Color(0xFF059669),
    successBg: Color(0x1A059669),
    successBorder: Color(0x40059669),
    warning: Color(0xFFD97706),
    warningBg: Color(0x1AD97706),
    warningBorder: Color(0x40D97706),
    danger: Color(0xFFDC2626),
    dangerBg: Color(0x1ADC2626),
    dangerBorder: Color(0x40DC2626),
    info: Color(0xFF2563EB),
    infoBg: Color(0x1A2563EB),
    infoBorder: Color(0x402563EB),
    neutral: Color(0xFF475569),
    neutralBg: Color(0x14475569),
    neutralBorder: Color(0x38475569),
  );

  static const StarkPalette dark = StarkPalette(
    canvas: Color(0xFF050811),
    surface: Color(0xFF0C1424),
    surfaceNested: Color(0xFF111C33),
    surfaceElevated: Color(0xFF14213D),
    sidebarBg: Color(0xFF040814),
    sidebarSurface: Color(0xFF0F1C34),
    sidebarBorder: Color(0x14FFFFFF),
    primary: Color(0xFF3B82F6),
    primaryHover: Color(0xFF60A5FA),
    primarySoft: Color(0x263B82F6),
    primaryBorder: Color(0x523B82F6),
    brandNavy: Color(0xFF06152E),
    brandNavyLight: Color(0xFF162B52),
    ink: Color(0xFFF8FAFC),
    mutedInk: Color(0xFF94A3B8),
    subtleInk: Color(0xFF64748B),
    border: Color(0x14FFFFFF),
    borderSubtle: Color(0x0DFFFFFF),
    glassHeader: Color(0xD40C1424),
    hoverSurface: Color(0xFF16233E),
    ambientShadow: Color(0x59000000),
    tightShadow: Color(0x40000000),
    scrim: Color(0x8802040A),
    shimmerBase: Color(0xFF13203B),
    shimmerHighlight: Color(0xFF1F3259),
    success: Color(0xFF34D399),
    successBg: Color(0x1F34D399),
    successBorder: Color(0x4734D399),
    warning: Color(0xFFFBBF24),
    warningBg: Color(0x1FFBBF24),
    warningBorder: Color(0x47FBBF24),
    danger: Color(0xFFF87171),
    dangerBg: Color(0x1FF87171),
    dangerBorder: Color(0x47F87171),
    info: Color(0xFF60A5FA),
    infoBg: Color(0x1F60A5FA),
    infoBorder: Color(0x4760A5FA),
    neutral: Color(0xFF94A3B8),
    neutralBg: Color(0x1F94A3B8),
    neutralBorder: Color(0x4094A3B8),
  );

  @override
  StarkPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceNested,
    Color? surfaceElevated,
    Color? sidebarBg,
    Color? sidebarSurface,
    Color? sidebarBorder,
    Color? primary,
    Color? primaryHover,
    Color? primarySoft,
    Color? primaryBorder,
    Color? brandNavy,
    Color? brandNavyLight,
    Color? ink,
    Color? mutedInk,
    Color? subtleInk,
    Color? border,
    Color? borderSubtle,
    Color? glassHeader,
    Color? hoverSurface,
    Color? ambientShadow,
    Color? tightShadow,
    Color? scrim,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? success,
    Color? successBg,
    Color? successBorder,
    Color? warning,
    Color? warningBg,
    Color? warningBorder,
    Color? danger,
    Color? dangerBg,
    Color? dangerBorder,
    Color? info,
    Color? infoBg,
    Color? infoBorder,
    Color? neutral,
    Color? neutralBg,
    Color? neutralBorder,
  }) {
    return StarkPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceNested: surfaceNested ?? this.surfaceNested,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      sidebarSurface: sidebarSurface ?? this.sidebarSurface,
      sidebarBorder: sidebarBorder ?? this.sidebarBorder,
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primarySoft: primarySoft ?? this.primarySoft,
      primaryBorder: primaryBorder ?? this.primaryBorder,
      brandNavy: brandNavy ?? this.brandNavy,
      brandNavyLight: brandNavyLight ?? this.brandNavyLight,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      subtleInk: subtleInk ?? this.subtleInk,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      glassHeader: glassHeader ?? this.glassHeader,
      hoverSurface: hoverSurface ?? this.hoverSurface,
      ambientShadow: ambientShadow ?? this.ambientShadow,
      tightShadow: tightShadow ?? this.tightShadow,
      scrim: scrim ?? this.scrim,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      success: success ?? this.success,
      successBg: successBg ?? this.successBg,
      successBorder: successBorder ?? this.successBorder,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      info: info ?? this.info,
      infoBg: infoBg ?? this.infoBg,
      infoBorder: infoBorder ?? this.infoBorder,
      neutral: neutral ?? this.neutral,
      neutralBg: neutralBg ?? this.neutralBg,
      neutralBorder: neutralBorder ?? this.neutralBorder,
    );
  }

  @override
  StarkPalette lerp(ThemeExtension<StarkPalette>? other, double t) {
    if (other is! StarkPalette) return this;
    return StarkPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceNested: Color.lerp(surfaceNested, other.surfaceNested, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      sidebarSurface: Color.lerp(sidebarSurface, other.sidebarSurface, t)!,
      sidebarBorder: Color.lerp(sidebarBorder, other.sidebarBorder, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      primaryBorder: Color.lerp(primaryBorder, other.primaryBorder, t)!,
      brandNavy: Color.lerp(brandNavy, other.brandNavy, t)!,
      brandNavyLight: Color.lerp(brandNavyLight, other.brandNavyLight, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      subtleInk: Color.lerp(subtleInk, other.subtleInk, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      glassHeader: Color.lerp(glassHeader, other.glassHeader, t)!,
      hoverSurface: Color.lerp(hoverSurface, other.hoverSurface, t)!,
      ambientShadow: Color.lerp(ambientShadow, other.ambientShadow, t)!,
      tightShadow: Color.lerp(tightShadow, other.tightShadow, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      neutralBg: Color.lerp(neutralBg, other.neutralBg, t)!,
      neutralBorder: Color.lerp(neutralBorder, other.neutralBorder, t)!,
    );
  }
}

/// Convenient semantic accessor onto [BuildContext].
extension StarkPaletteBuildContext on BuildContext {
  StarkPalette get stark =>
      Theme.of(this).extension<StarkPalette>() ?? StarkPalette.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
