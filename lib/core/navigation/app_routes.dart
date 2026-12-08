/// Typed locations for every destination; no screen writes a path by hand.
abstract final class AppRoutes {
  static const String splash = '/';

  static const String breeds = '/breeds';

  static const String breedDetailPattern = '/breeds/:id';

  static String breedDetail(String id) => '/breeds/$id';
}
