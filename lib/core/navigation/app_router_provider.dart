import 'package:go_router/go_router.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router_provider.g.dart';

/// The single router instance of the app.
///
/// `keepAlive`: the navigation stack has to survive every rebuild of the tree above
/// `MaterialApp.router`.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) => createAppRouter();
