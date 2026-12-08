import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';
import 'package:michi_wiki/core/theme/app_colors.dart';
import 'package:michi_wiki/core/theme/app_spacing.dart';
import 'package:michi_wiki/core/theme/app_typography.dart';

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

/// The selection click is asked for on both platforms, so no branch can draw the
/// control and forget it.
void _clearWithFeedback(VoidCallback onClear) {
  unawaited(HapticFeedback.selectionClick());
  onClear();
}

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    required this.title,
    this.titleStyle,
    this.onBack,
    super.key,
  });

  final String title;

  final TextStyle? titleStyle;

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
      leading: back == null ? null : BackButton(onPressed: back),
    );
  }
}

/// Both branches drop the focus on an outside tap: on iOS the keyboard has no
/// return key to hide it.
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

  final TextEditingController controller;

  final FocusNode focusNode;

  final ValueChanged<String> onChanged;

  final VoidCallback onClear;

  final bool showClearButton;

  final Key? fieldKey;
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

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    if (isCupertino(context)) return const CupertinoActivityIndicator();
    return const CircularProgressIndicator();
  }
}

class AppRefreshControl extends StatelessWidget {
  const AppRefreshControl({
    required this.onRefresh,
    required this.slivers,
    this.scrollKey,
    super.key,
  });

  final Future<void> Function() onRefresh;

  final List<Widget> slivers;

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

class AppErrorDialog extends StatelessWidget {
  const AppErrorDialog({
    required this.message,
    required this.onRetry,
    this.retryEnabled = true,
    this.onBack,
    super.key,
  });

  final String message;

  /// A `null` action is not drawn at all: disabling it would still advertise a tap
  /// that spends one of the ten requests per minute.
  final VoidCallback? onRetry;

  final bool retryEnabled;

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
