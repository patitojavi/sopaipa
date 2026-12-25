import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/food_models.dart';
import '../models/progress_models.dart';
import '../models/user_profile.dart';
import '../repositories/progress_repository.dart';
import '../services/progress_calculator.dart';

class ProgressProvider extends ChangeNotifier {
  ProgressProvider({ProgressRepository? repository})
      : _repository = repository ?? ProgressRepository();

  final ProgressRepository _repository;
  static const _uuid = Uuid();

  List<WeightLog> _weightLogs = const [];
  WeightSummary? _weightSummary;
  GamificationSummary? _gamification;
  bool _isLoading = false;
  String? _errorMessage;

  List<WeightLog> get weightLogs => _weightLogs;
  WeightSummary? get weightSummary => _weightSummary;
  GamificationSummary? get gamification => _gamification;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadProgress(
    UserProfile profile, {
    DateTime? todayOverride,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final weightLogs = await _repository.getWeightLogs();
      final dailyCalories = await _repository.getDailyCaloriesTotals();
      final dailyWater = await _repository.getDailyWaterTotals();
      final dailyProtein = await _repository.getDailyProteinTotals();
      final dailyMealTypes = await _repository.getDailyMealTypeCounts();
      final foodCount = await _repository.getFoodLogsCount();
      final customFoodCount = await _repository.getCustomFoodsCount();
      final favoriteFoodCount = await _repository.getFavoriteFoodsCount();
      final recentOffCount = await _repository.getRecentOffProductsCount();
      final sopaipillaCount = await _repository.getSopaipillaLifetimeCount();
      final flexDays = await _repository.getFlexDays();

      final totalWaterGlasses =
          dailyWater.values.fold<int>(0, (sum, v) => sum + v);

      final weightSummary = ProgressCalculator.calculateWeightSummary(
        logs: weightLogs,
        targetWeightKg: profile.targetWeightKg,
        fallbackInitialWeightKg: profile.weightKg,
      );

      final gamification = ProgressCalculator.calculateGamification(
        dailyCaloriesByDate: dailyCalories,
        dailyWaterByDate: dailyWater,
        dailyProteinByDate: dailyProtein,
        dailyMealTypeCounts: dailyMealTypes,
        flexDayDates: flexDays,
        totalFoodLogCount: foodCount,
        totalWaterGlasses: totalWaterGlasses,
        customFoodCount: customFoodCount,
        favoriteFoodCount: favoriteFoodCount,
        recentOffProductsCount: recentOffCount,
        sopaipillaCount: sopaipillaCount,
        weightLogCount: weightLogs.length,
        calorieGoal: profile.dailyCalorieGoal,
        waterGoal: profile.dailyWaterGoalGlasses,
        proteinGoalGrams: profile.proteinGramsGoal,
        weightSummary: weightSummary,
        today: todayOverride ?? DateTime.now(),
      );

      _weightLogs = weightLogs;
      _weightSummary = weightSummary;
      _gamification = gamification;
    } catch (e) {
      _errorMessage = 'No se pudo cargar tu progreso: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registra un peso y devuelve `true` si cambió >= 1 kg respecto al perfil
  /// para ofrecer recalcular la meta diaria de calorías.
  Future<bool> addWeightLog({
    required double weightKg,
    required DateTime date,
    String? note,
    required UserProfile profile,
    DateTime? todayOverride,
  }) async {
    final now = DateTime.now();
    final trimmedNote = note?.trim();
    final log = WeightLog(
      id: _uuid.v4(),
      loggedAt: date,
      weightKg: weightKg,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      updatedAt: now,
      syncPending: true,
    );

    await _repository.saveWeightLog(log);
    await loadProgress(profile, todayOverride: todayOverride);

    return (weightKg - profile.weightKg).abs() >= 1.0;
  }

  Future<void> deleteWeightLog(
    String id,
    UserProfile profile, {
    DateTime? todayOverride,
  }) async {
    await _repository.deleteWeightLog(id);
    await loadProgress(profile, todayOverride: todayOverride);
  }

  /// Marca o desmarca un día como "día flexible" (máximo 1 por semana calendario).
  /// Devuelve un mensaje de error si ya existe otro día flexible en esa semana.
  Future<String?> toggleFlexDay(
    DateTime date,
    UserProfile profile, {
    DateTime? todayOverride,
  }) async {
    final key = formatDateKey(date);
    final existing = await _repository.getFlexDays();

    if (existing.contains(key)) {
      await _repository.setFlexDay(key, false);
      await loadProgress(profile, todayOverride: todayOverride);
      return null;
    }

    final targetWeek = ProgressCalculator.weekKey(date);
    final alreadyUsed = existing.any((otherKey) {
      final parsed = DateTime.tryParse(otherKey);
      if (parsed == null) return false;
      return ProgressCalculator.weekKey(parsed) == targetWeek;
    });

    if (alreadyUsed) {
      return 'Ya usaste tu día flexible esta semana. Disponible de nuevo el próximo lunes.';
    }

    await _repository.setFlexDay(key, true);
    await loadProgress(profile, todayOverride: todayOverride);
    return null;
  }
}
