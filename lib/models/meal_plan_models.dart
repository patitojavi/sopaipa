import 'food_models.dart';

class MealPlanItem {
  const MealPlanItem({
    required this.id,
    required this.planId,
    required this.dayOfWeek,
    required this.mealType,
    required this.name,
    required this.servingLabel,
    required this.calories,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.sortOrder = 0,
  });

  final String id;
  final String planId;
  /// 1 = Lunes .. 7 = Domingo.
  final int dayOfWeek;
  final MealType mealType;
  final String name;
  final String servingLabel;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final int sortOrder;

  MealPlanItem copyWith({
    String? id,
    String? planId,
    int? dayOfWeek,
    MealType? mealType,
    String? name,
    String? servingLabel,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    int? sortOrder,
  }) {
    return MealPlanItem(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      mealType: mealType ?? this.mealType,
      name: name ?? this.name,
      servingLabel: servingLabel ?? this.servingLabel,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'plan_id': planId,
      'day_of_week': dayOfWeek,
      'meal_type': mealType.name,
      'name': name,
      'serving_label': servingLabel,
      'calories': calories,
      'protein_grams': proteinGrams,
      'carbs_grams': carbsGrams,
      'fat_grams': fatGrams,
      'sort_order': sortOrder,
    };
  }

  factory MealPlanItem.fromMap(Map<String, Object?> map) {
    return MealPlanItem(
      id: map['id'] as String,
      planId: map['plan_id'] as String,
      dayOfWeek: (map['day_of_week'] as num).toInt(),
      mealType: MealType.fromName(map['meal_type'] as String),
      name: map['name'] as String,
      servingLabel: (map['serving_label'] as String?) ?? '1 porción',
      calories: (map['calories'] as num).toInt(),
      proteinGrams: (map['protein_grams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbs_grams'] as num?)?.toDouble() ?? 0,
      fatGrams: (map['fat_grams'] as num?)?.toDouble() ?? 0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class MealPlan {
  const MealPlan({
    required this.id,
    required this.name,
    this.isRecommended = false,
    this.isActive = false,
    required this.targetCaloriesSnapshot,
    this.proteinGoalSnapshot = 0,
    this.carbsGoalSnapshot = 0,
    this.fatGoalSnapshot = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncPending = true,
    this.items = const [],
  });

  final String id;
  final String name;
  final bool isRecommended;
  final bool isActive;
  final int targetCaloriesSnapshot;
  final int proteinGoalSnapshot;
  final int carbsGoalSnapshot;
  final int fatGoalSnapshot;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool syncPending;
  final List<MealPlanItem> items;

  List<MealPlanItem> itemsForDay(int dayOfWeek) {
    final filtered = items.where((i) => i.dayOfWeek == dayOfWeek).toList()
      ..sort((a, b) {
        final mealCmp = a.mealType.index.compareTo(b.mealType.index);
        if (mealCmp != 0) return mealCmp;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    return filtered;
  }

  List<MealPlanItem> itemsForDayAndMeal(int dayOfWeek, MealType mealType) {
    final filtered = items
        .where((i) => i.dayOfWeek == dayOfWeek && i.mealType == mealType)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return filtered;
  }

  int caloriesForDay(int dayOfWeek) => items
      .where((i) => i.dayOfWeek == dayOfWeek)
      .fold<int>(0, (sum, i) => sum + i.calories);

  double proteinForDay(int dayOfWeek) => items
      .where((i) => i.dayOfWeek == dayOfWeek)
      .fold<double>(0, (sum, i) => sum + i.proteinGrams);

  double carbsForDay(int dayOfWeek) => items
      .where((i) => i.dayOfWeek == dayOfWeek)
      .fold<double>(0, (sum, i) => sum + i.carbsGrams);

  double fatForDay(int dayOfWeek) => items
      .where((i) => i.dayOfWeek == dayOfWeek)
      .fold<double>(0, (sum, i) => sum + i.fatGrams);

  MealPlan copyWith({
    String? id,
    String? name,
    bool? isRecommended,
    bool? isActive,
    int? targetCaloriesSnapshot,
    int? proteinGoalSnapshot,
    int? carbsGoalSnapshot,
    int? fatGoalSnapshot,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? syncPending,
    List<MealPlanItem>? items,
  }) {
    return MealPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      isRecommended: isRecommended ?? this.isRecommended,
      isActive: isActive ?? this.isActive,
      targetCaloriesSnapshot:
          targetCaloriesSnapshot ?? this.targetCaloriesSnapshot,
      proteinGoalSnapshot: proteinGoalSnapshot ?? this.proteinGoalSnapshot,
      carbsGoalSnapshot: carbsGoalSnapshot ?? this.carbsGoalSnapshot,
      fatGoalSnapshot: fatGoalSnapshot ?? this.fatGoalSnapshot,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncPending: syncPending ?? this.syncPending,
      items: items ?? this.items,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'is_recommended': isRecommended ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'target_calories_snapshot': targetCaloriesSnapshot,
      'protein_goal_snapshot': proteinGoalSnapshot,
      'carbs_goal_snapshot': carbsGoalSnapshot,
      'fat_goal_snapshot': fatGoalSnapshot,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory MealPlan.fromMap(
    Map<String, Object?> map, {
    List<MealPlanItem> items = const [],
  }) {
    return MealPlan(
      id: map['id'] as String,
      name: map['name'] as String,
      isRecommended: ((map['is_recommended'] as num?)?.toInt() ?? 0) == 1,
      isActive: ((map['is_active'] as num?)?.toInt() ?? 0) == 1,
      targetCaloriesSnapshot: (map['target_calories_snapshot'] as num).toInt(),
      proteinGoalSnapshot:
          (map['protein_goal_snapshot'] as num?)?.toInt() ?? 0,
      carbsGoalSnapshot: (map['carbs_goal_snapshot'] as num?)?.toInt() ?? 0,
      fatGoalSnapshot: (map['fat_goal_snapshot'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
      items: items,
    );
  }
}
