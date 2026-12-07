import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

/// Whether the active theme asks for the iOS look.
///
/// This file is the only place that branches on the platform, with
/// `core/navigation/app_router.dart` as the documented exception: the page
/// transition is chosen where the page is built. Widgets consume the adapted
/// pair instead of checking the platform themselves, and both branches of a
/// pair always receive the same data and fire the same action: the adaptive
/// layer decides how a piece looks, never what it reads.
bool isCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

AppColorsExtension _colorsOf(BuildContext context) =>
    Theme.of(context).extension<AppColorsExtension>() ??
    AppColorsExtension.light;

AppSpacingExtension _spacingOf(BuildContext context) =>
    Theme.of(context).extension<AppSpacingExtension>() ??
    AppSpacingExtension.standard;

AppTypographyExtension _typographyOf(BuildContext context) =>
    Theme.of(context).extension<AppTypographyExtension>() ??
    AppTypographyExtension.standard();

/// Runs the clear action of a search field with its haptic feedback.
///
/// Design system §5 asks for `selección al tocar el botón de limpiar`, on both
/// platforms: the feedback is fired here, before the callback, so neither
/// branch can draw the control and forget the feedback.
void _clearWithFeedback(VoidCallback onClear) {
  unawaited(HapticFeedback.selectionClick());
  onClear();
}

/// The platform's top app bar: [CupertinoNavigationBar] on iOS, [AppBar] on
/// Android. Both branches show the same title, in the same style, and the same
/// back action.
///
/// The title is a heading for the screen reader, so the bar announces the
/// screen the user just entered as a single node.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    required this.title,
    this.titleStyle,
    this.onBack,
    super.key,
  });

  /// Text shown in the bar; the caller passes user-facing copy.
  final String title;

  /// Type scale of the title. The detail passes its headline token.
  final TextStyle? titleStyle;

  /// Back action. When null the bar draws no leading control.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsOf(context);
    final back = onBack;
    final style = titleStyle;
    final heading = Semantics(
      container: true,
      header: true,
      label: title,
      excludeSemantics: true,
      child: Text(
        title,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    if (isCupertino(context)) {
      return CupertinoNavigationBar(
        backgroundColor: colors.surfaceContainer,
        middle: heading,
        // The bar's own back chevron: no hand-drawn control. The action stays
        // the caller's, so a deep-linked page still offers a way back.
        leading: back == null
            ? null
            : CupertinoNavigationBarBackButton(
                onPressed: back,
                color: colors.onSurface,
              ),
      );
    }

    return AppBar(
      backgroundColor: colors.surfaceContainer,
      title: heading,
      // The same `BackButton` the AppBar implies on its own, passed explicitly
      // so a deep-linked page, whose route cannot pop, keeps a way back.
      leading: back == null ? null : BackButton(onPressed: back),
    );
  }
}

/// The platform's search field: [CupertinoSearchTextField] on iOS, a
/// [TextField] with an [InputDecoration] on Android.
///
/// Both branches take the same controller, the same placeholder and the same
/// callbacks, so typing, clearing and the clear button behave identically.
///
/// Both branches also drop the focus when the reader taps outside the field:
/// on iOS the keyboard has no return key to hide it, so an outside tap is the
/// way out of the input. The action is wired here, next to the field it
/// belongs to, instead of being repeated by every screen that shows one.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    required this.showClearButton,
    this.fieldKey,
    this.clearButtonKey,
    super.key,
  });

  /// Text being edited; the screen owns it.
  final TextEditingController controller;

  /// Focus owner of the field; the screen owns it.
  final FocusNode focusNode;

  /// Invoked on every keystroke.
  final ValueChanged<String> onChanged;

  /// Invoked by the clear control: clears the text and restores the focus.
  final VoidCallback onClear;

  /// Whether the clear control is drawn. The screen tracks the text presence.
  final bool showClearButton;

  /// Key of the editable field, for tests.
  final Key? fieldKey;

  /// Key of the clear control, for tests.
  final Key? clearButtonKey;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsOf(context);
    final spacing = _spacingOf(context);
    final typography = _typographyOf(context);

    if (isCupertino(context)) {
      return TapRegion(
        onTapOutside: (_) => focusNode.unfocus(),
        child: CupertinoSearchTextField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          onSuffixTap: () => _clearWithFeedback(onClear),
          placeholder: AppStrings.searchHint,
          style: typography.body.copyWith(color: colors.onSurface),
          placeholderStyle: typography.body.copyWith(
            color: colors.onSurfaceVariant,
          ),
          itemColor: colors.onSurfaceVariant,
          suffixMode: showClearButton
              ? OverlayVisibilityMode.always
              : OverlayVisibilityMode.never,
          suffixIcon: Icon(
            CupertinoIcons.xmark_circle_fill,
            key: clearButtonKey,
            size: AppSpacing.clearIconSize,
          ),
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: spacing.space16,
            vertical: spacing.space8,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(spacing.radiusMedium),
          ),
        ),
      );
    }

    final radius = BorderRadius.circular(spacing.radiusMedium);
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onTapOutside: (_) => focusNode.unfocus(),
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
        suffixIcon: showClearButton
            ? IconButton(
                key: clearButtonKey,
                onPressed: () => _clearWithFeedback(onClear),
                tooltip: AppStrings.clearSearchLabel,
                iconSize: AppSpacing.clearIconSize,
                color: colors.onSurfaceVariant,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.touchTargetMin,
                  minHeight: AppSpacing.touchTargetMin,
                ),
                icon: const Icon(Icons.close),
              )
            : null,
      ),
    );
  }
}

/// The platform's busy indicator: [CupertinoActivityIndicator] on iOS,
/// [CircularProgressIndicator] on Android.
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    if (isCupertino(context)) return const CupertinoActivityIndicator();
    return const CircularProgressIndicator();
  }
}

/// Pull to refresh over the same sliver structure on both platforms.
///
/// The scroll view and its slivers are identical; what changes is the refresh
/// affordance: a [CupertinoSliverRefreshControl] sliver on iOS, a
/// [RefreshIndicator] around the scroll view on Android. Both call the same
/// [onRefresh], which the screen wires to `ref.invalidate`: no branch talks to
/// the API on its own.
///
/// A drag on the content dismisses the keyboard on both branches: the grid
/// sits under a search field, and on iOS the keyboard otherwise stays open
/// over the list with no way to close it.
class AppRefreshControl extends StatelessWidget {
  const AppRefreshControl({
    required this.onRefresh,
    required this.slivers,
    this.scrollKey,
    super.key,
  });

  /// Action fired by the pull gesture.
  final Future<void> Function() onRefresh;

  /// Content of the scroll view, in order, without any refresh sliver.
  final List<Widget> slivers;

  /// Key of the scroll view itself, for tests and for scrolling.
  final Key? scrollKey;

  @override
  Widget build(BuildContext context) {
    if (isCupertino(context)) {
      return CustomScrollView(
        key: scrollKey,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          CupertinoSliverRefreshControl(onRefresh: onRefresh),
          ...slivers,
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        key: scrollKey,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: slivers,
      ),
    );
  }
}

/// The platform's alert for a failure: [CupertinoAlertDialog] on iOS,
/// [AlertDialog] on Android.
///
/// Both branches render the same message, the same `Reintentar` action and the
/// same disabled state, so a failure reads the same on both platforms and only
/// the chrome changes. The message is a live region: it is announced when the
/// counter behind it changes.
class AppErrorDialog extends StatelessWidget {
  const AppErrorDialog({
    required this.message,
    required this.onRetry,
    this.retryEnabled = true,
    this.onBack,
    super.key,
  });

  /// Copy of the failure, resolved by the caller from the exception type.
  final String message;

  /// Invoked once per tap on `Reintentar`, and only while it is enabled.
  ///
  /// A `null` action means the failure cannot improve by retrying — the invalid
  /// key `403` is the case — so the action is not drawn at all on either
  /// platform. Disabling it would still advertise an action that only spends a
  /// request of the ten per minute.
  final VoidCallback? onRetry;

  /// Whether `Reintentar` is tappable. A rate limit penalty disables it while
  /// the visible counter is still above zero.
  final bool retryEnabled;

  /// Optional secondary action, drawn before the retry: the detail offers a
  /// way back out of a failure.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsOf(context);
    final typography = _typographyOf(context);
    final style = typography.body.copyWith(color: colors.onSurface);
    final back = onBack;
    final retry = onRetry;
    final body = Semantics(
      liveRegion: true,
      child: Text(message, style: style),
    );

    if (isCupertino(context)) {
      return CupertinoAlertDialog(
        content: body,
        actions: [
          if (back != null)
            CupertinoDialogAction(
              onPressed: back,
              child: const Text(AppStrings.backActionLabel),
            ),
          if (retry != null)
            CupertinoDialogAction(
              onPressed: retryEnabled ? retry : null,
              isDefaultAction: retryEnabled,
              child: const Text(AppStrings.retryActionLabel),
            ),
        ],
      );
    }

    return AlertDialog(
      backgroundColor: colors.surface,
      content: body,
      actions: [
        if (back != null)
          TextButton(
            onPressed: back,
            child: const Text(AppStrings.backActionLabel),
          ),
        if (retry != null)
          TextButton(
            onPressed: retryEnabled ? retry : null,
            child: const Text(AppStrings.retryActionLabel),
          ),
      ],
    );
  }
}
