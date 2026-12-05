/// Every user-visible string of the product (Spanish UI copy).
abstract final class AppStrings {
  static const String appTitle = 'Catbreeds';
  static const String moreActionLabel = 'Más...';
  static const String nameLabel = 'Nombre Raza';
  static const String originLabel = 'País de origen';
  static const String detailCountryLabel = 'Nombre del País';
  static const String intelligenceLabel = 'Inteligencia';
  static const String adaptabilityLabel = 'Adaptabilidad';
  static const String lifeSpanLabel = 'Tiempo de vida';
  static const String searchHint = 'Buscar por raza';
  static const String clearSearchLabel = 'Limpiar búsqueda';
  static const String retryActionLabel = 'Reintentar';
  static const String backActionLabel = 'Volver';
  static const String emptyValue = '—';
  static const String emptyTitle = 'No hay razas para mostrar';
  static const String emptySearchHint =
      'Revisá la ortografía o probá con otra parte del nombre.';
  static const String notFoundMessage = 'Raza no encontrada';
  static const String errorNetworkMessage =
      'No hay conexión. Revisá tu red e intentá de nuevo.';
  static const String errorAuthMessage =
      'No se pudo autenticar con el servicio de razas.';
  static const String errorServerMessage =
      'El servicio no respondió como esperábamos. Intentá más tarde.';
  static const String errorParseMessage =
      'No pudimos interpretar la respuesta del servicio.';

  static String emptySearchMessage(String query) =>
      'No se encontraron razas para "$query"';

  /// Screen reader label of the breed photo in the detail.
  static String photoSemanticsLabel(String name) => 'Foto de la raza $name';

  static String rateLimitMessage(int seconds) =>
      'Demasiadas solicitudes. Probá de nuevo en $seconds s.';
}
