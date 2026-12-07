import 'dart:convert';
import 'dart:typed_data';

const productCategories = <String>[
  'Food',
  'Beverage',
  'Merchandise',
  'Service',
  'Other',
];

const productColorValues = <int>[
  0xFF0F766E,
  0xFF0E7490,
  0xFF1D4ED8,
  0xFF7C3AED,
  0xFFBE123C,
  0xFFC2410C,
  0xFFA16207,
  0xFF4D7C0F,
];

class Product {
  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.colorValue,
    this.imageBase64,
    required this.createdAt,
    required this.updatedAt,
  }) : imageBytes = _decodeImage(imageBase64);

  final String id;
  final String name;
  final double price;
  final String category;
  final int colorValue;
  final String? imageBase64;
  final Uint8List? imageBytes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Product copyWith({
    String? name,
    double? price,
    String? category,
    int? colorValue,
    String? imageBase64,
    bool clearImage = false,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
      colorValue: colorValue ?? this.colorValue,
      imageBase64: clearImage ? null : (imageBase64 ?? this.imageBase64),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'price': price,
      'category': category,
      'colorValue': colorValue,
      'imageBase64': imageBase64,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      category: map['category'] as String? ?? 'Other',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? productColorValues.first,
      imageBase64: map['imageBase64'] as String?,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  static Uint8List? _decodeImage(String? source) {
    if (source == null || source.isEmpty) return null;
    try {
      return base64Decode(source);
    } on FormatException {
      return null;
    }
  }

  static DateTime _parseDate(Object? value) {
    return DateTime.tryParse(value as String? ?? '') ?? DateTime.now();
  }
}
