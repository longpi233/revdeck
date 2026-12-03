import 'package:flutter/material.dart';

@immutable
class AppFluentTokens extends ThemeExtension<AppFluentTokens> {
  const AppFluentTokens({
    required this.acrylicSurface,
    required this.surfaceDepth,
    required this.dashboardGlow,
    required this.focusStroke,
    required this.compactSpacing,
  });

  final Color acrylicSurface;
  final double surfaceDepth;
  final Color dashboardGlow;
  final Color focusStroke;
  final double compactSpacing;

  @override
  AppFluentTokens copyWith({
    Color? acrylicSurface,
    double? surfaceDepth,
    Color? dashboardGlow,
    Color? focusStroke,
    double? compactSpacing,
  }) {
    return AppFluentTokens(
      acrylicSurface: acrylicSurface ?? this.acrylicSurface,
      surfaceDepth: surfaceDepth ?? this.surfaceDepth,
      dashboardGlow: dashboardGlow ?? this.dashboardGlow,
      focusStroke: focusStroke ?? this.focusStroke,
      compactSpacing: compactSpacing ?? this.compactSpacing,
    );
  }

  @override
  AppFluentTokens lerp(covariant AppFluentTokens? other, double t) {
    if (other == null) return this;
    return AppFluentTokens(
      acrylicSurface: Color.lerp(acrylicSurface, other.acrylicSurface, t)!,
      surfaceDepth: lerpDouble(surfaceDepth, other.surfaceDepth, t),
      dashboardGlow: Color.lerp(dashboardGlow, other.dashboardGlow, t)!,
      focusStroke: Color.lerp(focusStroke, other.focusStroke, t)!,
      compactSpacing: lerpDouble(compactSpacing, other.compactSpacing, t),
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

enum AppThemePreset {
  cobalt(Color(0xFF4F7CFF)),
  emerald(Color(0xFF10B981)),
  amberSport(Color(0xFFF59E0B)),
  crimsonTrack(Color(0xFFE11D48)),
  violet(Color(0xFF8B5CF6)),
  cyan(Color(0xFF06B6D4));

  const AppThemePreset(this.seedColor);

  final Color seedColor;
}

abstract final class AppTheme {
  static ThemeData light({Color? seedColor}) {
    final seed = seedColor ?? AppThemePreset.cobalt.seedColor;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    return _build(
      scheme,
      AppFluentTokens(
        acrylicSurface: Color.alphaBlend(
          scheme.primary.withAlpha(20),
          scheme.surfaceContainerHigh,
        ).withAlpha(235),
        surfaceDepth: 1,
        dashboardGlow: scheme.primary,
        focusStroke: scheme.primary,
        compactSpacing: 8,
      ),
    );
  }

  static ThemeData dark({Color? seedColor}) {
    final seed = seedColor ?? const Color(0xFF7EA2FF);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    return _build(
      scheme,
      AppFluentTokens(
        acrylicSurface: Color.alphaBlend(
          scheme.primary.withAlpha(32),
          scheme.surfaceContainerHigh,
        ).withAlpha(235),
        surfaceDepth: 2,
        dashboardGlow: scheme.primary,
        focusStroke: scheme.primaryContainer,
        compactSpacing: 8,
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, AppFluentTokens tokens) {
    final isDark = scheme.brightness == Brightness.dark;
    final sheetSurface = Color.alphaBlend(
      scheme.primary.withAlpha(isDark ? 24 : 12),
      scheme.surfaceContainerHigh,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Color.alphaBlend(
        scheme.primary.withAlpha(isDark ? 14 : 8),
        scheme.surface,
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: tokens.acrylicSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.primary.withAlpha(isDark ? 48 : 30)),
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: sheetSurface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: sheetSurface),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: Color.alphaBlend(
          scheme.primary.withAlpha(isDark ? 20 : 10),
          scheme.surfaceContainer,
        ),
        indicatorColor: scheme.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, color: scheme.onSurface),
        ),
      ),
    );
  }
}
