import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/food_models.dart';
import '../models/meal_plan_models.dart';
import '../models/progress_models.dart';
import '../models/user_profile.dart';
import '../providers/daily_log_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';

class MealPlansScreen extends StatefulWidget {
  const MealPlansScreen({super.key});

  @override
  State<MealPlansScreen> createState() => _MealPlansScreenState();
}

class _MealPlansScreenState extends State<MealPlansScreen> {
  static const _uuid = Uuid();
  static const _dayShorts = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _dayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  int _selectedDay = DateTime.now().weekday;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profile = context.read<ProfileProvider>().profile;
      final mealPlans = context.read<MealPlanProvider>();
      if (profile != null && !mealPlans.hasLoaded) {
        mealPlans.loadPlans(profile);
      }
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleSopaipillaEvent(SopaipillaUnlockEvent? event) async {
    if (event == null || !mounted) return;
    final profile = context.read<ProfileProvider>().profile;
    if (profile != null) {
      await context.read<ProgressProvider>().loadProgress(profile);
    }
    if (!mounted) return;
    _showSnack(
      'Alma de Sopaipilla · ${event.newTotal} sopaipillas acumuladas',
    );
  }

  Future<void> _logSingleItem(MealPlanItem item) async {
    final daily = context.read<DailyLogProvider>();
    final event = await daily.addManualFoodLog(
      mealType: item.mealType,
      name: item.name,
      servingLabel: item.servingLabel,
      calories: item.calories,
      proteinGrams: item.proteinGrams,
      carbsGrams: item.carbsGrams,
      fatGrams: item.fatGrams,
    );
    await _handleSopaipillaEvent(event);
    _showSnack('Agregado a ${item.mealType.label}: ${item.name}');
  }

  Future<void> _logFullDay(MealPlan plan) async {
    final items = plan.itemsForDay(_selectedDay);
    if (items.isEmpty) {
      _showSnack('Este día no tiene platos para registrar.');
      return;
    }

    final dayName = _dayNames[_selectedDay - 1];
    final kcal = plan.caloriesForDay(_selectedDay);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Registrar $dayName en Hoy'),
        content: Text(
          'Se agregarán ${items.length} comidas ($kcal kcal) al registro del día seleccionado.',
          style: const TextStyle(
            fontSize: 13,
            color: SopaipaColors.textSecondary,
          ),
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Registrar día',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final daily = context.read<DailyLogProvider>();
    SopaipillaUnlockEvent? lastEvent;
    for (final item in items) {
      final ev = await daily.addManualFoodLog(
        mealType: item.mealType,
        name: item.name,
        servingLabel: item.servingLabel,
        calories: item.calories,
        proteinGrams: item.proteinGrams,
        carbsGrams: item.carbsGrams,
        fatGrams: item.fatGrams,
      );
      if (ev != null) lastEvent = ev;
    }
    await _handleSopaipillaEvent(lastEvent);
    _showSnack('$dayName registrado en tu día (${items.length} comidas).');
  }

  Future<void> _openSaveCopyDialog(MealPlan source) async {
    final controller = TextEditingController(
      text: source.isRecommended ? 'Mi menú guardado' : '${source.name} (copia)',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Guardar copia del menú'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nombre del menú',
            hintText: 'Ej. Semana liviana, Definición...',
          ),
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Guardar',
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;

    await context.read<MealPlanProvider>().duplicateAsSavedPlan(
          source: source,
          newName: name,
          activate: true,
        );
    _showSnack('Menú guardado y activado: ${name.trim()}');
  }

  Future<void> _openManagePlansSheet(UserProfile profile) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SopaipaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: SopaipaRadii.cardRadius),
        side: BorderSide(color: SopaipaColors.border, width: 1),
      ),
      builder: (_) => _ManagePlansSheet(
        profile: profile,
        onSaveCopy: _openSaveCopyDialog,
      ),
    );
  }

  Future<void> _openItemEditor({
    required MealPlan plan,
    required MealType mealType,
    MealPlanItem? existing,
  }) async {
    final result = await showDialog<MealPlanItem>(
      context: context,
      builder: (_) => _MealPlanItemDialog(
        planId: plan.id,
        dayOfWeek: _selectedDay,
        mealType: mealType,
        existing: existing,
        nextSortOrder: plan.itemsForDayAndMeal(_selectedDay, mealType).length,
      ),
    );
    if (result == null || !mounted) return;
    await context.read<MealPlanProvider>().addOrUpdateItem(
          result.id.isEmpty ? result.copyWith(id: _uuid.v4()) : result,
        );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final mealPlans = context.watch<MealPlanProvider>();
    if (profile == null) return const SizedBox.shrink();

    final plan = mealPlans.activePlan;
    if (mealPlans.isLoading && plan == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (plan == null) {
      return Center(
        child: AmberGlowButton(
          label: 'Generar menú recomendado',
          onPressed: () => mealPlans.loadPlans(profile),
        ),
      );
    }

    final dayCalories = plan.caloriesForDay(_selectedDay);
    final dayProtein = plan.proteinForDay(_selectedDay);
    final dayCarbs = plan.carbsForDay(_selectedDay);
    final dayFat = plan.fatForDay(_selectedDay);
    final isOutdated = plan.isRecommended &&
        (plan.targetCaloriesSnapshot - profile.dailyCalorieGoal).abs() >= 50;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Encabezado del plan activo
        FlatCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                plan.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SopaipaColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: SopaipaRadii.control,
                                border: Border.all(
                                  color: plan.isRecommended
                                      ? SopaipaColors.amber
                                      : SopaipaColors.protein,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                plan.isRecommended ? 'Recomendado' : 'Guardado',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: plan.isRecommended
                                      ? SopaipaColors.amber
                                      : SopaipaColors.protein,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Meta base: ${plan.targetCaloriesSnapshot} kcal/día · ${plan.items.length} comidas en la semana',
                          style: const TextStyle(
                            fontSize: 11,
                            color: SopaipaColors.textSecondary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SecondaryButton(
                    label: 'Mis menús',
                    icon: Icons.folder_outlined,
                    height: 36,
                    onPressed: () => _openManagePlansSheet(profile),
                  ),
                  if (plan.isRecommended)
                    SecondaryButton(
                      label: 'Regenerar',
                      icon: Icons.refresh,
                      height: 36,
                      onPressed: () async {
                        await mealPlans.regenerateRecommendedPlan(profile);
                        _showSnack('Nuevo menú semanal generado.');
                      },
                    ),
                  SecondaryButton(
                    label: 'Guardar copia',
                    icon: Icons.bookmark_add_outlined,
                    height: 36,
                    onPressed: () => _openSaveCopyDialog(plan),
                  ),
                ],
              ),
              if (isOutdated) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SopaipaColors.inputFill,
                    borderRadius: SopaipaRadii.control,
                    border: Border.all(color: SopaipaColors.amber, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tu meta cambió a ${profile.dailyCalorieGoal} kcal/día.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SopaipaColors.textPrimary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AmberGlowButton(
                        compact: true,
                        label: 'Actualizar',
                        onPressed: () async {
                          await mealPlans.regenerateRecommendedPlan(profile);
                          _showSnack(
                            'Menú actualizado a ${profile.dailyCalorieGoal} kcal/día.',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Selector de día Lun..Dom
        Row(
          children: List.generate(7, (index) {
            final day = index + 1;
            final selected = day == _selectedDay;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 6 ? 0 : 4),
                child: TactilePress(
                  onTap: () => setState(() => _selectedDay = day),
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: selected
                          ? SopaipaColors.amber
                          : SopaipaColors.surface,
                      borderRadius: SopaipaRadii.control,
                      border: Border.all(
                        color: selected
                            ? SopaipaColors.amber
                            : SopaipaColors.border,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _dayShorts[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? SopaipaColors.onAmber
                              : SopaipaColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),

        // Resumen del día planificado
        FlatCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _dayNames[_selectedDay - 1],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SopaipaColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                            children: [
                              TextSpan(
                                text: '$dayCalories',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: SopaipaColors.textPrimary,
                                ),
                              ),
                              TextSpan(
                                text: ' / ${profile.dailyCalorieGoal} kcal',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: SopaipaColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AmberGlowButton(
                    compact: true,
                    icon: Icons.playlist_add_check,
                    label: 'Registrar día',
                    onPressed: () => _logFullDay(plan),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _DayMacroPill(
                      label: 'Proteína',
                      value: dayProtein,
                      goal: profile.proteinGramsGoal,
                      color: SopaipaColors.protein,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DayMacroPill(
                      label: 'Carbos',
                      value: dayCarbs,
                      goal: profile.carbsGramsGoal,
                      color: SopaipaColors.carbs,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DayMacroPill(
                      label: 'Grasas',
                      value: dayFat,
                      goal: profile.fatGramsGoal,
                      color: SopaipaColors.fat,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Comidas del día por momento
        ...MealType.values.map((mealType) {
          final items = plan.itemsForDayAndMeal(_selectedDay, mealType);
          final mealKcal = items.fold<int>(0, (sum, i) => sum + i.calories);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FlatCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                    child: Row(
                      children: [
                        Text(
                          mealType.label,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SopaipaColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$mealKcal kcal',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SopaipaColors.textSecondary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                        const Spacer(),
                        SquircleActionButton(
                          tooltip: 'Agregar plato a ${mealType.label}',
                          icon: Icons.add,
                          ghost: true,
                          size: 40,
                          iconSize: 18,
                          onPressed: () => _openItemEditor(
                            plan: plan,
                            mealType: mealType,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (items.isEmpty) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Sin plato asignado para este momento.',
                              style: TextStyle(
                                fontSize: 12,
                                color: SopaipaColors.textMuted,
                              ),
                            ),
                          ),
                          SecondaryButton(
                            label: 'Agregar',
                            ghost: true,
                            height: 32,
                            onPressed: () => _openItemEditor(
                              plan: plan,
                              mealType: mealType,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  for (final item in items) ...[
                    const Divider(height: 1),
                    InkWell(
                      onTap: () => _openItemEditor(
                        plan: plan,
                        mealType: mealType,
                        existing: item,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: SopaipaColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.servingLabel} · P ${item.proteinGrams.round()}g C ${item.carbsGrams.round()}g G ${item.fatGrams.round()}g',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: SopaipaColors.textSecondary,
                                      fontFeatures: SopaipaTheme.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${item.calories} kcal',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SopaipaColors.textPrimary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Agregar a Hoy',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                                color: SopaipaColors.amber,
                              ),
                              onPressed: () => _logSingleItem(item),
                            ),
                            IconButton(
                              tooltip: 'Quitar del menú',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: SopaipaColors.textSecondary,
                              ),
                              onPressed: () =>
                                  mealPlans.removeItem(plan.id, item.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _DayMacroPill extends StatelessWidget {
  const _DayMacroPill({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  final String label;
  final double value;
  final int goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final safeGoal = goal <= 0 ? 1 : goal;
    final progress = (value / safeGoal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: SopaipaColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${value.round()} / ${goal}g',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
            fontFeatures: SopaipaTheme.tabularNums,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: SopaipaRadii.bar,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: SopaipaColors.track,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _ManagePlansSheet extends StatelessWidget {
  const _ManagePlansSheet({
    required this.profile,
    required this.onSaveCopy,
  });

  final UserProfile profile;
  final Future<void> Function(MealPlan source) onSaveCopy;

  Future<void> _createEmpty(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nuevo menú vacío'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nombre del menú',
            hintText: 'Ej. Menú de invierno',
          ),
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Crear',
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<MealPlanProvider>().createEmptySavedPlan(
          name: name,
          profile: profile,
          activate: true,
        );
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _rename(BuildContext context, MealPlan plan) async {
    final controller = TextEditingController(text: plan.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Renombrar menú'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nuevo nombre'),
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Guardar',
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<MealPlanProvider>().renamePlan(plan.id, name);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MealPlanProvider>();
    final plans = provider.plans;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Mis menús semanales',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Elige el menú recomendado o reutiliza cualquiera de tus menús guardados.',
              style: TextStyle(
                fontSize: 12,
                color: SopaipaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: plans.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (ctx, index) {
                  final plan = plans[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: plan.isActive
                          ? SopaipaColors.inputFill
                          : Colors.transparent,
                      borderRadius: SopaipaRadii.card,
                      border: Border.all(
                        color: plan.isActive
                            ? SopaipaColors.amber
                            : SopaipaColors.border,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plan.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: SopaipaColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${plan.isRecommended ? 'Recomendado' : 'Guardado'} · ${plan.targetCaloriesSnapshot} kcal · ${plan.items.length} comidas',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: SopaipaColors.textSecondary,
                                      fontFeatures: SopaipaTheme.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (plan.isActive)
                              const Text(
                                'Activo',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: SopaipaColors.amber,
                                ),
                              )
                            else
                              SecondaryButton(
                                label: 'Reusar',
                                height: 32,
                                onPressed: () async {
                                  await provider.selectActivePlan(plan.id);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            SecondaryButton(
                              label: 'Duplicar',
                              ghost: true,
                              height: 30,
                              onPressed: () {
                                Navigator.of(context).pop();
                                onSaveCopy(plan);
                              },
                            ),
                            if (!plan.isRecommended) ...[
                              SecondaryButton(
                                label: 'Renombrar',
                                ghost: true,
                                height: 30,
                                onPressed: () => _rename(context, plan),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Eliminar menú',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: SopaipaColors.warning,
                                ),
                                onPressed: () =>
                                    provider.deleteSavedPlan(plan.id),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            AmberGlowButton(
              expand: true,
              icon: Icons.add,
              label: 'Crear nuevo menú vacío',
              onPressed: () => _createEmpty(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealPlanItemDialog extends StatefulWidget {
  const _MealPlanItemDialog({
    required this.planId,
    required this.dayOfWeek,
    required this.mealType,
    required this.nextSortOrder,
    this.existing,
  });

  final String planId;
  final int dayOfWeek;
  final MealType mealType;
  final int nextSortOrder;
  final MealPlanItem? existing;

  @override
  State<_MealPlanItemDialog> createState() => _MealPlanItemDialogState();
}

class _MealPlanItemDialogState extends State<_MealPlanItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _servingController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _servingController = TextEditingController(
      text: e?.servingLabel ?? '1 porción',
    );
    _caloriesController = TextEditingController(
      text: e == null ? '' : e.calories.toString(),
    );
    _proteinController = TextEditingController(
      text: e == null ? '0' : e.proteinGrams.toStringAsFixed(0),
    );
    _carbsController = TextEditingController(
      text: e == null ? '0' : e.carbsGrams.toStringAsFixed(0),
    );
    _fatController = TextEditingController(
      text: e == null ? '0' : e.fatGrams.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  double _parseDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

  void _fillFromCustomFood(CustomFood food) {
    setState(() {
      _nameController.text = food.name;
      _servingController.text = food.servingLabel;
      _caloriesController.text = food.calories.toString();
      _proteinController.text = food.proteinGrams.toStringAsFixed(0);
      _carbsController.text = food.carbsGrams.toStringAsFixed(0);
      _fatController.text = food.fatGrams.toStringAsFixed(0);
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final item = MealPlanItem(
      id: widget.existing?.id ?? '',
      planId: widget.planId,
      dayOfWeek: widget.dayOfWeek,
      mealType: widget.mealType,
      name: _nameController.text.trim(),
      servingLabel: _servingController.text.trim().isEmpty
          ? '1 porción'
          : _servingController.text.trim(),
      calories: int.parse(_caloriesController.text.trim()),
      proteinGrams: _parseDouble(_proteinController.text),
      carbsGrams: _parseDouble(_carbsController.text),
      fatGrams: _parseDouble(_fatController.text),
      sortOrder: widget.existing?.sortOrder ?? widget.nextSortOrder,
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final customFoods = context.watch<DailyLogProvider>().customFoods;
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Editar plato' : 'Agregar a ${widget.mealType.label}',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isEditing && customFoods.isNotEmpty) ...[
                const Text(
                  'Usar uno de mis alimentos:',
                  style: TextStyle(
                    fontSize: 11,
                    color: SopaipaColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: customFoods.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, idx) {
                      final food = customFoods[idx];
                      return ActionChip(
                        label: Text(food.name),
                        onPressed: () => _fillFromCustomFood(food),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Plato'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calorías',
                        suffixText: 'kcal',
                      ),
                      validator: (v) {
                        final cal = int.tryParse((v ?? '').trim());
                        if (cal == null || cal < 0 || cal > 5000) {
                          return 'Inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _servingController,
                      decoration: const InputDecoration(labelText: 'Porción'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _proteinController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Prot.',
                        suffixText: 'g',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      controller: _carbsController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Carbos',
                        suffixText: 'g',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      controller: _fatController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Grasas',
                        suffixText: 'g',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        SecondaryButton(
          label: 'Cancelar',
          ghost: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AmberGlowButton(
          compact: true,
          label: isEditing ? 'Guardar' : 'Agregar',
          onPressed: _save,
        ),
      ],
    );
  }
}
