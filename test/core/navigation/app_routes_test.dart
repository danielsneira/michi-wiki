import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/navigation/app_routes.dart';

void main() {
  test('declares one typed path per destination', () {
    expect(AppRoutes.splash, '/');
    expect(AppRoutes.breeds, '/breeds');
    expect(AppRoutes.breedDetailPattern, '/breeds/:id');
  });

  test('breedDetail builds the detail location from the id', () {
    expect(AppRoutes.breedDetail('abc'), '/breeds/abc');
    expect(AppRoutes.breedDetail('sph'), '/breeds/sph');
  });

  test('breedDetail matches the declared pattern', () {
    expect(
      AppRoutes.breedDetailPattern.replaceFirst(':id', 'abc'),
      AppRoutes.breedDetail('abc'),
    );
  });
}
