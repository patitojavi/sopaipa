import 'package:uuid/uuid.dart';

import '../models/food_models.dart';
import '../models/meal_plan_models.dart';
import '../models/user_profile.dart';

class _MealTemplate {
  const _MealTemplate({
    required this.name,
    required this.baseServing,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.unitLabel,
  });

  final String name;
  final String baseServing;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final String Function(double factor)? unitLabel;

  String servingForFactor(double factor) {
    if (unitLabel != null) return unitLabel!(factor);
    final rounded = (factor * 4).round() / 4;
    if ((rounded - 1.0).abs() < 0.01) return baseServing;
    if ((rounded - 0.5).abs() < 0.01) return '½ porción · $baseServing';
    if ((rounded - 0.75).abs() < 0.01) return '¾ porción · $baseServing';
    if ((rounded - 1.25).abs() < 0.01) return '1¼ porción · $baseServing';
    if ((rounded - 1.5).abs() < 0.01) return '1½ porción · $baseServing';
    if ((rounded - 1.75).abs() < 0.01) return '1¾ porción · $baseServing';
    if ((rounded - 2.0).abs() < 0.01) return '2 porciones · $baseServing';
    return '${rounded.toStringAsFixed(2).replaceAll('.00', '')}× · $baseServing';
  }
}

class MealPlanGenerator {
  const MealPlanGenerator._();

  static const _uuid = Uuid();

  static int _roundTo5(double value) => ((value / 5).round() * 5).clamp(5, 5000);
  static int _roundTo10(double value) =>
      ((value / 10).round() * 10).clamp(10, 5000);

  static String _formatFactorQty(double value) {
    final rounded = (value * 2).round() / 2;
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toStringAsFixed(1);
  }

  static final List<_MealTemplate> _breakfasts = [
    _MealTemplate(
      name: '3 huevos revueltos con pan integral y palta',
      baseServing: '3 huevos + 1 rebanada + ½ palta',
      calories: 440,
      protein: 24,
      carbs: 24,
      fat: 28,
      unitLabel: (f) {
        final eggs = (3 * f).round().clamp(1, 6);
        final bread = (1 * f).round().clamp(1, 3);
        return '$eggs huevo${eggs == 1 ? '' : 's'} + $bread pan integral + palta';
      },
    ),
    _MealTemplate(
      name: 'Avena con leche descremada, plátano y maní',
      baseServing: '60 g avena + 250 ml leche + 1 plátano',
      calories: 460,
      protein: 19,
      carbs: 66,
      fat: 14,
      unitLabel: (f) =>
          '${_roundTo5(60 * f)} g avena + ${_roundTo10(250 * f)} ml leche + plátano y maní',
    ),
    _MealTemplate(
      name: 'Yogur griego natural con granola y frutillas',
      baseServing: '200 g yogur + 45 g granola + fruta',
      calories: 390,
      protein: 24,
      carbs: 48,
      fat: 11,
      unitLabel: (f) =>
          '${_roundTo10(200 * f)} g yogur griego + ${_roundTo5(45 * f)} g granola + fruta',
    ),
    _MealTemplate(
      name: 'Omelette de queso fresco y espinaca con pan',
      baseServing: '3 huevos + 40 g queso + 1 pan integral',
      calories: 430,
      protein: 30,
      carbs: 22,
      fat: 24,
      unitLabel: (f) {
        final eggs = (3 * f).round().clamp(1, 6);
        return '$eggs huevo${eggs == 1 ? '' : 's'} + ${_roundTo5(40 * f)} g queso fresco + espinaca';
      },
    ),
    _MealTemplate(
      name: 'Tostadas integrales con pavo, tomate y palta',
      baseServing: '2 tostadas + 80 g pavo + ½ palta',
      calories: 410,
      protein: 27,
      carbs: 34,
      fat: 18,
      unitLabel: (f) =>
          '${_formatFactorQty(2 * f)} tostada${(2 * f) > 1.2 ? 's' : ''} + ${_roundTo10(80 * f)} g pavo + palta',
    ),
    _MealTemplate(
      name: 'Panqueques de avena y plátano con yogur',
      baseServing: '2 panqueques + 100 g yogur griego',
      calories: 420,
      protein: 22,
      carbs: 54,
      fat: 13,
      unitLabel: (f) {
        final p = (2 * f).round().clamp(1, 5);
        return '$p panqueque${p == 1 ? '' : 's'} de avena + ${_roundTo10(100 * f)} g yogur griego';
      },
    ),
    _MealTemplate(
      name: 'Batido de yogur griego, frutos rojos y avena',
      baseServing: '220 g yogur + 40 g avena + 120 g fruta',
      calories: 380,
      protein: 25,
      carbs: 48,
      fat: 9,
      unitLabel: (f) =>
          '${_roundTo10(220 * f)} g yogur + ${_roundTo5(40 * f)} g avena + frutos rojos',
    ),
  ];

  static final List<_MealTemplate> _lunches = [
    _MealTemplate(
      name: 'Pechuga de pollo a la plancha con arroz y ensalada',
      baseServing: '180 g pollo + 150 g arroz cocido + ensalada',
      calories: 560,
      protein: 48,
      carbs: 52,
      fat: 14,
      unitLabel: (f) =>
          '${_roundTo10(180 * f)} g pollo + ${_roundTo10(150 * f)} g arroz + ensalada surtida',
    ),
    _MealTemplate(
      name: 'Lentejas guisadas con arroz y ensalada chilena',
      baseServing: '1 plato de lentejas + 90 g arroz + ensalada',
      calories: 540,
      protein: 28,
      carbs: 78,
      fat: 11,
      unitLabel: (f) =>
          '${_roundTo10(250 * f)} g lentejas + ${_roundTo10(90 * f)} g arroz + ensalada chilena',
    ),
    _MealTemplate(
      name: 'Carne magra a la plancha con puré rústico y brócoli',
      baseServing: '170 g carne magra + 200 g puré + brócoli',
      calories: 580,
      protein: 44,
      carbs: 46,
      fat: 22,
      unitLabel: (f) =>
          '${_roundTo10(170 * f)} g carne magra + ${_roundTo10(200 * f)} g puré + brócoli',
    ),
    _MealTemplate(
      name: 'Merluza o salmón al horno con papas doradas y verde',
      baseServing: '180 g pescado + 200 g papas + ensalada',
      calories: 550,
      protein: 40,
      carbs: 44,
      fat: 22,
      unitLabel: (f) =>
          '${_roundTo10(180 * f)} g pescado + ${_roundTo10(200 * f)} g papas + ensalada verde',
    ),
    _MealTemplate(
      name: 'Fideos integrales con salsa boloñesa magra',
      baseServing: '180 g fideos cocidos + 150 g carne molida 5%',
      calories: 590,
      protein: 42,
      carbs: 62,
      fat: 16,
      unitLabel: (f) =>
          '${_roundTo10(180 * f)} g fideos + ${_roundTo10(150 * f)} g boloñesa magra',
    ),
    _MealTemplate(
      name: 'Pollo al jugo con quinoa y verduras salteadas',
      baseServing: '170 g pollo + 150 g quinoa cocida + verduras',
      calories: 540,
      protein: 44,
      carbs: 48,
      fat: 16,
      unitLabel: (f) =>
          '${_roundTo10(170 * f)} g pollo + ${_roundTo10(150 * f)} g quinoa + verduras',
    ),
    _MealTemplate(
      name: 'Garbanzos salteados con atún, tomate y palta',
      baseServing: '180 g garbanzos + 1 lata atún + ½ palta',
      calories: 530,
      protein: 38,
      carbs: 48,
      fat: 19,
      unitLabel: (f) =>
          '${_roundTo10(180 * f)} g garbanzos + ${_roundTo10(120 * f)} g atún + tomate y palta',
    ),
  ];

  static final List<_MealTemplate> _afternoonSnacks = [
    _MealTemplate(
      name: 'Yogur proteico con manzana y almendras',
      baseServing: '1 yogur + 1 manzana + 15 g almendras',
      calories: 250,
      protein: 15,
      carbs: 28,
      fat: 9,
      unitLabel: (f) =>
          '${_roundTo10(160 * f)} g yogur + fruta + ${_roundTo5(15 * f)} g almendras',
    ),
    _MealTemplate(
      name: 'Sándwich liviano de queso fresco y pavo',
      baseServing: '1 pan pita integral + 60 g pavo + queso',
      calories: 260,
      protein: 21,
      carbs: 26,
      fat: 8,
      unitLabel: (f) =>
          'Pan pita + ${_roundTo10(60 * f)} g pavo + ${_roundTo5(30 * f)} g queso fresco',
    ),
    _MealTemplate(
      name: 'Tostadas con mantequilla de maní y plátano',
      baseServing: '1 tostada integral + 15 g maní + ½ plátano',
      calories: 240,
      protein: 8,
      carbs: 30,
      fat: 10,
      unitLabel: (f) =>
          '${_formatFactorQty(1 * f)} tostada + ${_roundTo5(15 * f)} g maní + plátano',
    ),
    _MealTemplate(
      name: 'Batido de leche descremada con fruta y chía',
      baseServing: '250 ml leche + 1 fruta + 10 g chía',
      calories: 230,
      protein: 13,
      carbs: 30,
      fat: 7,
      unitLabel: (f) =>
          '${_roundTo10(250 * f)} ml leche + fruta + ${_roundTo5(10 * f)} g chía',
    ),
    _MealTemplate(
      name: 'Huevos duros con galletas integrales y tomate',
      baseServing: '2 huevos duros + 3 galletas integrales',
      calories: 255,
      protein: 16,
      carbs: 20,
      fat: 12,
      unitLabel: (f) {
        final eggs = (2 * f).round().clamp(1, 4);
        return '$eggs huevo${eggs == 1 ? '' : 's'} duro${eggs == 1 ? '' : 's'} + galletas integrales';
      },
    ),
    _MealTemplate(
      name: 'Quesillo con pera y nueces picadas',
      baseServing: '120 g quesillo + 1 pera + 15 g nueces',
      calories: 265,
      protein: 18,
      carbs: 24,
      fat: 11,
      unitLabel: (f) =>
          '${_roundTo10(120 * f)} g quesillo + pera + ${_roundTo5(15 * f)} g nueces',
    ),
    _MealTemplate(
      name: 'Hummus con zanahoria, apio y pan integral',
      baseServing: '60 g hummus + bastones + ½ pan pita',
      calories: 240,
      protein: 9,
      carbs: 29,
      fat: 10,
      unitLabel: (f) =>
          '${_roundTo5(60 * f)} g hummus + verduras + pan pita',
    ),
  ];

  static final List<_MealTemplate> _dinners = [
    _MealTemplate(
      name: 'Atún al agua con palta, tomate y pan integral',
      baseServing: '1 lata atún + ½ palta + 2 rebanadas',
      calories: 430,
      protein: 34,
      carbs: 28,
      fat: 19,
      unitLabel: (f) =>
          '${_roundTo10(130 * f)} g atún + palta, tomate y pan integral',
    ),
    _MealTemplate(
      name: 'Omelette de espinaca y champiñones con ensalada',
      baseServing: '3 huevos + queso fresco + ensalada mixta',
      calories: 410,
      protein: 29,
      carbs: 14,
      fat: 26,
      unitLabel: (f) {
        final eggs = (3 * f).round().clamp(2, 6);
        return '$eggs huevos con espinaca, champiñones y ensalada';
      },
    ),
    _MealTemplate(
      name: 'Pollo grillado con verduras al horno y camote',
      baseServing: '160 g pollo + 160 g camote + verduras',
      calories: 460,
      protein: 42,
      carbs: 40,
      fat: 13,
      unitLabel: (f) =>
          '${_roundTo10(160 * f)} g pollo + ${_roundTo10(160 * f)} g camote + verduras',
    ),
    _MealTemplate(
      name: 'Crema de zapallo con pollo desmenuzado y crutones',
      baseServing: '1 plato crema + 120 g pollo + tostadas',
      calories: 420,
      protein: 36,
      carbs: 38,
      fat: 12,
      unitLabel: (f) =>
          '1 plato crema zapallo + ${_roundTo10(120 * f)} g pollo',
    ),
    _MealTemplate(
      name: 'Fajitas integrales de pavo con pimentón y palta',
      baseServing: '2 tortillas + 140 g pavo + verduras y palta',
      calories: 470,
      protein: 38,
      carbs: 42,
      fat: 16,
      unitLabel: (f) =>
          '${_formatFactorQty(2 * f)} tortilla${(2 * f) > 1.2 ? 's' : ''} + ${_roundTo10(140 * f)} g pavo + verduras',
    ),
    _MealTemplate(
      name: 'Pescado a la plancha con ensalada y papa cocida',
      baseServing: '170 g pescado + 160 g papa + ensalada',
      calories: 430,
      protein: 37,
      carbs: 34,
      fat: 15,
      unitLabel: (f) =>
          '${_roundTo10(170 * f)} g pescado + ${_roundTo10(160 * f)} g papa + ensalada',
    ),
    _MealTemplate(
      name: 'Wok de carne magra con verduras y arroz integral',
      baseServing: '140 g carne + verduras + 110 g arroz',
      calories: 465,
      protein: 36,
      carbs: 40,
      fat: 17,
      unitLabel: (f) =>
          '${_roundTo10(140 * f)} g carne magra + verduras + ${_roundTo10(110 * f)} g arroz',
    ),
  ];

  static final List<_MealTemplate> _snacks = [
    _MealTemplate(
      name: 'Mix de frutos secos y fruta de estación',
      baseServing: '25 g nueces/almendras + 1 mandarina',
      calories: 205,
      protein: 6,
      carbs: 15,
      fat: 14,
      unitLabel: (f) => '${_roundTo5(25 * f)} g frutos secos + 1 fruta',
    ),
    _MealTemplate(
      name: 'Yogur griego natural con miel y canela',
      baseServing: '150 g yogur griego + 1 cdta miel',
      calories: 185,
      protein: 15,
      carbs: 16,
      fat: 6,
      unitLabel: (f) => '${_roundTo10(150 * f)} g yogur griego con miel',
    ),
    _MealTemplate(
      name: 'Plátano con puñado de maní sin sal',
      baseServing: '1 plátano mediano + 20 g maní',
      calories: 215,
      protein: 6,
      carbs: 28,
      fat: 10,
      unitLabel: (f) => '1 plátano + ${_roundTo5(20 * f)} g maní',
    ),
    _MealTemplate(
      name: 'Galletas de arroz con quesillo y tomate',
      baseServing: '2 galletas + 60 g quesillo + tomate',
      calories: 180,
      protein: 13,
      carbs: 18,
      fat: 6,
      unitLabel: (f) =>
          '${_formatFactorQty(2 * f)} galletas de arroz + ${_roundTo10(60 * f)} g quesillo',
    ),
  ];

  static MealPlan generateWeeklyPlan({
    required UserProfile profile,
    int seed = 0,
    String? planId,
    String? name,
    bool isRecommended = true,
    bool isActive = true,
  }) {
    final now = DateTime.now();
    final id = planId ?? _uuid.v4();
    final targetKcal = profile.dailyCalorieGoal.clamp(1100, 4500);
    final includeSnack = targetKcal >= 2200;

    final shares = includeSnack
        ? const {
            MealType.breakfast: 0.22,
            MealType.lunch: 0.32,
            MealType.afternoonSnack: 0.13,
            MealType.dinner: 0.24,
            MealType.snacks: 0.09,
          }
        : const {
            MealType.breakfast: 0.24,
            MealType.lunch: 0.35,
            MealType.afternoonSnack: 0.14,
            MealType.dinner: 0.27,
          };

    final items = <MealPlanItem>[];

    for (var day = 1; day <= 7; day++) {
      final dayOffset = day - 1;
      final selectedTemplates = <(MealType, _MealTemplate)>[
        (
          MealType.breakfast,
          _breakfasts[(dayOffset + seed * 2) % _breakfasts.length],
        ),
        (
          MealType.lunch,
          _lunches[(dayOffset + seed * 3) % _lunches.length],
        ),
        (
          MealType.afternoonSnack,
          _afternoonSnacks[(dayOffset + seed * 5) % _afternoonSnacks.length],
        ),
        (
          MealType.dinner,
          _dinners[(dayOffset + seed * 2 + 1) % _dinners.length],
        ),
        if (includeSnack)
          (
            MealType.snacks,
            _snacks[(dayOffset + seed) % _snacks.length],
          ),
      ];

      final rawFactors = <double>[];
      var estimatedTotal = 0.0;
      for (final pair in selectedTemplates) {
        final mealType = pair.$1;
        final tpl = pair.$2;
        final desiredMealKcal = targetKcal * (shares[mealType] ?? 0.2);
        final rawFactor = (desiredMealKcal / tpl.calories).clamp(0.55, 2.4);
        final snapped = ((rawFactor * 4).round() / 4).clamp(0.5, 2.5);
        rawFactors.add(snapped);
        estimatedTotal += tpl.calories * snapped;
      }

      // Ajuste fino si la suma diaria se desvía más de ±4% de la meta.
      final ratio = estimatedTotal > 0 ? targetKcal / estimatedTotal : 1.0;
      final finalFactors = ratio < 0.96 || ratio > 1.04
          ? rawFactors.map((f) => (f * ratio).clamp(0.5, 2.8)).toList()
          : rawFactors;

      var sortOrder = 0;
      for (var i = 0; i < selectedTemplates.length; i++) {
        final mealType = selectedTemplates[i].$1;
        final tpl = selectedTemplates[i].$2;
        final factor = finalFactors[i];
        items.add(
          MealPlanItem(
            id: _uuid.v4(),
            planId: id,
            dayOfWeek: day,
            mealType: mealType,
            name: tpl.name,
            servingLabel: tpl.servingForFactor(factor),
            calories: (tpl.calories * factor).round(),
            proteinGrams: ((tpl.protein * factor) * 2).round() / 2,
            carbsGrams: ((tpl.carbs * factor) * 2).round() / 2,
            fatGrams: ((tpl.fat * factor) * 2).round() / 2,
            sortOrder: sortOrder++,
          ),
        );
      }
    }

    return MealPlan(
      id: id,
      name: name ?? 'Menú recomendado',
      isRecommended: isRecommended,
      isActive: isActive,
      targetCaloriesSnapshot: profile.dailyCalorieGoal,
      proteinGoalSnapshot: profile.proteinGramsGoal,
      carbsGoalSnapshot: profile.carbsGramsGoal,
      fatGoalSnapshot: profile.fatGramsGoal,
      createdAt: now,
      updatedAt: now,
      syncPending: true,
      items: items,
    );
  }
}
