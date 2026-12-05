import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale (design system section 3).
///
/// Display and headline use Source Serif 4; everything else uses Inter.
/// `google_fonts` falls back to the platform family when the font cannot be
/// loaded, so the first paint never waits for a download.
abstract final class AppTypography {
  static const double _rem = 16;

  static TextStyle get display => GoogleFonts.sourceSerif4(
    fontSize: 2.5 * _rem,
    height: 1.15,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get headline => GoogleFonts.sourceSerif4(
    fontSize: 1.5 * _rem,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get title => GoogleFonts.inter(
    fontSize: 1.125 * _rem,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: _rem,
    height: 1.6,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 0.875 * _rem,
    height: 1.6,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get label => GoogleFonts.inter(
    fontSize: 0.75 * _rem,
    height: 1.4,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.75 * _rem * 0.08,
  );

  static TextStyle get action => GoogleFonts.inter(
    fontSize: 0.875 * _rem,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );
}

/// Publishes the type scale so widgets can respect theme overrides.
@immutable
class AppTypographyExtension extends ThemeExtension<AppTypographyExtension> {
  const AppTypographyExtension({
    required this.display,
    required this.headline,
    required this.title,
    required this.body,
    required this.bodySmall,
    required this.label,
    required this.action,
  });

  factory AppTypographyExtension.standard() => AppTypographyExtension(
    display: AppTypography.display,
    headline: AppTypography.headline,
    title: AppTypography.title,
    body: AppTypography.body,
    bodySmall: AppTypography.bodySmall,
    label: AppTypography.label,
    action: AppTypography.action,
  );

  final TextStyle display;
  final TextStyle headline;
  final TextStyle title;
  final TextStyle body;
  final TextStyle bodySmall;
  final TextStyle label;
  final TextStyle action;

  @override
  AppTypographyExtension copyWith({
    TextStyle? display,
    TextStyle? headline,
    TextStyle? title,
    TextStyle? body,
    TextStyle? bodySmall,
    TextStyle? label,
    TextStyle? action,
  }) {
    return AppTypographyExtension(
      display: display ?? this.display,
      headline: headline ?? this.headline,
      title: title ?? this.title,
      body: body ?? this.body,
      bodySmall: bodySmall ?? this.bodySmall,
      label: label ?? this.label,
      action: action ?? this.action,
    );
  }

  @override
  AppTypographyExtension lerp(AppTypographyExtension? other, double t) {
    if (other == null) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypographyExtension(
      display: mix(display, other.display),
      headline: mix(headline, other.headline),
      title: mix(title, other.title),
      body: mix(body, other.body),
      bodySmall: mix(bodySmall, other.bodySmall),
      label: mix(label, other.label),
      action: mix(action, other.action),
    );
  }
}
