import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';

/// The fixed header of the landing: the search field and its clear action.
///
/// Typing only writes the raw query; the 250 ms debounce lives in
/// `breedsSearchDebouncedProvider`, so this widget never loads data.
class LandingSearchField extends ConsumerStatefulWidget {
  const LandingSearchField({super.key});

  /// The editable field, addressed by tests and by the clear action.
  static const Key fieldKey = Key('landing-search-field');

  /// The clear button, drawn only while the field holds text.
  static const Key clearButtonKey = Key('landing-search-clear');

  @override
  ConsumerState<LandingSearchField> createState() => _LandingSearchFieldState();
}

class _LandingSearchFieldState extends ConsumerState<LandingSearchField> {
  /// Close glyph size from the design system.
  static const double _clearIconSize = 16;

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(breedsSearchQueryProvider),
    );
    _focusNode = FocusNode();
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    ref.read(breedsSearchQueryProvider.notifier).set(value);
    final hasText = value.isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  void _clear() {
    _controller.clear();
    ref.read(breedsSearchQueryProvider.notifier).set('');
    setState(() => _hasText = false);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<AppColorsExtension>() ??
        AppColorsExtension.light;
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;
    final typography =
        Theme.of(context).extension<AppTypographyExtension>() ??
        AppTypographyExtension.standard();

    final radius = BorderRadius.circular(spacing.radiusMedium);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.space16,
        spacing.space16,
        spacing.space16,
        spacing.space8,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.controlHeight),
        child: TextField(
          key: LandingSearchField.fieldKey,
          controller: _controller,
          focusNode: _focusNode,
          onChanged: _handleChanged,
          textInputAction: TextInputAction.search,
          style: typography.body.copyWith(color: colors.onSurface),
          decoration: InputDecoration(
            hintText: AppStrings.searchHint,
            hintStyle: typography.body.copyWith(color: colors.onSurfaceVariant),
            filled: true,
            fillColor: colors.surfaceContainerLow,
            contentPadding: EdgeInsets.symmetric(horizontal: spacing.space16),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(
                color: colors.outline,
                width: AppSpacing.focusRingWidth,
              ),
            ),
            suffixIcon: _hasText ? _clearButton(colors) : null,
          ),
        ),
      ),
    );
  }

  Widget _clearButton(AppColorsExtension colors) {
    return IconButton(
      key: LandingSearchField.clearButtonKey,
      onPressed: _clear,
      tooltip: AppStrings.clearSearchLabel,
      iconSize: _clearIconSize,
      color: colors.onSurfaceVariant,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: AppSpacing.touchTargetMin,
        minHeight: AppSpacing.touchTargetMin,
      ),
      icon: const Icon(Icons.close),
    );
  }
}
