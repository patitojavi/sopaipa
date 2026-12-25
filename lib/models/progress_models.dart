enum GoalDirection {
  lose(label: 'Bajar peso'),
  maintain(label: 'Mantener peso'),
  gain(label: 'Subir peso');

  const GoalDirection({required this.label});

  final String label;
}

class WeightLog {
  const WeightLog({
    required this.id,
    required this.loggedAt,
    required this.weightKg,
    this.note,
    required this.updatedAt,
    this.syncPending = true,
  });

  final String id;
  final DateTime loggedAt;
  final double weightKg;
  final String? note;
  final DateTime updatedAt;
  final bool syncPending;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'logged_at': loggedAt.toUtc().toIso8601String(),
      'weight_kg': weightKg,
      'note': note,
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory WeightLog.fromMap(Map<String, Object?> map) {
    return WeightLog(
      id: map['id'] as String,
      loggedAt: DateTime.parse(map['logged_at'] as String).toLocal(),
      weightKg: (map['weight_kg'] as num).toDouble(),
      note: map['note'] as String?,
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}

class WeightTrendPoint {
  const WeightTrendPoint({
    required this.date,
    required this.weightKg,
    required this.movingAverage7d,
  });

  final DateTime date;
  final double weightKg;
  final double movingAverage7d;
}

class WeightSummary {
  const WeightSummary({
    required this.goalDirection,
    required this.initialWeightKg,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.currentTrendKg,
    required this.changeFromInitialKg,
    required this.changeLast7DaysKg,
    required this.progressRatio,
    required this.estimatedWeeksRemaining,
    required this.points,
  });

  final GoalDirection goalDirection;
  final double initialWeightKg;
  final double currentWeightKg;
  final double targetWeightKg;
  final double currentTrendKg;
  final double changeFromInitialKg;
  final double? changeLast7DaysKg;
  /// Progreso hacia el peso objetivo entre 0.0 y 1.0 (basado en la tendencia).
  final double progressRatio;
  /// Semanas estimadas restantes según el ritmo actual (null si no hay datos suficientes o no avanza).
  final double? estimatedWeeksRemaining;
  final List<WeightTrendPoint> points;
}

enum BadgeCategory {
  constancy(label: 'Constancia'),
  nutrition(label: 'Nutrición'),
  hydration(label: 'Agua'),
  kitchen(label: 'Cocina'),
  tracking(label: 'Registro'),
  weight(label: 'Peso');

  const BadgeCategory({required this.label});

  final String label;
}

class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.unlocked,
    this.progressRatio = 0.0,
    this.progressText,
    this.isSecret = false,
    this.counterValue,
  });

  final String id;
  final String title;
  final String description;
  final BadgeCategory category;
  final bool unlocked;
  final double progressRatio;
  final String? progressText;
  final bool isSecret;
  final int? counterValue;
}

class SopaipillaUnlockEvent {
  const SopaipillaUnlockEvent({
    required this.previousCount,
    required this.addedCount,
    required this.newTotal,
  });

  final int previousCount;
  final int addedCount;
  final int newTotal;

  bool get isFirstUnlock => previousCount == 0 && newTotal > 0;
}

class GamificationSummary {
  const GamificationSummary({
    required this.loggingStreak,
    required this.goalStreak,
    required this.waterStreak,
    required this.totalXp,
    required this.level,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.flexDayUsedThisWeek,
    required this.flexDayDates,
    required this.badges,
    this.sopaipillaCount = 0,
  });

  final int loggingStreak;
  final int goalStreak;
  final int waterStreak;
  final int totalXp;
  final int level;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final bool flexDayUsedThisWeek;
  final Set<String> flexDayDates;
  final List<AchievementBadge> badges;
  final int sopaipillaCount;

  int get unlockedCount => badges.where((b) => b.unlocked).length;
}
