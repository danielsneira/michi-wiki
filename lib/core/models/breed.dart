import 'package:flutter/foundation.dart';

/// A cat breed. Data-only, immutable, tolerant to missing fields.
@immutable
final class Breed {
  const Breed({
    required this.id,
    required this.name,
    required this.description,
    required this.temperament,
    required this.lifeSpan,
    this.origin,
    this.intelligence,
    this.adaptability,
    this.imageUrl,
    this.imageWidth,
    this.imageHeight,
  });

  factory Breed.fromJson(Map<String, dynamic> json) {
    // `image` is absent (not null) in 41 of 107 real breeds.
    final image = json['image'] as Map<String, dynamic>?;
    return Breed(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      temperament: json['temperament']?.toString() ?? '',
      origin: json['origin']?.toString(),
      lifeSpan: json['life_span']?.toString() ?? '',
      intelligence: _toInt(json['intelligence']),
      adaptability: _toInt(json['adaptability']),
      imageUrl: image?['url']?.toString(),
      imageWidth: _toInt(image?['width']),
      imageHeight: _toInt(image?['height']),
    );
  }

  final String id;
  final String name;
  final String description;
  final String temperament;

  /// Raw free text such as `"14-17"` or `"1"`; never parsed.
  final String lifeSpan;
  final String? origin;
  final int? intelligence;
  final int? adaptability;
  final String? imageUrl;
  final int? imageWidth;
  final int? imageHeight;

  /// Accepts int, double, numeric String or null without throwing.
  static int? _toInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return num.tryParse(value)?.toInt();
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'temperament': temperament,
    'origin': origin,
    'life_span': lifeSpan,
    'intelligence': intelligence,
    'adaptability': adaptability,
    if (imageUrl != null || imageWidth != null || imageHeight != null)
      'image': {'url': imageUrl, 'width': imageWidth, 'height': imageHeight},
  };

  @override
  bool operator ==(Object other) =>
      other is Breed &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.temperament == temperament &&
      other.lifeSpan == lifeSpan &&
      other.origin == origin &&
      other.intelligence == intelligence &&
      other.adaptability == adaptability &&
      other.imageUrl == imageUrl &&
      other.imageWidth == imageWidth &&
      other.imageHeight == imageHeight;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    temperament,
    lifeSpan,
    origin,
    intelligence,
    adaptability,
    imageUrl,
    imageWidth,
    imageHeight,
  );

  @override
  String toString() => 'Breed($id, $name)';
}
