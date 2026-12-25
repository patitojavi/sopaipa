import '../models/user_profile.dart';

class CalorieCalculationResult {
  const CalorieCalculationResult({
    required this.bmr,
    required this.tdee,
    required this.rawTargetCalories,
    required this.targetCalories,
    required this.safetyFloorApplied,
    required this.minSafeCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  /// Tasa Metabólica Basal (TMB) en kcal.
  final double bmr;

  /// Gasto Energético Total Diario (TDEE) en kcal.
  final double tdee;

  /// Meta antes de aplicar el piso mínimo saludable.
  final int rawTargetCalories;

  /// Meta diaria final recomendada respetando el piso mínimo saludable.
  final int targetCalories;

  /// Indica si se activó el límite mínimo saludable (1200 mujeres / 1500 hombres).
  final bool safetyFloorApplied;

  /// Piso mínimo aplicado según sexo biológico.
  final int minSafeCalories;

  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
}

class CalorieCalculator {
  const CalorieCalculator._();

  /// Calcula TMB según la ecuación de Mifflin-St Jeor:
  /// - Hombre: (10 × peso_kg) + (6.25 × altura_cm) − (5 × edad) + 5
  /// - Mujer:  (10 × peso_kg) + (6.25 × altura_cm) − (5 × edad) − 161
  static double calculateBmr({
    required BiologicalSex sex,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
    return sex == BiologicalSex.male ? base + 5 : base - 161;
  }

  /// Calcula el TDEE multiplicando la TMB por el factor de actividad.
  static double calculateTdee({
    required double bmr,
    required ActivityLevel activityLevel,
  }) {
    return bmr * activityLevel.factor;
  }

  /// Calcula TMB, TDEE, meta diaria con piso de seguridad y distribución de macros.
  static CalorieCalculationResult calculate({
    required BiologicalSex sex,
    required double weightKg,
    required double heightCm,
    required int age,
    required ActivityLevel activityLevel,
    required GoalPace goalPace,
    int proteinPct = 30,
    int carbsPct = 40,
    int fatPct = 30,
  }) {
    final bmr = calculateBmr(
      sex: sex,
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
    );
    final tdee = calculateTdee(
      bmr: bmr,
      activityLevel: activityLevel,
    );

    final rawTarget = (tdee - goalPace.dailyDeficit).round();
    final minSafe = sex.minSafeCalories;
    final safetyApplied = rawTarget < minSafe;
    final finalCalories = safetyApplied ? minSafe : rawTarget;

    final proteinGrams = ((finalCalories * (proteinPct / 100)) / 4).round();
    final carbsGrams = ((finalCalories * (carbsPct / 100)) / 4).round();
    final fatGrams = ((finalCalories * (fatPct / 100)) / 9).round();

    return CalorieCalculationResult(
      bmr: bmr,
      tdee: tdee,
      rawTargetCalories: rawTarget,
      targetCalories: finalCalories,
      safetyFloorApplied: safetyApplied,
      minSafeCalories: minSafe,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
    );
  }
}
