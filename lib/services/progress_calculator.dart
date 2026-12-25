import '../models/food_models.dart';
import '../models/progress_models.dart';

class ProgressCalculator {
  const ProgressCalculator._();

  static const int xpPerFoodLog = 10;
  static const int xpPerWaterGlass = 2;
  static const int xpPerWeightLog = 25;
  static const int xpPerGoalDay = 50;
  static const int xpPerWaterGoalDay = 20;
  static const int xpPerCustomFood = 15;
  static const int xpPerLevel = 200;

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Devuelve el lunes de la semana calendario de [date] para agrupar semanas.
  static String weekKey(DateTime date) {
    final day = _dayOnly(date);
    final monday = day.subtract(Duration(days: day.weekday - 1));
    return formatDateKey(monday);
  }

  static bool isInHealthyRange(int consumedCalories, int goalCalories) {
    if (goalCalories <= 0) return false;
    final ratio = consumedCalories / goalCalories;
    return ratio >= 0.85 && ratio <= 1.05;
  }

  static GoalDirection resolveGoalDirection({
    required double initialWeightKg,
    required double targetWeightKg,
  }) {
    final delta = targetWeightKg - initialWeightKg;
    if (delta < -0.5) return GoalDirection.lose;
    if (delta > 0.5) return GoalDirection.gain;
    return GoalDirection.maintain;
  }

  static double _ratio(num current, num target) {
    if (target <= 0) return 0;
    return (current / target).clamp(0.0, 1.0).toDouble();
  }

  static WeightSummary calculateWeightSummary({
    required List<WeightLog> logs,
    required double targetWeightKg,
    required double fallbackInitialWeightKg,
  }) {
    if (logs.isEmpty) {
      return WeightSummary(
        goalDirection: resolveGoalDirection(
          initialWeightKg: fallbackInitialWeightKg,
          targetWeightKg: targetWeightKg,
        ),
        initialWeightKg: fallbackInitialWeightKg,
        currentWeightKg: fallbackInitialWeightKg,
        targetWeightKg: targetWeightKg,
        currentTrendKg: fallbackInitialWeightKg,
        changeFromInitialKg: 0,
        changeLast7DaysKg: null,
        progressRatio: 0,
        estimatedWeeksRemaining: null,
        points: const [],
      );
    }

    final sorted = [...logs]..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));

    // Consolidar múltiples pesajes del mismo día calendario (conservando el último del día)
    // para no sesgar la media móvil de 7 días ni duplicar etiquetas en el gráfico.
    final dailyLogs = <WeightLog>[];
    for (final log in sorted) {
      final day = _dayOnly(log.loggedAt);
      if (dailyLogs.isNotEmpty && _dayOnly(dailyLogs.last.loggedAt) == day) {
        dailyLogs[dailyLogs.length - 1] = log;
      } else {
        dailyLogs.add(log);
      }
    }

    final points = <WeightTrendPoint>[];

    for (var i = 0; i < dailyLogs.length; i++) {
      final current = dailyLogs[i];
      final currentDay = _dayOnly(current.loggedAt);
      final windowStart = currentDay.subtract(const Duration(days: 6));

      double sum = 0;
      int count = 0;
      for (var j = 0; j <= i; j++) {
        final d = _dayOnly(dailyLogs[j].loggedAt);
        if (!d.isBefore(windowStart) && !d.isAfter(currentDay)) {
          sum += dailyLogs[j].weightKg;
          count++;
        }
      }
      final ma = count > 0 ? sum / count : current.weightKg;
      points.add(
        WeightTrendPoint(
          date: currentDay,
          weightKg: current.weightKg,
          movingAverage7d: ma,
        ),
      );
    }

    final initial = dailyLogs.first.weightKg;
    final latest = dailyLogs.last.weightKg;
    final latestTrend = points.last.movingAverage7d;
    final changeFromInitial = latestTrend - initial;
    final direction = resolveGoalDirection(
      initialWeightKg: initial,
      targetWeightKg: targetWeightKg,
    );

    // Cambio respecto a hace ~7 días (si hay registro previo al menos 5 días antes).
    double? changeLast7;
    final latestDay = _dayOnly(dailyLogs.last.loggedAt);
    final weekAgoCutoff = latestDay.subtract(const Duration(days: 6));
    WeightTrendPoint? refPoint;
    for (final pt in points) {
      if (!pt.date.isAfter(weekAgoCutoff)) {
        refPoint = pt;
      }
    }
    if (refPoint != null) {
      changeLast7 = latestTrend - refPoint.movingAverage7d;
    } else if (points.length >= 2 &&
        latestDay.difference(points.first.date).inDays >= 2) {
      changeLast7 = latestTrend - points.first.movingAverage7d;
    }

    // Progreso hacia el objetivo (soporta bajar, subir y mantener).
    final totalNeeded = targetWeightKg - initial;
    double progressRatio = 0;
    if (direction == GoalDirection.maintain) {
      progressRatio = (latestTrend - targetWeightKg).abs() <= 0.5 ? 1.0 : 0.4;
    } else if (totalNeeded.abs() < 0.05) {
      progressRatio = 1.0;
    } else {
      final achieved = latestTrend - initial;
      progressRatio = (achieved / totalNeeded).clamp(0.0, 1.0);
    }

    // Estimación de semanas restantes al ritmo semanal actual.
    double? estimatedWeeks;
    final remainingToGoal = targetWeightKg - latestTrend;
    if (direction == GoalDirection.maintain) {
      estimatedWeeks = null;
    } else if (remainingToGoal.abs() < 0.1) {
      estimatedWeeks = 0;
    } else {
      final totalDays = latestDay.difference(points.first.date).inDays;
      if (totalDays >= 7 && (latestTrend - initial).abs() >= 0.1) {
        final ratePerWeek = (latestTrend - initial) / (totalDays / 7.0);
        if ((remainingToGoal < 0 && ratePerWeek < -0.05) ||
            (remainingToGoal > 0 && ratePerWeek > 0.05)) {
          estimatedWeeks = (remainingToGoal / ratePerWeek).abs();
        }
      }
    }

    return WeightSummary(
      goalDirection: direction,
      initialWeightKg: initial,
      currentWeightKg: latest,
      targetWeightKg: targetWeightKg,
      currentTrendKg: latestTrend,
      changeFromInitialKg: changeFromInitial,
      changeLast7DaysKg: changeLast7,
      progressRatio: progressRatio,
      estimatedWeeksRemaining: estimatedWeeks,
      points: points,
    );
  }

  static int _computeStreak({
    required DateTime today,
    required bool Function(String dateKey) predicate,
    bool allowTodayPending = true,
  }) {
    var cursor = _dayOnly(today);
    final todayKey = formatDateKey(cursor);

    if (allowTodayPending && !predicate(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while (predicate(formatDateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
      if (streak > 3650) break;
    }
    return streak;
  }

  static int _computeLongestStreak({
    required Iterable<String> candidateDateKeys,
    required bool Function(String dateKey) predicate,
  }) {
    final validDays = <DateTime>[];
    for (final key in candidateDateKeys.toSet()) {
      if (!predicate(key)) continue;
      final parsed = DateTime.tryParse(key);
      if (parsed != null) {
        validDays.add(_dayOnly(parsed));
      }
    }
    if (validDays.isEmpty) return 0;
    validDays.sort();

    var best = 1;
    var current = 1;
    for (var i = 1; i < validDays.length; i++) {
      final diff = validDays[i].difference(validDays[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

  static GamificationSummary calculateGamification({
    required Map<String, int> dailyCaloriesByDate,
    required Map<String, int> dailyWaterByDate,
    required Set<String> flexDayDates,
    required int totalFoodLogCount,
    required int totalWaterGlasses,
    required int customFoodCount,
    required int weightLogCount,
    required int calorieGoal,
    required int waterGoal,
    required WeightSummary weightSummary,
    required DateTime today,
    Map<String, double> dailyProteinByDate = const {},
    Map<String, int> dailyMealTypeCounts = const {},
    int proteinGoalGrams = 0,
    int favoriteFoodCount = 0,
    int recentOffProductsCount = 0,
    int sopaipillaCount = 0,
  }) {
    final safeWaterGoal = waterGoal <= 0 ? 8 : waterGoal;

    final loggingStreak = _computeStreak(
      today: today,
      predicate: (key) => (dailyCaloriesByDate[key] ?? 0) > 0,
    );

    final goalStreak = _computeStreak(
      today: today,
      predicate: (key) {
        if (flexDayDates.contains(key)) return true;
        final cals = dailyCaloriesByDate[key] ?? 0;
        return isInHealthyRange(cals, calorieGoal);
      },
    );

    final waterStreak = _computeStreak(
      today: today,
      predicate: (key) => (dailyWaterByDate[key] ?? 0) >= safeWaterGoal,
    );

    final longestLoggingStreak = _computeLongestStreak(
      candidateDateKeys: dailyCaloriesByDate.keys,
      predicate: (key) => (dailyCaloriesByDate[key] ?? 0) > 0,
    );

    final longestGoalStreak = _computeLongestStreak(
      candidateDateKeys: {...dailyCaloriesByDate.keys, ...flexDayDates},
      predicate: (key) {
        if (flexDayDates.contains(key)) return true;
        final cals = dailyCaloriesByDate[key] ?? 0;
        return isInHealthyRange(cals, calorieGoal);
      },
    );

    final longestWaterStreak = _computeLongestStreak(
      candidateDateKeys: dailyWaterByDate.keys,
      predicate: (key) => (dailyWaterByDate[key] ?? 0) >= safeWaterGoal,
    );

    final goalDaysCount = dailyCaloriesByDate.values
        .where((cals) => isInHealthyRange(cals, calorieGoal))
        .length;
    final waterGoalDaysCount = dailyWaterByDate.values
        .where((glasses) => glasses >= safeWaterGoal)
        .length;

    final proteinDaysCount = proteinGoalGrams <= 0
        ? 0
        : dailyProteinByDate.values
            .where((p) => p >= proteinGoalGrams * 0.9)
            .length;

    final balancedDaysCount = proteinGoalGrams <= 0
        ? 0
        : dailyCaloriesByDate.entries.where((entry) {
            final protein = dailyProteinByDate[entry.key] ?? 0;
            return isInHealthyRange(entry.value, calorieGoal) &&
                protein >= proteinGoalGrams * 0.8;
          }).length;

    final maxMealsInOneDay = dailyMealTypeCounts.values.isEmpty
        ? 0
        : dailyMealTypeCounts.values.reduce((a, b) => a > b ? a : b);

    final secretBonusXp = sopaipillaCount > 0 ? 50 + (sopaipillaCount * 5) : 0;
    final totalXp = (totalFoodLogCount * xpPerFoodLog) +
        (totalWaterGlasses * xpPerWaterGlass) +
        (weightLogCount * xpPerWeightLog) +
        (goalDaysCount * xpPerGoalDay) +
        (waterGoalDaysCount * xpPerWaterGoalDay) +
        (customFoodCount * xpPerCustomFood) +
        secretBonusXp;

    final level = (totalXp ~/ xpPerLevel) + 1;
    final xpIntoLevel = totalXp % xpPerLevel;

    final currentWeek = weekKey(today);
    final flexDayUsedThisWeek = flexDayDates.any((key) {
      final parsed = DateTime.tryParse(key);
      if (parsed == null) return false;
      return weekKey(parsed) == currentWeek;
    });

    final anyLoggedDay = dailyCaloriesByDate.values.any((c) => c > 0);
    final bestActiveConstancy =
        loggingStreak > goalStreak ? loggingStreak : goalStreak;
    final bestHistoricalConstancy =
        longestLoggingStreak > longestGoalStreak
            ? longestLoggingStreak
            : longestGoalStreak;
    final bestConstancy = bestHistoricalConstancy > bestActiveConstancy
        ? bestHistoricalConstancy
        : bestActiveConstancy;
    final bestWaterStreak =
        longestWaterStreak > waterStreak ? longestWaterStreak : waterStreak;

    // Adaptar hitos de peso a bajar, subir o mantener.
    final direction = weightSummary.goalDirection;
    final isMaintain = direction == GoalDirection.maintain;
    final isGain = direction == GoalDirection.gain;

    final firstWeightMilestone = switch (direction) {
      GoalDirection.lose => (
          title: 'Primer kilo bajado',
          description: 'Baja tu primer kilo según la tendencia semanal.',
          progress: (weightSummary.initialWeightKg - weightSummary.currentTrendKg)
              .clamp(0.0, 999.0),
          unlocked:
              (weightSummary.initialWeightKg - weightSummary.currentTrendKg) >=
                  1.0,
          progressText:
              '${(weightSummary.initialWeightKg - weightSummary.currentTrendKg).clamp(0.0, 999.0).toStringAsFixed(1)} / 1.0 kg',
          ratio: _ratio(
            weightSummary.initialWeightKg - weightSummary.currentTrendKg,
            1.0,
          ),
        ),
      GoalDirection.gain => (
          title: 'Primer kilo ganado',
          description: 'Suma tu primer kilo según la tendencia semanal.',
          progress: (weightSummary.currentTrendKg - weightSummary.initialWeightKg)
              .clamp(0.0, 999.0),
          unlocked:
              (weightSummary.currentTrendKg - weightSummary.initialWeightKg) >=
                  1.0,
          progressText:
              '${(weightSummary.currentTrendKg - weightSummary.initialWeightKg).clamp(0.0, 999.0).toStringAsFixed(1)} / 1.0 kg',
          ratio: _ratio(
            weightSummary.currentTrendKg - weightSummary.initialWeightKg,
            1.0,
          ),
        ),
      GoalDirection.maintain => (
          title: 'Equilibrio estable',
          description: 'Registra 3+ pesajes manteniéndote a ±0.5 kg de tu meta.',
          progress: weightLogCount.toDouble(),
          unlocked: weightLogCount >= 3 &&
              (weightSummary.currentTrendKg - weightSummary.targetWeightKg)
                      .abs() <=
                  0.5,
          progressText: '$weightLogCount / 3 pesajes',
          ratio: _ratio(weightLogCount, 3),
        ),
    };

    final badges = <AchievementBadge>[
      if (sopaipillaCount > 0)
        AchievementBadge(
          id: 'secret_sopaipilla',
          title: 'Alma de Sopaipilla',
          description:
              'Logro oculto · Contador histórico guardado para siempre.',
          category: BadgeCategory.kitchen,
          unlocked: true,
          isSecret: true,
          counterValue: sopaipillaCount,
          progressRatio: 1.0,
          progressText: sopaipillaCount == 1
              ? '1 sopaipilla'
              : '$sopaipillaCount sopaipillas',
        ),
      // Constancia
      AchievementBadge(
        id: 'first_day',
        title: 'Primer Paso',
        description: 'Completa tu primer día de registro de comidas.',
        category: BadgeCategory.constancy,
        unlocked: anyLoggedDay,
        progressRatio: anyLoggedDay ? 1.0 : 0.0,
        progressText: anyLoggedDay ? '¡Desbloqueada!' : 'Registra 1 comida',
      ),
      AchievementBadge(
        id: 'streak_3',
        title: 'Racha de 3 días',
        description: 'Mantén constancia por 3 días seguidos.',
        category: BadgeCategory.constancy,
        unlocked: bestConstancy >= 3,
        progressRatio: _ratio(bestConstancy, 3),
        progressText: '$bestConstancy / 3 días',
      ),
      AchievementBadge(
        id: 'streak_7',
        title: 'Racha de 7 días',
        description: 'Una semana completa de registro o meta cumplida.',
        category: BadgeCategory.constancy,
        unlocked: bestConstancy >= 7,
        progressRatio: _ratio(bestConstancy, 7),
        progressText: '$bestConstancy / 7 días',
      ),
      AchievementBadge(
        id: 'streak_14',
        title: 'Racha de 14 días',
        description: 'Dos semanas sosteniendo el hábito.',
        category: BadgeCategory.constancy,
        unlocked: bestConstancy >= 14,
        progressRatio: _ratio(bestConstancy, 14),
        progressText: '$bestConstancy / 14 días',
      ),
      AchievementBadge(
        id: 'streak_30',
        title: 'Racha de 30 días',
        description: 'Un mes entero de constancia sostenible.',
        category: BadgeCategory.constancy,
        unlocked: bestConstancy >= 30,
        progressRatio: _ratio(bestConstancy, 30),
        progressText: '$bestConstancy / 30 días',
      ),
      // Nutrición (sirve para bajar, subir y mantener)
      AchievementBadge(
        id: 'golden_balance_5',
        title: 'Equilibrio Dorado',
        description: 'Suma 5 días dentro de tu rango saludable (85%–105%).',
        category: BadgeCategory.nutrition,
        unlocked: goalDaysCount >= 5,
        progressRatio: _ratio(goalDaysCount, 5),
        progressText: '$goalDaysCount / 5 días',
      ),
      AchievementBadge(
        id: 'protein_day',
        title: 'Proteína al Día',
        description: 'Llega al menos al 90% de tu meta de proteína en un día.',
        category: BadgeCategory.nutrition,
        unlocked: proteinDaysCount >= 1,
        progressRatio: _ratio(proteinDaysCount, 1),
        progressText: proteinDaysCount >= 1 ? '¡Desbloqueada!' : '0 / 1 día',
      ),
      AchievementBadge(
        id: 'balanced_macros',
        title: 'Macro Equilibrado',
        description: 'Combina calorías en rango y ≥80% de proteína en un día.',
        category: BadgeCategory.nutrition,
        unlocked: balancedDaysCount >= 1,
        progressRatio: _ratio(balancedDaysCount, 1),
        progressText: balancedDaysCount >= 1 ? '¡Desbloqueada!' : '0 / 1 día',
      ),
      // Hidratación
      AchievementBadge(
        id: 'hydration_1',
        title: 'Primer Brindis',
        description: 'Cumple tu meta diaria de agua por primera vez.',
        category: BadgeCategory.hydration,
        unlocked: waterGoalDaysCount >= 1,
        progressRatio: _ratio(waterGoalDaysCount, 1),
        progressText: '$waterGoalDaysCount / 1 día',
      ),
      AchievementBadge(
        id: 'hydration_7',
        title: 'Hidratación',
        description: 'Cumple tu meta de agua 7 días seguidos.',
        category: BadgeCategory.hydration,
        unlocked: bestWaterStreak >= 7,
        progressRatio: _ratio(bestWaterStreak, 7),
        progressText: '$bestWaterStreak / 7 días',
      ),
      // Cocina
      AchievementBadge(
        id: 'chef_5',
        title: 'Chef Casero',
        description: 'Crea 5 alimentos o comidas propias.',
        category: BadgeCategory.kitchen,
        unlocked: customFoodCount >= 5,
        progressRatio: _ratio(customFoodCount, 5),
        progressText: '$customFoodCount / 5 alimentos',
      ),
      AchievementBadge(
        id: 'favorites_3',
        title: 'Sabores Favoritos',
        description: 'Marca 3 alimentos como favoritos para registrar rápido.',
        category: BadgeCategory.kitchen,
        unlocked: favoriteFoodCount >= 3,
        progressRatio: _ratio(favoriteFoodCount, 3),
        progressText: '$favoriteFoodCount / 3 favoritos',
      ),
      // Registro
      AchievementBadge(
        id: 'weight_tracking_2',
        title: 'Curva Activa',
        description: 'Registra al menos 2 pesajes para ver tu tendencia.',
        category: BadgeCategory.tracking,
        unlocked: weightLogCount >= 2,
        progressRatio: _ratio(weightLogCount, 2),
        progressText: '$weightLogCount / 2 pesajes',
      ),
      AchievementBadge(
        id: 'full_day_4',
        title: 'Día Completo',
        description: 'Registra 4 o más momentos de comida en un mismo día.',
        category: BadgeCategory.tracking,
        unlocked: maxMealsInOneDay >= 4,
        progressRatio: _ratio(maxMealsInOneDay, 4),
        progressText: '$maxMealsInOneDay / 4 momentos',
      ),
      AchievementBadge(
        id: 'explorer_off_3',
        title: 'Explorador',
        description: 'Agrega 3 productos distintos desde Open Food Facts.',
        category: BadgeCategory.tracking,
        unlocked: recentOffProductsCount >= 3,
        progressRatio: _ratio(recentOffProductsCount, 3),
        progressText: '$recentOffProductsCount / 3 productos',
      ),
      // Peso (adaptativos: bajar / subir / mantener)
      AchievementBadge(
        id: 'weight_1kg',
        title: firstWeightMilestone.title,
        description: firstWeightMilestone.description,
        category: BadgeCategory.weight,
        unlocked: firstWeightMilestone.unlocked,
        progressRatio: firstWeightMilestone.ratio,
        progressText: firstWeightMilestone.progressText,
      ),
      AchievementBadge(
        id: 'weight_25',
        title: isMaintain ? '5 días en balance' : '25% del objetivo',
        description: isMaintain
            ? 'Cumple tu meta calórica durante 5 días en total.'
            : isGain
                ? 'Un cuarto del camino ganando peso saludable.'
                : 'Un cuarto del camino hacia tu meta de peso.',
        category: BadgeCategory.weight,
        unlocked: isMaintain
            ? goalDaysCount >= 5
            : weightSummary.progressRatio >= 0.25,
        progressRatio: isMaintain
            ? _ratio(goalDaysCount, 5)
            : _ratio(weightSummary.progressRatio, 0.25),
        progressText: isMaintain
            ? '$goalDaysCount / 5 días'
            : '${(weightSummary.progressRatio * 100).round()}%',
      ),
      AchievementBadge(
        id: 'weight_50',
        title: isMaintain ? '10 días en balance' : '50% del objetivo',
        description: isMaintain
            ? 'Cumple tu meta calórica durante 10 días en total.'
            : '¡Mitad del camino completado!',
        category: BadgeCategory.weight,
        unlocked: isMaintain
            ? goalDaysCount >= 10
            : weightSummary.progressRatio >= 0.50,
        progressRatio: isMaintain
            ? _ratio(goalDaysCount, 10)
            : _ratio(weightSummary.progressRatio, 0.50),
        progressText: isMaintain
            ? '$goalDaysCount / 10 días'
            : '${(weightSummary.progressRatio * 100).round()}%',
      ),
      AchievementBadge(
        id: 'weight_75',
        title: isMaintain ? '20 días en balance' : '75% del objetivo',
        description: isMaintain
            ? 'Cumple tu meta calórica durante 20 días en total.'
            : 'Ya estás en la recta final hacia tu peso objetivo.',
        category: BadgeCategory.weight,
        unlocked: isMaintain
            ? goalDaysCount >= 20
            : weightSummary.progressRatio >= 0.75,
        progressRatio: isMaintain
            ? _ratio(goalDaysCount, 20)
            : _ratio(weightSummary.progressRatio, 0.75),
        progressText: isMaintain
            ? '$goalDaysCount / 20 días'
            : '${(weightSummary.progressRatio * 100).round()}%',
      ),
      AchievementBadge(
        id: 'weight_100',
        title: isMaintain ? 'Maestro del Equilibrio' : 'Meta alcanzada',
        description: isMaintain
            ? 'Cumple tu meta calórica durante 30 días en total.'
            : 'Llegaste al 100% de tu objetivo de peso.',
        category: BadgeCategory.weight,
        unlocked: isMaintain
            ? goalDaysCount >= 30
            : weightSummary.progressRatio >= 1.0,
        progressRatio: isMaintain
            ? _ratio(goalDaysCount, 30)
            : weightSummary.progressRatio,
        progressText: isMaintain
            ? '$goalDaysCount / 30 días'
            : '${(weightSummary.progressRatio * 100).round()}%',
      ),
    ];

    return GamificationSummary(
      loggingStreak: loggingStreak,
      goalStreak: goalStreak,
      waterStreak: waterStreak,
      totalXp: totalXp,
      level: level,
      xpIntoLevel: xpIntoLevel,
      xpForNextLevel: xpPerLevel,
      flexDayUsedThisWeek: flexDayUsedThisWeek,
      flexDayDates: flexDayDates,
      badges: badges,
      sopaipillaCount: sopaipillaCount,
    );
  }
}
