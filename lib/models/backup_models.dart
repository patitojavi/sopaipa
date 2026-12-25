class CompactedDaySummary {
  const CompactedDaySummary({
    required this.dateKey,
    required this.totalCalories,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
    required this.foodEntriesCount,
    required this.distinctMealsCount,
    required this.calorieGoalSnapshot,
    required this.goalMet,
    required this.updatedAt,
    this.syncPending = true,
  });

  final String dateKey;
  final int totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final int foodEntriesCount;
  final int distinctMealsCount;
  final int calorieGoalSnapshot;
  final bool goalMet;
  final DateTime updatedAt;
  final bool syncPending;

  Map<String, Object?> toMap() {
    return {
      'date_key': dateKey,
      'total_calories': totalCalories,
      'total_protein': totalProtein,
      'total_carbs': totalCarbs,
      'total_fat': totalFat,
      'food_entries_count': foodEntriesCount,
      'distinct_meals_count': distinctMealsCount,
      'calorie_goal_snapshot': calorieGoalSnapshot,
      'goal_met': goalMet ? 1 : 0,
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory CompactedDaySummary.fromMap(Map<String, Object?> map) {
    return CompactedDaySummary(
      dateKey: map['date_key'] as String,
      totalCalories: (map['total_calories'] as num).toInt(),
      totalProtein: (map['total_protein'] as num?)?.toDouble() ?? 0,
      totalCarbs: (map['total_carbs'] as num?)?.toDouble() ?? 0,
      totalFat: (map['total_fat'] as num?)?.toDouble() ?? 0,
      foodEntriesCount: (map['food_entries_count'] as num?)?.toInt() ?? 0,
      distinctMealsCount: (map['distinct_meals_count'] as num?)?.toInt() ?? 0,
      calorieGoalSnapshot:
          (map['calorie_goal_snapshot'] as num?)?.toInt() ?? 2000,
      goalMet: ((map['goal_met'] as num?)?.toInt() ?? 0) == 1,
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}

enum RetentionOption {
  days90(days: 90, label: '90 días', subtitle: 'Compacta registros de más de 3 meses'),
  days180(days: 180, label: '180 días', subtitle: 'Compacta registros de más de 6 meses'),
  days365(days: 365, label: '1 año', subtitle: 'Conserva detalle completo por 365 días'),
  never(days: null, label: 'Nunca borrar', subtitle: 'Conserva siempre el detalle comida por comida');

  const RetentionOption({
    required this.days,
    required this.label,
    required this.subtitle,
  });

  final int? days;
  final String label;
  final String subtitle;

  static RetentionOption fromDays(int? days) {
    for (final opt in RetentionOption.values) {
      if (opt.days == days) return opt;
    }
    return RetentionOption.never;
  }
}

class StorageStats {
  const StorageStats({
    required this.foodLogsCount,
    required this.compactedDaysCount,
    required this.customFoodsCount,
    required this.weightLogsCount,
    required this.waterLogsCount,
    required this.recentOffCount,
    required this.databaseBytes,
  });

  final int foodLogsCount;
  final int compactedDaysCount;
  final int customFoodsCount;
  final int weightLogsCount;
  final int waterLogsCount;
  final int recentOffCount;
  final int databaseBytes;

  String get formattedSize {
    if (databaseBytes < 1024) return '$databaseBytes B';
    final kb = databaseBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }
}

class CompactionResult {
  const CompactionResult({
    required this.compactedDays,
    required this.deletedFoodLogs,
  });

  final int compactedDays;
  final int deletedFoodLogs;
}

class SavedBackupFile {
  const SavedBackupFile({
    required this.path,
    required this.fileName,
    required this.modifiedAt,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final DateTime modifiedAt;
  final int sizeBytes;
}

class BackupImportResult {
  const BackupImportResult({
    required this.hasProfile,
    required this.foodLogsRestored,
    required this.compactedDaysRestored,
    required this.customFoodsRestored,
    required this.weightLogsRestored,
    required this.waterDaysRestored,
  });

  final bool hasProfile;
  final int foodLogsRestored;
  final int compactedDaysRestored;
  final int customFoodsRestored;
  final int weightLogsRestored;
  final int waterDaysRestored;
}
