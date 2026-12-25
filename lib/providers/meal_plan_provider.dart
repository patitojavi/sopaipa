import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/meal_plan_models.dart';
import '../models/user_profile.dart';
import '../repositories/meal_plan_repository.dart';
import '../services/meal_plan_generator.dart';

class MealPlanProvider extends ChangeNotifier {
  MealPlanProvider({MealPlanRepository? repository})
      : _repository = repository ?? MealPlanRepository();

  final MealPlanRepository _repository;
  static const _uuid = Uuid();

  List<MealPlan> _plans = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  int _recommendedSeed = 0;

  List<MealPlan> get plans => _plans;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  MealPlan? get recommendedPlan {
    for (final p in _plans) {
      if (p.isRecommended) return p;
    }
    return null;
  }

  List<MealPlan> get savedPlans =>
      _plans.where((p) => !p.isRecommended).toList();

  MealPlan? get activePlan {
    for (final p in _plans) {
      if (p.isActive) return p;
    }
    return _plans.isEmpty ? null : _plans.first;
  }

  Future<void> loadPlans(UserProfile profile) async {
    _isLoading = true;
    notifyListeners();

    try {
      _plans = await _repository.getAllPlans();
      if (recommendedPlan == null) {
        final generated = MealPlanGenerator.generateWeeklyPlan(
          profile: profile,
          seed: _recommendedSeed,
          isRecommended: true,
          isActive: _plans.isEmpty || activePlan == null,
        );
        await _repository.savePlan(generated);
        _plans = await _repository.getAllPlans();
      } else if (activePlan == null && _plans.isNotEmpty) {
        await _repository.setActivePlan(_plans.first.id);
        _plans = await _repository.getAllPlans();
      }
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MealPlan> regenerateRecommendedPlan(UserProfile profile) async {
    _recommendedSeed += 1;
    final currentRec = recommendedPlan;
    final shouldBeActive = currentRec == null || currentRec.isActive;
    final planId = currentRec?.id ?? _uuid.v4();

    final generated = MealPlanGenerator.generateWeeklyPlan(
      profile: profile,
      seed: _recommendedSeed,
      planId: planId,
      name: currentRec?.name ?? 'Menú recomendado',
      isRecommended: true,
      isActive: shouldBeActive,
    );

    await _repository.savePlan(generated);
    _plans = await _repository.getAllPlans();
    notifyListeners();
    return generated;
  }

  Future<MealPlan> duplicateAsSavedPlan({
    required MealPlan source,
    required String newName,
    bool activate = true,
  }) async {
    final now = DateTime.now();
    final newId = _uuid.v4();
    final clonedItems = source.items
        .map(
          (item) => item.copyWith(
            id: _uuid.v4(),
            planId: newId,
          ),
        )
        .toList();

    final saved = MealPlan(
      id: newId,
      name: newName.trim().isEmpty ? 'Menú guardado' : newName.trim(),
      isRecommended: false,
      isActive: activate,
      targetCaloriesSnapshot: source.targetCaloriesSnapshot,
      proteinGoalSnapshot: source.proteinGoalSnapshot,
      carbsGoalSnapshot: source.carbsGoalSnapshot,
      fatGoalSnapshot: source.fatGoalSnapshot,
      createdAt: now,
      updatedAt: now,
      syncPending: true,
      items: clonedItems,
    );

    await _repository.savePlan(saved);
    _plans = await _repository.getAllPlans();
    notifyListeners();
    return saved;
  }

  Future<MealPlan> createEmptySavedPlan({
    required String name,
    required UserProfile profile,
    bool activate = true,
  }) async {
    final now = DateTime.now();
    final plan = MealPlan(
      id: _uuid.v4(),
      name: name.trim().isEmpty ? 'Mi menú' : name.trim(),
      isRecommended: false,
      isActive: activate,
      targetCaloriesSnapshot: profile.dailyCalorieGoal,
      proteinGoalSnapshot: profile.proteinGramsGoal,
      carbsGoalSnapshot: profile.carbsGramsGoal,
      fatGoalSnapshot: profile.fatGramsGoal,
      createdAt: now,
      updatedAt: now,
      syncPending: true,
      items: const [],
    );

    await _repository.savePlan(plan);
    _plans = await _repository.getAllPlans();
    notifyListeners();
    return plan;
  }

  Future<void> renamePlan(String planId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final existing = _plans.cast<MealPlan?>().firstWhere(
          (p) => p?.id == planId,
          orElse: () => null,
        );
    if (existing == null) return;
    final updated = existing.copyWith(
      name: trimmed,
      updatedAt: DateTime.now(),
      syncPending: true,
    );
    await _repository.savePlan(updated);
    _plans = await _repository.getAllPlans();
    notifyListeners();
  }

  Future<void> selectActivePlan(String planId) async {
    await _repository.setActivePlan(planId);
    _plans = await _repository.getAllPlans();
    notifyListeners();
  }

  Future<void> deleteSavedPlan(String planId) async {
    final target = _plans.cast<MealPlan?>().firstWhere(
          (p) => p?.id == planId,
          orElse: () => null,
        );
    if (target == null || target.isRecommended) return;

    final wasActive = target.isActive;
    await _repository.deletePlan(planId);
    _plans = await _repository.getAllPlans();

    if (wasActive && _plans.isNotEmpty) {
      final fallback = recommendedPlan ?? _plans.first;
      await _repository.setActivePlan(fallback.id);
      _plans = await _repository.getAllPlans();
    }
    notifyListeners();
  }

  Future<void> addOrUpdateItem(MealPlanItem item) async {
    await _repository.upsertItem(item);
    _plans = await _repository.getAllPlans();
    notifyListeners();
  }

  Future<void> removeItem(String planId, String itemId) async {
    await _repository.deleteItem(planId, itemId);
    _plans = await _repository.getAllPlans();
    notifyListeners();
  }
}
