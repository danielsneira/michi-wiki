import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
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
}
