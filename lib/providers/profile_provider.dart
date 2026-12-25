import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/backup_models.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../services/backup_maintenance_service.dart';
import '../services/calorie_calculator.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    ProfileRepository? repository,
    BackupMaintenanceService? maintenanceService,
  })  : _repository = repository ?? ProfileRepository(),
        _maintenanceService =
            maintenanceService ?? BackupMaintenanceService(
              databaseOverride: repository?.databaseOverride,
            );

  final ProfileRepository _repository;
  final BackupMaintenanceService _maintenanceService;
  static const _uuid = Uuid();

  UserProfile? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get hasProfile => _profile != null;
  String? get errorMessage => _errorMessage;
  BackupMaintenanceService get maintenanceService => _maintenanceService;

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.getProfile();
      if (_profile != null && _profile!.retentionDays != null) {
        await _maintenanceService.runCompaction(
          retentionDays: _profile!.retentionDays,
          currentCalorieGoal: _profile!.dailyCalorieGoal,
        );
      }
    } catch (e) {
      _errorMessage = 'No se pudo cargar tu perfil: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createOrUpdateProfile({
    required String name,
    required BiologicalSex sex,
    required int age,
    DateTime? birthDate,
    bool clearBirthDate = false,
    required double weightKg,
    required double targetWeightKg,
    required double heightCm,
    required ActivityLevel activityLevel,
    required GoalPace goalPace,
    required int proteinPct,
    required int carbsPct,
    required int fatPct,
    int? customCalorieGoal,
  }) async {
    final now = DateTime.now();
    final effectiveBirthDate =
        clearBirthDate ? null : (birthDate ?? _profile?.birthDate);
    final normalizedBirthDate = effectiveBirthDate == null
        ? null
        : DateTime(
            effectiveBirthDate.year,
            effectiveBirthDate.month,
            effectiveBirthDate.day,
          );

    var effectiveAge = age;
    if (normalizedBirthDate != null) {
      effectiveAge = now.year - normalizedBirthDate.year;
      final hasHadBirthday = now.month > normalizedBirthDate.month ||
          (now.month == normalizedBirthDate.month &&
              now.day >= normalizedBirthDate.day);
      if (!hasHadBirthday) {
        effectiveAge -= 1;
      }
      if (effectiveAge < 0) effectiveAge = 0;
    }

    final calc = CalorieCalculator.calculate(
      sex: sex,
      weightKg: weightKg,
      heightCm: heightCm,
      age: effectiveAge,
      activityLevel: activityLevel,
      goalPace: goalPace,
      proteinPct: proteinPct,
      carbsPct: carbsPct,
      fatPct: fatPct,
    );

    final isNew = _profile == null;

    final nextProfile = UserProfile(
      id: _profile?.id ?? _uuid.v4(),
      name: name.trim(),
      sex: sex,
      age: effectiveAge,
      birthDate: normalizedBirthDate,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      heightCm: heightCm,
      activityLevel: activityLevel,
      goalPace: goalPace,
      dailyCalorieGoal: customCalorieGoal ?? calc.targetCalories,
      proteinPct: proteinPct,
      carbsPct: carbsPct,
      fatPct: fatPct,
      dailyWaterGoalGlasses: _profile?.dailyWaterGoalGlasses ?? 8,
      retentionDays: _profile?.retentionDays,
      createdAt: _profile?.createdAt ?? now,
      updatedAt: now,
      syncPending: true,
    );

    _profile = await _repository.saveProfile(
      nextProfile,
      recordInitialWeight: isNew,
    );
    notifyListeners();
  }

  Future<CompactionResult> updatePreferences({
    int? retentionDays,
    bool clearRetentionDays = false,
    int? dailyWaterGoalGlasses,
    DateTime? nowOverride,
  }) async {
    final current = _profile;
    if (current == null) {
      return const CompactionResult(compactedDays: 0, deletedFoodLogs: 0);
    }

    final updated = current.copyWith(
      retentionDays: retentionDays,
      clearRetentionDays: clearRetentionDays,
      dailyWaterGoalGlasses: dailyWaterGoalGlasses,
      updatedAt: DateTime.now(),
      syncPending: true,
    );

    _profile = await _repository.saveProfile(updated);
    CompactionResult result =
        const CompactionResult(compactedDays: 0, deletedFoodLogs: 0);
    if (_profile!.retentionDays != null) {
      result = await _maintenanceService.runCompaction(
        retentionDays: _profile!.retentionDays,
        currentCalorieGoal: _profile!.dailyCalorieGoal,
        nowOverride: nowOverride,
      );
    }
    notifyListeners();
    return result;
  }

  /// Sincroniza el peso actual del perfil conservando la meta diaria vigente.
  Future<void> syncCurrentWeight(double weightKg) async {
    final current = _profile;
    if (current == null || (current.weightKg - weightKg).abs() < 0.05) return;
    _profile = await _repository.saveProfile(
      current.copyWith(
        weightKg: weightKg,
        updatedAt: DateTime.now(),
        syncPending: true,
      ),
    );
    notifyListeners();
  }
}
