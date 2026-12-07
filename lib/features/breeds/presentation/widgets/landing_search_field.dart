import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/features/breeds/application/breeds_search_provider.dart';
import 'package:michi_wiki/shared/ui/adaptive.dart';

/// The fixed header of the landing: the search field and its clear action.
///
/// Typing only writes the raw query; the window in `AppDurations.searchDebounce`
/// lives in `breedsSearchDebouncedProvider`, so this widget never loads data and
/// never spends a request of the free plan's ten per minute.
///
/// The field itself comes from [adaptive.dart]: the Cupertino search field on
/// iOS and a Material text field on Android, with the same controller, the
/// same placeholder and the same clear behaviour.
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
    final spacing =
        Theme.of(context).extension<AppSpacingExtension>() ??
        AppSpacingExtension.standard;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.space16,
        spacing.space16,
        spacing.space16,
        spacing.space8,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.controlHeight),
        child: AppSearchField(
          fieldKey: LandingSearchField.fieldKey,
          clearButtonKey: LandingSearchField.clearButtonKey,
          controller: _controller,
          focusNode: _focusNode,
          onChanged: _handleChanged,
          onClear: _clear,
          showClearButton: _hasText,
        ),
      ),
    );
  }
}
