import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_theme.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('light theme and cupertino theme share the palette', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.surface, AppColors.surface);
    expect(theme.colorScheme.error, AppColors.error);
    expect(theme.extension<AppColorsExtension>(), isNotNull);
    expect(theme.extension<AppSpacingExtension>(), isNotNull);
    expect(theme.extension<AppTypographyExtension>(), isNotNull);

    final cupertino = AppTheme.cupertino;
    expect(cupertino.primaryColor, AppColors.primary);
    expect(cupertino.scaffoldBackgroundColor, AppColors.surface);
  });

  test('light theme carries the cupertino palette as an override', () {
    final carrier = AppTheme.light.cupertinoOverrideTheme;

    expect(carrier, isNotNull);
    expect(carrier!.primaryColor, AppColors.primary);
    expect(carrier.primaryContrastingColor, AppColors.onPrimary);
    expect(carrier.scaffoldBackgroundColor, AppColors.surface);
    expect(carrier.barBackgroundColor, AppColors.surfaceContainer);
    expect(carrier.brightness, Brightness.light);
  });

  testWidgets('cupertino widgets resolve the app palette on iOS', (
    tester,
  ) async {
    late CupertinoThemeData resolved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: Builder(
          builder: (context) {
            resolved = CupertinoTheme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(resolved.primaryColor, AppColors.primary);
    expect(resolved.scaffoldBackgroundColor, AppColors.surface);
    expect(resolved.barBackgroundColor, AppColors.surfaceContainer);
  });

  test('headings resolve to Source Serif 4 and body to Inter', () {
    expect(AppTypography.display.fontFamily, startsWith('SourceSerif4'));
    expect(AppTypography.headline.fontFamily, startsWith('SourceSerif4'));
    expect(AppTypography.title.fontFamily, startsWith('Inter'));
    expect(AppTypography.body.fontFamily, startsWith('Inter'));
    expect(AppTypography.label.fontFamily, startsWith('Inter'));
  });

  test('type scale follows the design system sizes', () {
    expect(AppTypography.display.fontSize, 40);
    expect(AppTypography.body.fontSize, 16);
    expect(AppTypography.bodySmall.height, 1.6);
  });

  // Not boilerplate: each `copyWith` is handwritten over a full token set, so a
  // dropped field would silently reset a theme override.
  test('every extension copies one token and keeps the rest', () {
    final colors = AppColorsExtension.light.copyWith(primary: AppColors.error);
    expect(colors.primary, AppColors.error);
    expect(colors.surface, AppColors.surface);

    final spacing = AppSpacingExtension.standard.copyWith(space16: 24);
    expect(spacing.space16, 24);
    expect(spacing.space8, AppSpacing.space8);

    final typography = AppTypographyExtension.standard().copyWith(
      body: AppTypography.title,
    );
    expect(typography.body, AppTypography.title);
    expect(typography.headline, AppTypography.headline);
  });
}
