import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/app/theme/app_theme.dart';

void main() {
  test('light and dark themes tint card, scaffold and token surfaces by seed', () {
    final lightCrimson = AppTheme.light(
      seedColor: AppThemePreset.crimsonTrack.seedColor,
    );
    final lightEmerald = AppTheme.light(
      seedColor: AppThemePreset.emerald.seedColor,
    );

    final tokensCrimsonLight = lightCrimson.extension<AppFluentTokens>()!;
    final tokensEmeraldLight = lightEmerald.extension<AppFluentTokens>()!;

    expect(
      tokensCrimsonLight.acrylicSurface,
      isNot(tokensEmeraldLight.acrylicSurface),
    );
    expect(lightCrimson.cardTheme.color, isNot(lightEmerald.cardTheme.color));
    expect(
      lightCrimson.scaffoldBackgroundColor,
      isNot(lightEmerald.scaffoldBackgroundColor),
    );

    final darkCrimson = AppTheme.dark(
      seedColor: AppThemePreset.crimsonTrack.seedColor,
    );
    final darkEmerald = AppTheme.dark(
      seedColor: AppThemePreset.emerald.seedColor,
    );

    final tokensCrimsonDark = darkCrimson.extension<AppFluentTokens>()!;
    final tokensEmeraldDark = darkEmerald.extension<AppFluentTokens>()!;

    expect(
      tokensCrimsonDark.acrylicSurface,
      isNot(tokensEmeraldDark.acrylicSurface),
    );
    expect(darkCrimson.cardTheme.color, isNot(darkEmerald.cardTheme.color));
    expect(
      darkCrimson.scaffoldBackgroundColor,
      isNot(darkEmerald.scaffoldBackgroundColor),
    );
  });
}
