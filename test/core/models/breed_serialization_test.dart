import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:michi_wiki/core/models/breed.dart';

void main() {
  test('the image block is emitted exactly when the payload carries one', () {
    final raw =
        jsonDecode(File('test/fixtures/breeds.json').readAsStringSync())
            as List<dynamic>;

    var withImage = 0;
    for (final element in raw) {
      final payload = element as Map<String, dynamic>;
      final breed = Breed.fromJson(payload);
      final json = breed.toJson();

      expect(
        json.containsKey('image'),
        payload['image'] != null,
        reason: '${breed.id} must not gain or lose an image block',
      );
      expect(
        json['life_span'],
        breed.lifeSpan,
        reason: '${breed.id} must round-trip the raw life_span string',
      );
      if (json.containsKey('image')) withImage++;
    }

    expect(withImage, inInclusiveRange(1, raw.length));
  });

  test('a doubled, quoted or numeric size decodes without throwing', () {
    final breed = Breed.fromJson({
      'id': 'x',
      'name': 'X',
      'description': 'd',
      'temperament': 't',
      'life_span': '1',
      'intelligence': 5.0,
      'adaptability': '3',
      'image': {
        'url': 'https://example.test/x.jpg',
        'width': 3114.0,
        'height': '2609',
      },
    });

    expect(breed.intelligence, 5);
    expect(breed.adaptability, 3);
    expect(breed.imageWidth, 3114);
    expect(breed.imageHeight, 2609);
    expect(breed.lifeSpan, '1', reason: 'free text is never parsed');
  });
}
