import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/features/breeds/application/breeds_notifier.dart';
import 'package:michi_wiki/shared/ui/molecules/error_view.dart';

/// Failure state of the list: the message of the [AppException] plus the
/// `Reintentar` action, which re-runs the single load.
class BreedsErrorState extends ConsumerWidget {
  const BreedsErrorState({required this.error, super.key});

  /// The error the list resolved with.
  final Object error;

  /// The notifier only rethrows [AppException]; anything else is reported as a
  /// server failure instead of being swallowed.
  static const int _unexpectedStatus = 500;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: ErrorView(
        exception: error is AppException
            ? error as AppException
            : const ServerException(_unexpectedStatus),
        onRetry: () => ref.invalidate(breedsNotifierProvider),
      ),
    );
  }
}
