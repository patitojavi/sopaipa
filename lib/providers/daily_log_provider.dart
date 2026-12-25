import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/backup_models.dart';
import '../models/food_models.dart';
import '../models/off_product.dart';
import '../models/progress_models.dart';
import '../repositories/food_log_repository.dart';

class DailyLogProvider extends ChangeNotifier {
  DailyLogProvider({FoodLogRepository? repository})
      : _repository = repository ?? FoodLogRepository();

  final FoodLogRepository _repository;
  static const _uuid = Uuid();

  DateTime _selectedDate = _stripTime(DateTime.now());
  List<FoodLogEntry> _entries = const [];
  CompactedDaySummary? _compactedSummary;
  List<CustomFood> _customFoods = const [];
  List<OffProduct> _recentOffProducts = const [];
  int _waterGlasses = 0;
  bool _hasLoaded = false;
  bool _isLoading = false;
  String? _errorMessage;

  static DateTime _stripTime(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  DateTime get selectedDate => _selectedDate;
  String get dateKey => formatDateKey(_selectedDate);
  List<FoodLogEntry> get entries => _entries;
  CompactedDaySummary? get compactedSummary => _compactedSummary;
  List<CustomFood> get customFoods => _customFoods;
  List<CustomFood> get favoriteFoods =>
      _customFoods.where((f) => f.isFavorite).toList();
  List<OffProduct> get recentOffProducts => _recentOffProducts;
  int get waterGlasses => _waterGlasses;
  bool get hasLoaded => _hasLoaded;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isToday => formatDateKey(_selectedDate) == formatDateKey(DateTime.now());

  int get totalCalories =>
      (_compactedSummary?.totalCalories ?? 0) +
      _entries.fold<int>(0, (sum, entry) => sum + entry.calories);

  double get totalProtein =>
      (_compactedSummary?.totalProtein ?? 0) +
      _entries.fold<double>(0, (sum, entry) => sum + entry.proteinGrams);

  double get totalCarbs =>
      (_compactedSummary?.totalCarbs ?? 0) +
      _entries.fold<double>(0, (sum, entry) => sum + entry.carbsGrams);

  double get totalFat =>
      (_compactedSummary?.totalFat ?? 0) +
      _entries.fold<double>(0, (sum, entry) => sum + entry.fatGrams);

  List<FoodLogEntry> entriesForMeal(MealType mealType) =>
      _entries.where((e) => e.mealType == mealType).toList();

  int caloriesForMeal(MealType mealType) => entriesForMeal(mealType)
      .fold<int>(0, (sum, entry) => sum + entry.calories);

  Future<void> loadDay(DateTime date) async {
    _selectedDate = _stripTime(date);
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final key = formatDateKey(_selectedDate);
      _entries = await _repository.getLogsForDate(key);
      _compactedSummary = await _repository.getCompactedSummary(key);
      _waterGlasses = await _repository.getWaterGlasses(key);
      _customFoods = await _repository.getCustomFoods();
      _recentOffProducts = await _repository.getRecentOffProducts();
      _hasLoaded = true;
    } catch (e) {
      _errorMessage = 'No se pudo cargar el registro del día: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCustomFoods() async {
    _customFoods = await _repository.getCustomFoods();
    notifyListeners();
  }

  Future<void> previousDay() =>
      loadDay(_selectedDate.subtract(const Duration(days: 1)));

  Future<void> nextDay() =>
      loadDay(_selectedDate.add(const Duration(days: 1)));

  Future<SopaipillaUnlockEvent?> _recordSopaipillaIfMatched({
    required String name,
    required double quantity,
  }) async {
    final added = SopaipillaMatcher.countFromEntry(
      name: name,
      quantity: quantity,
    );
    if (added <= 0) return null;
    final previous =
        await _repository.getLifetimeCounter(SopaipillaMatcher.counterKey);
    final nextTotal = await _repository.incrementLifetimeCounter(
      SopaipillaMatcher.counterKey,
      added,
    );
    return SopaipillaUnlockEvent(
      previousCount: previous,
      addedCount: added,
      newTotal: nextTotal,
    );
  }

  Future<SopaipillaUnlockEvent?> addManualFoodLog({
    required MealType mealType,
    required String name,
    required String servingLabel,
    required int calories,
    double proteinGrams = 0,
    double carbsGrams = 0,
    double fatGrams = 0,
    double quantity = 1.0,
    bool saveToCustomFoods = false,
    String? brand,
  }) async {
    final now = DateTime.now();
    String? foodId;

    if (saveToCustomFoods) {
      foodId = _uuid.v4();
      final customFood = CustomFood(
        id: foodId,
        name: name.trim(),
        brand: brand?.trim().isEmpty == true ? null : brand?.trim(),
        servingLabel: servingLabel.trim().isEmpty ? '1 porción' : servingLabel.trim(),
        calories: calories,
        proteinGrams: proteinGrams,
        carbsGrams: carbsGrams,
        fatGrams: fatGrams,
        isFavorite: false,
        createdAt: now,
        updatedAt: now,
        syncPending: true,
      );
      await _repository.saveCustomFood(customFood);
      _customFoods = await _repository.getCustomFoods();
    }

    final entry = FoodLogEntry(
      id: _uuid.v4(),
      dateKey: dateKey,
      mealType: mealType,
      foodId: foodId,
      name: name.trim(),
      quantity: quantity,
      servingLabel: servingLabel.trim().isEmpty ? '1 porción' : servingLabel.trim(),
      calories: (calories * quantity).round(),
      proteinGrams: proteinGrams * quantity,
      carbsGrams: carbsGrams * quantity,
      fatGrams: fatGrams * quantity,
      loggedAt: now,
      updatedAt: now,
      syncPending: true,
    );

    await _repository.addFoodLog(entry);
    final event = await _recordSopaipillaIfMatched(
      name: entry.name,
      quantity: entry.quantity,
    );
    _entries = [..._entries, entry];
    notifyListeners();
    return event;
  }

  Future<SopaipillaUnlockEvent?> addFromCustomFood({
    required CustomFood food,
    required MealType mealType,
    double quantity = 1.0,
  }) async {
    final now = DateTime.now();
    final entry = FoodLogEntry(
      id: _uuid.v4(),
      dateKey: dateKey,
      mealType: mealType,
      foodId: food.id,
      name: food.name,
      quantity: quantity,
      servingLabel: food.servingLabel,
      calories: (food.calories * quantity).round(),
      proteinGrams: food.proteinGrams * quantity,
      carbsGrams: food.carbsGrams * quantity,
      fatGrams: food.fatGrams * quantity,
      loggedAt: now,
      updatedAt: now,
      syncPending: true,
    );

    await _repository.addFoodLog(entry);
    final event = await _recordSopaipillaIfMatched(
      name: entry.name,
      quantity: entry.quantity,
    );
    _entries = [..._entries, entry];
    notifyListeners();
    return event;
  }

  Future<SopaipillaUnlockEvent?> updateFoodLogEntry({
    required FoodLogEntry entry,
    required String name,
    required double quantity,
    required int totalCalories,
  }) async {
    final safeQty = quantity <= 0 ? 1.0 : quantity;
    final oldQty = entry.quantity <= 0 ? 1.0 : entry.quantity;
    final ratio = safeQty / oldQty;

    final prevSopaipillas = SopaipillaMatcher.countFromEntry(
      name: entry.name,
      quantity: entry.quantity,
    );
    final nextSopaipillas = SopaipillaMatcher.countFromEntry(
      name: name,
      quantity: safeQty,
    );

    final updated = entry.copyWith(
      name: name.trim().isEmpty ? entry.name : name.trim(),
      quantity: safeQty,
      calories: totalCalories < 0 ? 0 : totalCalories,
      proteinGrams: entry.proteinGrams * ratio,
      carbsGrams: entry.carbsGrams * ratio,
      fatGrams: entry.fatGrams * ratio,
      updatedAt: DateTime.now(),
      syncPending: true,
    );

    await _repository.updateFoodLog(updated);
    SopaipillaUnlockEvent? event;
    final delta = nextSopaipillas - prevSopaipillas;
    if (delta > 0) {
      final previous =
          await _repository.getLifetimeCounter(SopaipillaMatcher.counterKey);
      final nextTotal = await _repository.incrementLifetimeCounter(
        SopaipillaMatcher.counterKey,
        delta,
      );
      event = SopaipillaUnlockEvent(
        previousCount: previous,
        addedCount: delta,
        newTotal: nextTotal,
      );
    }

    _entries = _entries.map((e) => e.id == updated.id ? updated : e).toList();
    notifyListeners();
    return event;
  }

  Future<void> deleteFoodLog(String id) async {
    await _repository.deleteFoodLog(id);
    _entries = _entries.where((e) => e.id != id).toList();
    notifyListeners();
  }

  Future<void> incrementWater() => _setWater(_waterGlasses + 1);

  Future<void> decrementWater() =>
      _setWater(_waterGlasses > 0 ? _waterGlasses - 1 : 0);

  Future<void> _setWater(int glasses) async {
    await _repository.setWaterGlasses(dateKey, glasses);
    _waterGlasses = glasses;
    notifyListeners();
  }

  Future<CustomFood> saveCustomFood({
    String? id,
    required String name,
    String? brand,
    required String servingLabel,
    required int calories,
    double proteinGrams = 0,
    double carbsGrams = 0,
    double fatGrams = 0,
    bool isFavorite = false,
  }) async {
    final now = DateTime.now();
    final existing = id == null
        ? null
        : _customFoods.cast<CustomFood?>().firstWhere(
              (f) => f?.id == id,
              orElse: () => null,
            );
    final food = CustomFood(
      id: id ?? _uuid.v4(),
      name: name.trim(),
      brand: brand?.trim().isEmpty == true ? null : brand?.trim(),
      servingLabel: servingLabel.trim().isEmpty ? '1 porción' : servingLabel.trim(),
      calories: calories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      isFavorite: isFavorite,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      syncPending: true,
    );

    await _repository.saveCustomFood(food);
    _customFoods = await _repository.getCustomFoods();
    notifyListeners();
    return food;
  }

  Future<void> toggleFavorite(CustomFood food) async {
    await _repository.toggleFavorite(food.id, !food.isFavorite);
    _customFoods = await _repository.getCustomFoods();
    notifyListeners();
  }

  Future<void> deleteCustomFood(String id) async {
    await _repository.deleteCustomFood(id);
    _customFoods = _customFoods.where((f) => f.id != id).toList();
    notifyListeners();
  }

  Future<SopaipillaUnlockEvent?> addFromOffProduct({
    required OffProduct product,
    required MealType mealType,
    required double grams,
    bool saveToCustomFoods = false,
  }) async {
    final now = DateTime.now();
    final safeGrams = grams <= 0 ? 100.0 : grams;
    final gramsLabel = safeGrams == safeGrams.roundToDouble()
        ? '${safeGrams.toInt()} g'
        : '${safeGrams.toStringAsFixed(1)} g';
    final calories = product.caloriesForGrams(safeGrams);
    final protein = product.proteinForGrams(safeGrams);
    final carbs = product.carbsForGrams(safeGrams);
    final fat = product.fatForGrams(safeGrams);

    await _repository.saveRecentOffProduct(product);
    _recentOffProducts = await _repository.getRecentOffProducts();

    String? customFoodId;
    if (saveToCustomFoods) {
      customFoodId = _uuid.v4();
      final customFood = CustomFood(
        id: customFoodId,
        name: product.name,
        brand: product.brand,
        servingLabel: gramsLabel,
        calories: calories,
        proteinGrams: protein,
        carbsGrams: carbs,
        fatGrams: fat,
        isFavorite: false,
        createdAt: now,
        updatedAt: now,
        syncPending: true,
      );
      await _repository.saveCustomFood(customFood);
      _customFoods = await _repository.getCustomFoods();
    }

    final entry = FoodLogEntry(
      id: _uuid.v4(),
      dateKey: dateKey,
      mealType: mealType,
      foodId: customFoodId,
      name: product.brand == null ? product.name : '${product.name} (${product.brand})',
      quantity: 1.0,
      servingLabel: gramsLabel,
      calories: calories,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
      loggedAt: now,
      updatedAt: now,
      syncPending: true,
    );

    await _repository.addFoodLog(entry);
    final event = await _recordSopaipillaIfMatched(
      name: entry.name,
      quantity: 1.0,
    );
    _entries = [..._entries, entry];
    notifyListeners();
    return event;
  }

  Future<void> deleteRecentOffProduct(String code) async {
    await _repository.deleteRecentOffProduct(code);
    _recentOffProducts =
        _recentOffProducts.where((p) => p.code != code).toList();
    notifyListeners();
  }
}
