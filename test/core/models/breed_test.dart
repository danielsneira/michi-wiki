import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/models/breed.dart';

Map<String, dynamic> base([Map<String, dynamic> extra = const {}]) => {
  'id': 'abys',
  'name': 'Abyssinian',
  'description': 'Active',
  'temperament': 'Active, Energetic',
  'life_span': '14-15',
  'origin': 'Egypt',
  ...extra,
};

List<dynamic> loadFixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync()) as List<dynamic>;

void main() {
  test('decodes the nested image into three fields', () {
    final b = Breed.fromJson(
      base({
        'image': {'url': 'https://x/a.jpg', 'width': 3114, 'height': 2609},
      }),
    );
    expect(b.imageUrl, 'https://x/a.jpg');
    expect(b.imageWidth, 3114);
    expect(b.imageHeight, 2609);
    expect(b.origin, 'Egypt');
  });

  test('all 107 real records decode without throwing', () {
    final raw = loadFixture('breeds.json');
    expect(raw, hasLength(107));
    for (final item in raw) {
      final b = Breed.fromJson(item as Map<String, dynamic>);
      expect(b.id, isNotEmpty);
      expect(b.name, isNotEmpty);
      expect(b.description, isNotEmpty);
      expect(b.temperament, isNotEmpty);
    }
  });

  test('image absent, null, empty or without url leaves image fields null', () {
    for (final extra in <Map<String, dynamic>>[
      {},
      {'image': null},
      {'image': <String, dynamic>{}},
    ]) {
      final b = Breed.fromJson(base(extra));
      expect(b.imageUrl, isNull);
      expect(b.imageWidth, isNull);
      expect(b.imageHeight, isNull);
    }
  });

  test('missing scores stay null instead of 0', () {
    final b = Breed.fromJson(base());
    expect(b.intelligence, isNull);
    expect(b.adaptability, isNull);
  });

  test('present scores decode as int, double and numeric string', () {
    for (final v in <List<Object>>[
      [5, 4],
      [5.0, 4.0],
      ['5', '4'],
    ]) {
      final b = Breed.fromJson(
        base({'intelligence': v[0], 'adaptability': v[1]}),
      );
      expect(b.intelligence, 5);
      expect(b.adaptability, 4);
    }
  });

  test('image width and height tolerate double and numeric string', () {
    final b = Breed.fromJson(
      base({
        'image': {'url': 'u', 'width': 100.0, 'height': '200'},
      }),
    );
    expect(b.imageWidth, 100);
    expect(b.imageHeight, 200);
  });

  test('mixed record keeps each score independent', () {
    final b = Breed.fromJson(base({'intelligence': 3}));
    expect(b.intelligence, 3);
    expect(b.adaptability, isNull);
  });

  test('origin null stays null and life_span stays raw text', () {
    final a = Breed.fromJson(base({'origin': null, 'life_span': '1'}));
    expect(a.origin, isNull);
    expect(a.lifeSpan, '1');
    expect(Breed.fromJson(base()).lifeSpan, '14-15');
  });

  test('missing description and temperament fall back to empty string', () {
    final b = Breed.fromJson(const {'id': 'x', 'name': 'X', 'life_span': '1'});
    expect(b.description, '');
    expect(b.temperament, '');
  });

  test('full schema fixture decodes populated scores', () {
    final raw = loadFixture('breeds_full_schema.json');
    expect(raw, hasLength(3));
    final withScores = raw
        .map((e) => Breed.fromJson(e as Map<String, dynamic>))
        .where((b) => b.intelligence != null);
    expect(withScores, isNotEmpty);
  });

  test('toJson round-trips through fromJson', () {
    final b = Breed.fromJson(
      base({
        'intelligence': 5,
        'image': {'url': 'u', 'width': 1, 'height': 2},
      }),
    );
    expect(Breed.fromJson(b.toJson()), b);
  });

  test('equal records share hashCode and render the same label', () {
    final b = Breed.fromJson(base());
    final same = Breed.fromJson(base());
    final other = Breed.fromJson(base({'name': 'Persian'}));

    expect(b, same);
    expect(b.hashCode, same.hashCode);
    expect(b, isNot(other));
    expect(b.toString(), 'Breed(abys, Abyssinian)');
  });
}
