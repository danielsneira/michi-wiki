/// Typed locations for every destination; no screen writes a path by hand.
abstract final class AppRoutes {
  /// Splash: the app's entry location.
  static const String splash = '/';

  /// Landing: search field plus the breed grid.
  static const String breeds = '/breeds';

  /// Detail pattern, as declared in the route table.
  static const String breedDetailPattern = '/breeds/:id';

  /// Detail location for a breed id.
  static String breedDetail(String id) => '/breeds/$id';
}
