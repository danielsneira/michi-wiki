import 'package:go_router/go_router.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router_provider.g.dart';

/// The single router instance of the app.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the navigation
/// stack survives every rebuild of the widget tree above
/// `MaterialApp.router`.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) => createAppRouter();
