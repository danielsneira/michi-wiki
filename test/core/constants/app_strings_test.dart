import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';

void main() {
  test('exposes the exact product strings', () {
    expect(AppStrings.appTitle, 'Michi Wiki');
    expect(AppStrings.moreActionLabel, 'More...');
    expect(AppStrings.nameLabel, 'Breed name');
    expect(AppStrings.originLabel, 'Origin');
    expect(AppStrings.detailCountryLabel, 'Country of origin');
    expect(AppStrings.intelligenceLabel, 'Intelligence');
    expect(AppStrings.temperamentLabel, 'Temperament');
    expect(AppStrings.adaptabilityLabel, 'Adaptability');
    expect(AppStrings.lifeSpanLabel, 'Life span');
    expect(AppStrings.searchHint, 'Search breeds');
    expect(AppStrings.notFoundMessage, 'Breed not found');
  });

  test('origin and detail country labels are distinct', () {
    expect(AppStrings.originLabel, isNot(AppStrings.detailCountryLabel));
  });

  test('parameterized messages interpolate their argument', () {
    expect(AppStrings.emptySearchMessage('zzz'), 'No breeds found for "zzz"');
    expect(
      AppStrings.rateLimitMessage(42),
      'Too many requests. Try again in 42 s.',
    );
    expect(
      AppStrings.photoSemanticsLabel('Siamese'),
      'Photo of the Siamese breed',
    );
  });
}
