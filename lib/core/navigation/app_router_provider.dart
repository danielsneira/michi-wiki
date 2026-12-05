import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:michi_wiki/core/navigation/app_router.dart';

/// The single router instance of the app.
///
/// `Provider` is not `autoDispose`, so it is keepAlive: the navigation stack
/// survives every rebuild of the widget tree above `MaterialApp.router`.
final appRouterProvider = Provider<GoRouter>((ref) => createAppRouter());
