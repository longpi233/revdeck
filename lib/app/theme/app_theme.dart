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

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4F7CFF),
      brightness: Brightness.light,
    );
    return _build(
      scheme,
      const AppFluentTokens(
        acrylicSurface: Color(0xCCFFFFFF),
        surfaceDepth: 1,
        dashboardGlow: Color(0xFF4F7CFF),
        focusStroke: Color(0xFF2F5BEA),
        compactSpacing: 8,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7EA2FF),
      brightness: Brightness.dark,
    );
    return _build(
      scheme,
      const AppFluentTokens(
        acrylicSurface: Color(0xCC1C2330),
        surfaceDepth: 2,
        dashboardGlow: Color(0xFF7EA2FF),
        focusStroke: Color(0xFFA9C0FF),
        compactSpacing: 8,
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, AppFluentTokens tokens) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[tokens],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: tokens.acrylicSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        indicatorColor: scheme.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, color: scheme.onSurface),
        ),
      ),
    );
  }
}
