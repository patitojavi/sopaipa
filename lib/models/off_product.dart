class OffProduct {
  const OffProduct({
    required this.code,
    required this.name,
    this.brand,
    this.imageUrl,
    required this.kcalPer100g,
    this.proteinPer100g = 0,
    this.carbsPer100g = 0,
    this.fatPer100g = 0,
    this.fiberPer100g,
    this.sugarsPer100g,
    this.saltPer100g,
    this.servingSizeLabel,
    this.servingQuantityGrams,
    this.nutriScore,
    this.lastUsedAt,
  });

  final String code;
  final String name;
  final String? brand;
  final String? imageUrl;
  final double kcalPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final double? fiberPer100g;
  final double? sugarsPer100g;
  final double? saltPer100g;
  final String? servingSizeLabel;
  final double? servingQuantityGrams;
  final String? nutriScore;
  final DateTime? lastUsedAt;

  int caloriesForGrams(double grams) => ((kcalPer100g * grams) / 100).round();
  double proteinForGrams(double grams) => (proteinPer100g * grams) / 100;
  double carbsForGrams(double grams) => (carbsPer100g * grams) / 100;
  double fatForGrams(double grams) => (fatPer100g * grams) / 100;
  double? fiberForGrams(double grams) =>
      fiberPer100g == null ? null : (fiberPer100g! * grams) / 100;
  double? sugarsForGrams(double grams) =>
      sugarsPer100g == null ? null : (sugarsPer100g! * grams) / 100;
  double? saltForGrams(double grams) =>
      saltPer100g == null ? null : (saltPer100g! * grams) / 100;

  OffProduct copyWith({DateTime? lastUsedAt}) {
    return OffProduct(
      code: code,
      name: name,
      brand: brand,
      imageUrl: imageUrl,
      kcalPer100g: kcalPer100g,
      proteinPer100g: proteinPer100g,
      carbsPer100g: carbsPer100g,
      fatPer100g: fatPer100g,
      fiberPer100g: fiberPer100g,
      sugarsPer100g: sugarsPer100g,
      saltPer100g: saltPer100g,
      servingSizeLabel: servingSizeLabel,
      servingQuantityGrams: servingQuantityGrams,
      nutriScore: nutriScore,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'code': code,
      'name': name,
      'brand': brand,
      'image_url': imageUrl,
      'kcal_per_100g': kcalPer100g,
      'protein_per_100g': proteinPer100g,
      'carbs_per_100g': carbsPer100g,
      'fat_per_100g': fatPer100g,
      'fiber_per_100g': fiberPer100g,
      'sugars_per_100g': sugarsPer100g,
      'salt_per_100g': saltPer100g,
      'serving_size_label': servingSizeLabel,
      'serving_quantity_grams': servingQuantityGrams,
      'nutri_score': nutriScore,
      'last_used_at': (lastUsedAt ?? DateTime.now()).toUtc().toIso8601String(),
    };
  }

  factory OffProduct.fromMap(Map<String, Object?> map) {
    final lastUsedRaw = map['last_used_at'] as String?;
    return OffProduct(
      code: map['code'] as String,
      name: map['name'] as String,
      brand: map['brand'] as String?,
      imageUrl: map['image_url'] as String?,
      kcalPer100g: (map['kcal_per_100g'] as num).toDouble(),
      proteinPer100g: (map['protein_per_100g'] as num?)?.toDouble() ?? 0,
      carbsPer100g: (map['carbs_per_100g'] as num?)?.toDouble() ?? 0,
      fatPer100g: (map['fat_per_100g'] as num?)?.toDouble() ?? 0,
      fiberPer100g: (map['fiber_per_100g'] as num?)?.toDouble(),
      sugarsPer100g: (map['sugars_per_100g'] as num?)?.toDouble(),
      saltPer100g: (map['salt_per_100g'] as num?)?.toDouble(),
      servingSizeLabel: map['serving_size_label'] as String?,
      servingQuantityGrams: (map['serving_quantity_grams'] as num?)?.toDouble(),
      nutriScore: map['nutri_score'] as String?,
      lastUsedAt: lastUsedRaw == null
          ? null
          : DateTime.tryParse(lastUsedRaw)?.toLocal(),
    );
  }

  static double? _toDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim().replaceAll(',', '.'));
    }
    return null;
  }

  static String? _cleanString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _cleanBrand(Object? value) {
    if (value is String) return _cleanString(value);
    if (value is List) {
      final parts = value
          .whereType<String>()
          .map((item) => item.trim().replaceFirst(RegExp(r'^[a-z]{2}:'), ''))
          .where((item) => item.isNotEmpty)
          .toList();
      if (parts.isEmpty) return null;
      return parts.join(', ');
    }
    return null;
  }

  static OffProduct? fromApiJson(Map<String, dynamic> json) {
    final code = _cleanString(json['code']);
    final nameEs = _cleanString(json['product_name_es']);
    final nameGeneric = _cleanString(json['product_name']);
    final name = nameEs ?? nameGeneric;
    if (code == null || name == null) return null;

    final nutriments = json['nutriments'] is Map
        ? Map<String, dynamic>.from(json['nutriments'] as Map)
        : const <String, dynamic>{};

    double? kcal = _toDouble(nutriments['energy-kcal_100g']);
    if (kcal == null) {
      final kj = _toDouble(nutriments['energy-kj_100g']);
      if (kj != null) {
        kcal = kj / 4.184;
      }
    }
    if (kcal == null || kcal.isNaN || kcal.isInfinite || kcal < 0) {
      return null;
    }

    final nutriScoreRaw = _cleanString(json['nutriscore_grade'])?.toLowerCase();
    final validNutriScore =
        const {'a', 'b', 'c', 'd', 'e'}.contains(nutriScoreRaw)
            ? nutriScoreRaw
            : null;

    return OffProduct(
      code: code,
      name: name,
      brand: _cleanBrand(json['brands']),
      imageUrl: _cleanString(json['image_front_small_url']) ??
          _cleanString(json['image_small_url']),
      kcalPer100g: kcal,
      proteinPer100g: _toDouble(nutriments['proteins_100g']) ?? 0,
      carbsPer100g: _toDouble(nutriments['carbohydrates_100g']) ?? 0,
      fatPer100g: _toDouble(nutriments['fat_100g']) ?? 0,
      fiberPer100g: _toDouble(nutriments['fiber_100g']),
      sugarsPer100g: _toDouble(nutriments['sugars_100g']),
      saltPer100g: _toDouble(nutriments['salt_100g']),
      servingSizeLabel: _cleanString(json['serving_size']),
      servingQuantityGrams: _toDouble(json['serving_quantity']),
      nutriScore: validNutriScore,
    );
  }
}
