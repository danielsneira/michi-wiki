/// Every user-visible string of the product (English copy).
abstract final class AppStrings {
  static const String appTitle = 'Michi Wiki';
  static const String moreActionLabel = 'More...';
  static const String nameLabel = 'Breed name';
  static const String originLabel = 'Origin';
  static const String temperamentLabel = 'Temperament';
  static const String detailCountryLabel = 'Country of origin';
  static const String intelligenceLabel = 'Intelligence';
  static const String adaptabilityLabel = 'Adaptability';
  static const String lifeSpanLabel = 'Life span';
  static const String searchHint = 'Search breeds';
  static const String clearSearchLabel = 'Clear search';
  static const String retryActionLabel = 'Retry';
  static const String backActionLabel = 'Back';
  static const String emptyTitle = 'No breeds to show';
  static const String emptySearchHint =
      'Check the spelling or try another part of the name.';
  static const String notFoundMessage = 'Breed not found';
  static const String errorNetworkMessage =
      'No connection. Check your network and try again.';
  static const String errorAuthMessage =
      'Could not authenticate with the breeds service.';
  static const String errorServerMessage =
      'The service did not answer as expected. Try again later.';
  static const String errorParseMessage =
      'We could not read the response from the service.';

  static String emptySearchMessage(String query) =>
      'No breeds found for "$query"';

  /// Screen reader label of the breed photo in the detail.
  static String photoSemanticsLabel(String name) => 'Photo of the $name breed';

  static String rateLimitMessage(int seconds) =>
      'Too many requests. Try again in $seconds s.';
}
