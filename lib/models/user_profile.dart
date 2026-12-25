enum BiologicalSex {
  male(label: 'Hombre', minSafeCalories: 1500),
  female(label: 'Mujer', minSafeCalories: 1200);

  const BiologicalSex({
    required this.label,
    required this.minSafeCalories,
  });

  final String label;
  final int minSafeCalories;

  static BiologicalSex fromName(String value) {
    return BiologicalSex.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BiologicalSex.male,
    );
  }
}

enum ActivityLevel {
  sedentary(
    label: 'Sedentario',
    description: 'Poco o nada de ejercicio',
    factor: 1.2,
  ),
  light(
    label: 'Ligero',
    description: 'Ejercicio 1–3 días por semana',
    factor: 1.375,
  ),
  moderate(
    label: 'Moderado',
    description: 'Ejercicio 3–5 días por semana',
    factor: 1.55,
  ),
  active(
    label: 'Activo',
    description: 'Ejercicio 6–7 días por semana',
    factor: 1.725,
  ),
  veryActive(
    label: 'Muy activo',
    description: 'Entrenamiento intenso diario',
    factor: 1.9,
  );

  const ActivityLevel({
    required this.label,
    required this.description,
    required this.factor,
  });

  final String label;
  final String description;
  final double factor;

  static ActivityLevel fromName(String value) {
    return ActivityLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ActivityLevel.light,
    );
  }
}

enum GoalPace {
  gentle(
    label: 'Bajar suave',
    description: '~0.25 kg/semana (−275 kcal)',
    dailyDeficit: 275,
    weeklyRateKg: -0.25,
  ),
  recommended(
    label: 'Bajar recomendado',
    description: '~0.5 kg/semana (−500 kcal)',
    dailyDeficit: 500,
    weeklyRateKg: -0.5,
  ),
  intense(
    label: 'Bajar intenso',
    description: '~0.75 kg/semana (−750 kcal)',
    dailyDeficit: 750,
    weeklyRateKg: -0.75,
  ),
  maintain(
    label: 'Mantener peso',
    description: 'Equilibrio calórico (0 kcal)',
    dailyDeficit: 0,
    weeklyRateKg: 0.0,
  ),
  gainGentle(
    label: 'Subir suave',
    description: '~0.25 kg/semana (+250 kcal)',
    dailyDeficit: -250,
    weeklyRateKg: 0.25,
  ),
  gainRecommended(
    label: 'Subir moderado',
    description: '~0.5 kg/semana (+500 kcal)',
    dailyDeficit: -500,
    weeklyRateKg: 0.5,
  );

  const GoalPace({
    required this.label,
    required this.description,
    required this.dailyDeficit,
    required this.weeklyRateKg,
  });

  final String label;
  final String description;
  /// Positivo para déficit (bajar), 0 para mantener, negativo para superávit (subir).
  final int dailyDeficit;
  final double weeklyRateKg;

  static GoalPace fromName(String value) {
    return GoalPace.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GoalPace.recommended,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.sex,
    required this.age,
    required this.weightKg,
    required this.targetWeightKg,
    required this.heightCm,
    required this.activityLevel,
    required this.goalPace,
    required this.dailyCalorieGoal,
    this.proteinPct = 30,
    this.carbsPct = 40,
    this.fatPct = 30,
    this.dailyWaterGoalGlasses = 8,
    this.retentionDays,
    required this.createdAt,
    required this.updatedAt,
    this.syncPending = true,
  });

  final String id;
  final String name;
  final BiologicalSex sex;
  final int age;
  final double weightKg;
  final double targetWeightKg;
  final double heightCm;
  final ActivityLevel activityLevel;
  final GoalPace goalPace;
  final int dailyCalorieGoal;
  final int proteinPct;
  final int carbsPct;
  final int fatPct;
  final int dailyWaterGoalGlasses;
  /// `null` significa "Nunca borrar"; valores típicos: 90, 180, 365.
  final int? retentionDays;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool syncPending;

  int get proteinGramsGoal => ((dailyCalorieGoal * (proteinPct / 100)) / 4).round();
  int get carbsGramsGoal => ((dailyCalorieGoal * (carbsPct / 100)) / 4).round();
  int get fatGramsGoal => ((dailyCalorieGoal * (fatPct / 100)) / 9).round();

  UserProfile copyWith({
    String? id,
    String? name,
    BiologicalSex? sex,
    int? age,
    double? weightKg,
    double? targetWeightKg,
    double? heightCm,
    ActivityLevel? activityLevel,
    GoalPace? goalPace,
    int? dailyCalorieGoal,
    int? proteinPct,
    int? carbsPct,
    int? fatPct,
    int? dailyWaterGoalGlasses,
    int? retentionDays,
    bool clearRetentionDays = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? syncPending,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      heightCm: heightCm ?? this.heightCm,
      activityLevel: activityLevel ?? this.activityLevel,
      goalPace: goalPace ?? this.goalPace,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      proteinPct: proteinPct ?? this.proteinPct,
      carbsPct: carbsPct ?? this.carbsPct,
      fatPct: fatPct ?? this.fatPct,
      dailyWaterGoalGlasses: dailyWaterGoalGlasses ?? this.dailyWaterGoalGlasses,
      retentionDays: clearRetentionDays ? null : (retentionDays ?? this.retentionDays),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncPending: syncPending ?? this.syncPending,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'sex': sex.name,
      'age': age,
      'weight_kg': weightKg,
      'target_weight_kg': targetWeightKg,
      'height_cm': heightCm,
      'activity_level': activityLevel.name,
      'goal_pace': goalPace.name,
      'daily_calorie_goal': dailyCalorieGoal,
      'protein_pct': proteinPct,
      'carbs_pct': carbsPct,
      'fat_pct': fatPct,
      'daily_water_goal_glasses': dailyWaterGoalGlasses,
      'retention_days': retentionDays,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'sync_pending': syncPending ? 1 : 0,
    };
  }

  factory UserProfile.fromMap(Map<String, Object?> map) {
    return UserProfile(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      sex: BiologicalSex.fromName(map['sex'] as String),
      age: (map['age'] as num).toInt(),
      weightKg: (map['weight_kg'] as num).toDouble(),
      targetWeightKg: (map['target_weight_kg'] as num).toDouble(),
      heightCm: (map['height_cm'] as num).toDouble(),
      activityLevel: ActivityLevel.fromName(map['activity_level'] as String),
      goalPace: GoalPace.fromName(map['goal_pace'] as String),
      dailyCalorieGoal: (map['daily_calorie_goal'] as num).toInt(),
      proteinPct: (map['protein_pct'] as num?)?.toInt() ?? 30,
      carbsPct: (map['carbs_pct'] as num?)?.toInt() ?? 40,
      fatPct: (map['fat_pct'] as num?)?.toInt() ?? 30,
      dailyWaterGoalGlasses: (map['daily_water_goal_glasses'] as num?)?.toInt() ?? 8,
      retentionDays: (map['retention_days'] as num?)?.toInt(),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      syncPending: ((map['sync_pending'] as num?)?.toInt() ?? 1) == 1,
    );
  }
}
