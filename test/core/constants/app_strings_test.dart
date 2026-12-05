import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/constants/app_strings.dart';

void main() {
  test('exposes the exact product strings', () {
    expect(AppStrings.appTitle, 'Catbreeds');
    expect(AppStrings.moreActionLabel, 'Más...');
    expect(AppStrings.nameLabel, 'Nombre Raza');
    expect(AppStrings.originLabel, 'País de origen');
    expect(AppStrings.detailCountryLabel, 'Nombre del País');
    expect(AppStrings.intelligenceLabel, 'Inteligencia');
    expect(AppStrings.adaptabilityLabel, 'Adaptabilidad');
    expect(AppStrings.lifeSpanLabel, 'Tiempo de vida');
    expect(AppStrings.searchHint, 'Buscar por raza');
    expect(AppStrings.emptyValue, '—');
    expect(AppStrings.notFoundMessage, 'Raza no encontrada');
  });

  test('origin and detail country labels are distinct', () {
    expect(AppStrings.originLabel, isNot(AppStrings.detailCountryLabel));
  });

  test('parameterized messages interpolate their argument', () {
    expect(
      AppStrings.emptySearchMessage('zzz'),
      'No se encontraron razas para "zzz"',
    );
    expect(
      AppStrings.rateLimitMessage(42),
      'Demasiadas solicitudes. Probá de nuevo en 42 s.',
    );
  });
}
