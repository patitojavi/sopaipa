enum MealType {
  breakfast(label: 'Desayuno'),
  lunch(label: 'Almuerzo'),
  afternoonSnack(label: 'Merienda'),
  dinner(label: 'Cena'),
  snacks(label: 'Snacks');

  const MealType({required this.label});

  final String label;

  static MealType fromName(String value) {
    return MealType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MealType.snacks,
    );
  }
}

class CustomFood {
  const CustomFood({
    required this.id,
    required this.name,
    this.brand,
    required this.servingLabel,
    required this.calories,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
    this.syncPending = true,
  });

  final String id;
  final String name;
  final String? brand;
  final String servingLabel;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool syncPending;

  CustomFood copyWith({
    String? id,
    String? name,
    String? brand,
    String? servingLabel,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? syncPending,
  }) {
    return CustomFood(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      servingLabel: servingLabel ?? this.servingLabel,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncPending: syncPending ?? this.syncPending,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'serving_label': servingLabel,
      'calories': calories,
      'protein_grams': proteinGrams,
      'carbs_grams': carbsGrams,
      'fat_grams': fatGrams,
      'is_favorite': isFavorite ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory CustomFood.fromMap(Map<String, Object?> map) {
    return CustomFood(
      id: map['id'] as String,
      name: map['name'] as String,
      brand: map['brand'] as String?,
      servingLabel: (map['serving_label'] as String?) ?? '1 porción',
      calories: (map['calories'] as num).toInt(),
      proteinGrams: (map['protein_grams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbs_grams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fat_grams'] as num?)?.toDouble() ?? 0,
      isFavorite: ((map['is_favorite'] as num?)?.toInt() ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}

class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.dateKey,
    required this.mealType,
    this.foodId,
    required this.name,
    this.quantity = 1.0,
    required this.servingLabel,
    required this.calories,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    required this.loggedAt,
    required this.updatedAt,
    this.syncPending = true,
  });

  final String id;
  /// Formato `YYYY-MM-DD` (fecha local del usuario).
  final String dateKey;
  final MealType mealType;
  final String? foodId;
  final String name;
  final double quantity;
  final String servingLabel;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final DateTime loggedAt;
  final DateTime updatedAt;
  final bool syncPending;

  FoodLogEntry copyWith({
    String? id,
    String? dateKey,
    MealType? mealType,
    String? foodId,
    String? name,
    double? quantity,
    String? servingLabel,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    DateTime? loggedAt,
    DateTime? updatedAt,
    bool? syncPending,
  }) {
    return FoodLogEntry(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      mealType: mealType ?? this.mealType,
      foodId: foodId ?? this.foodId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      servingLabel: servingLabel ?? this.servingLabel,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      loggedAt: loggedAt ?? this.loggedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncPending: syncPending ?? this.syncPending,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'date_key': dateKey,
      'meal_type': mealType.name,
      'food_id': foodId,
      'name': name,
      'quantity': quantity,
      'serving_label': servingLabel,
      'calories': calories,
      'protein_grams': proteinGrams,
      'carbs_grams': carbsGrams,
      'fat_grams': fatGrams,
      'logged_at': loggedAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory FoodLogEntry.fromMap(Map<String, Object?> map) {
    return FoodLogEntry(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      mealType: MealType.fromName(map['meal_type'] as String),
      foodId: map['food_id'] as String?,
      name: map['name'] as String,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
      servingLabel: (map['serving_label'] as String?) ?? '1 porción',
      calories: (map['calories'] as num).toInt(),
      proteinGrams: (map['protein_grams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbs_grams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fat_grams'] as num?)?.toDouble() ?? 0,
      loggedAt: DateTime.parse(map['logged_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}

String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class SopaipillaMatcher {
  const SopaipillaMatcher._();

  static const String counterKey = 'sopaipillas_total';

  static final RegExp _wordPattern = RegExp(
    r'\bsopaip(?:illa|a)s?\b',
    caseSensitive: false,
  );

  static final RegExp _leadingNumberPattern = RegExp(
    r'(?:^|\b)(\d{1,3})\s+sopaip(?:illa|a)s?\b',
    caseSensitive: false,
  );

  /// Devuelve cuántas sopaipillas aporta un registro (0 si no es sopaipilla).
  static int countFromEntry({
    required String name,
    required double quantity,
  }) {
    final trimmed = name.trim();
    if (!_wordPattern.hasMatch(trimmed)) return 0;

    final safeQty = quantity <= 0 ? 1.0 : quantity;
    final match = _leadingNumberPattern.firstMatch(trimmed);
    if (match != null) {
      final explicit = int.tryParse(match.group(1) ?? '');
      if (explicit != null && explicit > 0) {
        final scaled = (explicit * safeQty).round();
        return scaled < 1 ? 1 : scaled;
      }
    }

    final rounded = safeQty.round();
    return rounded < 1 ? 1 : rounded;
  }
}
