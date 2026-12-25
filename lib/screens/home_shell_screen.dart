import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_models.dart';
import '../models/progress_models.dart';
import '../providers/daily_log_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/add_food_sheet.dart';
import '../widgets/calorie_ring_card.dart';
import '../widgets/sopaipa_buttons.dart';
import '../widgets/water_tracker_card.dart';
import 'achievements_screen.dart';
import 'custom_foods_screen.dart';
import 'meal_plans_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';
import 'settings_backup_screen.dart';
import 'weight_progress_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedTabIndex = 0;

  static const _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const _weekdays = [
    'lun',
    'mar',
    'mié',
    'jue',
    'vie',
    'sáb',
    'dom',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final daily = context.read<DailyLogProvider>();
      if (!daily.hasLoaded) {
        daily.loadDay(DateTime.now());
      }
      final profile = context.read<ProfileProvider>().profile;
      final progress = context.read<ProgressProvider>();
      if (profile != null && progress.gamification == null) {
        progress.loadProgress(profile);
      }
      final mealPlans = context.read<MealPlanProvider>();
      if (profile != null && !mealPlans.hasLoaded) {
        mealPlans.loadPlans(profile);
      }
    });
  }

  String _formatDateLabel(DateTime date, bool isToday) {
    final dayMonth =
        '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]}';
    if (isToday) return 'Hoy · $dayMonth';
    final weekday = _weekdays[date.weekday - 1];
    return '$weekday · $dayMonth';
  }

  Future<void> _handleSopaipillaEvent(SopaipillaUnlockEvent? event) async {
    if (event == null || !mounted) return;
    final profile = context.read<ProfileProvider>().profile;
    if (profile != null) {
      await context.read<ProgressProvider>().loadProgress(profile);
    }
    if (!mounted) return;

    if (event.isFirstUnlock) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Logro oculto desbloqueado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alma de Sopaipilla',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: SopaipaColors.amber,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${event.newTotal}',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: SopaipaColors.textPrimary,
                  fontFeatures: SopaipaTheme.tabularNums,
                ),
              ),
              Text(
                event.newTotal == 1
                    ? 'sopaipilla registrada para siempre'
                    : 'sopaipillas registradas para siempre',
                style: const TextStyle(
                  fontSize: 12,
                  color: SopaipaColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            AmberGlowButton(
              compact: true,
              label: 'Continuar',
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Alma de Sopaipilla · ${event.newTotal} sopaipillas acumuladas',
          ),
        ),
      );
    }
  }

  Future<void> _openAddFoodSheet(MealType mealType) async {
    final event = await showModalBottomSheet<SopaipillaUnlockEvent?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SopaipaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: SopaipaRadii.cardRadius),
        side: BorderSide(color: SopaipaColors.border, width: 1),
      ),
      builder: (_) => AddFoodSheet(mealType: mealType),
    );
    await _handleSopaipillaEvent(event);
  }

  Future<void> _openEditEntryDialog(FoodLogEntry entry) async {
    final event = await showDialog<SopaipillaUnlockEvent?>(
      context: context,
      builder: (_) => _EditFoodLogDialog(entry: entry),
    );
    await _handleSopaipillaEvent(event);
  }

  Future<void> _pickDate(DateTime current) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(today) ? today : current,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null && mounted) {
      await context.read<DailyLogProvider>().loadDay(picked);
    }
  }

  void _onTabSelected(int index) {
    setState(() => _selectedTabIndex = index);
    final profile = context.read<ProfileProvider>().profile;
    if (profile == null) return;
    if (index == 1) {
      context.read<MealPlanProvider>().loadPlans(profile);
    } else if (index == 2 || index == 3) {
      context.read<ProgressProvider>().loadProgress(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    if (profile == null) {
      return const OnboardingScreen();
    }

    final daily = context.watch<DailyLogProvider>();

    final body = switch (_selectedTabIndex) {
      1 => const MealPlansScreen(),
      2 => const WeightProgressScreen(),
      3 => const AchievementsScreen(),
      4 => const ProfileScreen(),
      _ => RefreshIndicator(
          color: SopaipaColors.amber,
          backgroundColor: SopaipaColors.surface,
          onRefresh: () => daily.loadDay(daily.selectedDate),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _DateSelectorBar(
                label: _formatDateLabel(daily.selectedDate, daily.isToday),
                isToday: daily.isToday,
                onPrevious: daily.previousDay,
                onNext: daily.isToday ? null : daily.nextDay,
                onPickDate: () => _pickDate(daily.selectedDate),
                onJumpToday: () => daily.loadDay(DateTime.now()),
              ),
              const SizedBox(height: 12),
              CalorieRingCard(
                consumedCalories: daily.totalCalories,
                goalCalories: profile.dailyCalorieGoal,
                proteinGrams: daily.totalProtein,
                proteinGoal: profile.proteinGramsGoal,
                carbsGrams: daily.totalCarbs,
                carbsGoal: profile.carbsGramsGoal,
                fatGrams: daily.totalFat,
                fatGoal: profile.fatGramsGoal,
              ),
              const SizedBox(height: 12),
              WaterTrackerCard(
                glasses: daily.waterGlasses,
                goalGlasses: profile.dailyWaterGoalGlasses,
                onIncrement: daily.incrementWater,
                onDecrement: daily.decrementWater,
              ),
              if (daily.compactedSummary != null) ...[
                const SizedBox(height: 12),
                FlatCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text(
                    'Día compactado: ${daily.compactedSummary!.foodEntriesCount} comidas resumidas (${daily.compactedSummary!.totalCalories} kcal).',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SopaipaColors.textSecondary,
                      fontFeatures: SopaipaTheme.tabularNums,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  const Text(
                    'Comidas',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${daily.entries.length} ítems',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SopaipaColors.textSecondary,
                      fontFeatures: SopaipaTheme.tabularNums,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...MealType.values.map((mealType) {
                final items = daily.entriesForMeal(mealType);
                final mealCalories = daily.caloriesForMeal(mealType);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MealSectionCard(
                    mealType: mealType,
                    totalCalories: mealCalories,
                    entries: items,
                    onAdd: () => _openAddFoodSheet(mealType),
                    onEditEntry: _openEditEntryDialog,
                    onDeleteEntry: (id) => daily.deleteFoodLog(id),
                  ),
                );
              }),
            ],
          ),
        ),
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const Text(
              'Sopaipillapp',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: SopaipaColors.textPrimary,
              ),
            ),
            if (profile.name.isNotEmpty) ...[
              const SizedBox(width: 8),
              TactilePress(
                onTap: () => _onTabSelected(4),
                child: Text(
                  '/ ${profile.name}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: SopaipaColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          SquircleActionButton(
            tooltip: 'Mis alimentos',
            icon: Icons.bookmark_border,
            size: 40,
            iconSize: 18,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CustomFoodsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          SquircleActionButton(
            tooltip: 'Ajustes y respaldos',
            icon: Icons.settings_outlined,
            size: 40,
            iconSize: 18,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsBackupScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: body,
      bottomNavigationBar: _TechnicalTabBar(
        selectedIndex: _selectedTabIndex,
        onSelected: _onTabSelected,
      ),
    );
  }
}

class _TechnicalTabBar extends StatelessWidget {
  const _TechnicalTabBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (icon: Icons.today_outlined, label: 'Hoy'),
    (icon: Icons.restaurant_menu_outlined, label: 'Menú'),
    (icon: Icons.monitor_weight_outlined, label: 'Peso'),
    (icon: Icons.emoji_events_outlined, label: 'Logros'),
    (icon: Icons.person_outline, label: 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: SopaipaColors.background,
        border: Border(top: BorderSide(color: SopaipaColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 54,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final selected = index == selectedIndex;
              final fg = selected
                  ? SopaipaColors.textPrimary
                  : SopaipaColors.textSecondary;

              return Expanded(
                child: TactilePress(
                  onTap: () => onSelected(index),
                  child: Column(
                    children: [
                      Container(
                        height: 2,
                        width: 28,
                        color: selected
                            ? SopaipaColors.amber
                            : Colors.transparent,
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.icon,
                              size: 19,
                              color: selected
                                  ? SopaipaColors.amber
                                  : SopaipaColors.textSecondary,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: fg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _DateSelectorBar extends StatelessWidget {
  const _DateSelectorBar({
    required this.label,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
    required this.onJumpToday,
  });

  final String label;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPickDate;
  final VoidCallback onJumpToday;

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          SquircleActionButton(
            tooltip: 'Día anterior',
            icon: Icons.chevron_left,
            ghost: true,
            onPressed: onPrevious,
            size: 40,
            iconSize: 20,
          ),
          Expanded(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TactilePress(
                    onTap: onPickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SopaipaColors.textPrimary,
                          fontFeatures: SopaipaTheme.tabularNums,
                        ),
                      ),
                    ),
                  ),
                  if (!isToday)
                    SecondaryButton(
                      label: 'Hoy',
                      ghost: true,
                      height: 32,
                      onPressed: onJumpToday,
                    ),
                ],
              ),
            ),
          ),
          SquircleActionButton(
            tooltip: 'Día siguiente',
            icon: Icons.chevron_right,
            ghost: true,
            onPressed: onNext,
            size: 40,
            iconSize: 20,
          ),
        ],
      ),
    );
  }
}

class _MealSectionCard extends StatelessWidget {
  const _MealSectionCard({
    required this.mealType,
    required this.totalCalories,
    required this.entries,
    required this.onAdd,
    required this.onEditEntry,
    required this.onDeleteEntry,
  });

  final MealType mealType;
  final int totalCalories;
  final List<FoodLogEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<FoodLogEntry> onEditEntry;
  final ValueChanged<String> onDeleteEntry;

  String _quantityLabel(FoodLogEntry entry) {
    final q = entry.quantity == entry.quantity.roundToDouble()
        ? entry.quantity.toInt().toString()
        : entry.quantity.toString();
    return entry.quantity == 1.0
        ? entry.servingLabel
        : '$q × ${entry.servingLabel}';
  }

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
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
                        '$totalCalories kcal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: entries.isNotEmpty
                              ? SopaipaColors.textPrimary
                              : SopaipaColors.textSecondary,
                          fontFeatures: SopaipaTheme.tabularNums,
                        ),
                      ),
                    ],
                  ),
                ),
                SquircleActionButton(
                  tooltip: 'Agregar a ${mealType.label}',
                  icon: Icons.add,
                  primary: entries.isEmpty,
                  size: 40,
                  iconSize: 18,
                  onPressed: onAdd,
                ),
              ],
            ),
          ),
          for (final entry in entries) ...[
            const Divider(height: 1),
            InkWell(
              onTap: () => onEditEntry(entry),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: SopaipaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_quantityLabel(entry)} · P ${entry.proteinGrams.round()}g · C ${entry.carbsGrams.round()}g · G ${entry.fatGrams.round()}g',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SopaipaColors.textSecondary,
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${entry.calories} kcal',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SopaipaColors.textPrimary,
                        fontFeatures: SopaipaTheme.tabularNums,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Eliminar registro',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: SopaipaColors.textSecondary,
                      ),
                      onPressed: () => onDeleteEntry(entry.id),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EditFoodLogDialog extends StatefulWidget {
  const _EditFoodLogDialog({required this.entry});

  final FoodLogEntry entry;

  @override
  State<_EditFoodLogDialog> createState() => _EditFoodLogDialogState();
}

class _EditFoodLogDialogState extends State<_EditFoodLogDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _caloriesController;
  late final double _baseCaloriesPerUnit;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    final safeQty = e.quantity <= 0 ? 1.0 : e.quantity;
    _baseCaloriesPerUnit = e.calories / safeQty;
    _nameController = TextEditingController(text: e.name);
    _quantityController = TextEditingController(
      text: e.quantity == e.quantity.roundToDouble()
          ? e.quantity.toInt().toString()
          : e.quantity.toString(),
    );
    _caloriesController = TextEditingController(text: e.calories.toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  void _onQuantityChanged(String value) {
    final qty = double.tryParse(value.trim().replaceAll(',', '.'));
    if (qty != null && qty > 0) {
      _caloriesController.text = (_baseCaloriesPerUnit * qty).round().toString();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final qty =
        double.parse(_quantityController.text.trim().replaceAll(',', '.'));
    final cals = int.parse(_caloriesController.text.trim());
    final event = await context.read<DailyLogProvider>().updateFoodLogEntry(
          entry: widget.entry,
          name: _nameController.text,
          quantity: qty,
          totalCalories: cals,
        );
    if (mounted) Navigator.of(context).pop(event);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar registro'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Alimento'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requerido' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: _onQuantityChanged,
                    decoration: const InputDecoration(labelText: 'Porciones'),
                    validator: (v) {
                      final q =
                          double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                      if (q == null || q <= 0 || q > 50) return 'Inválido';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _caloriesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total',
                      suffixText: 'kcal',
                    ),
                    validator: (v) {
                      final c = int.tryParse((v ?? '').trim());
                      if (c == null || c < 0 || c > 10000) return 'Inválido';
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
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
          label: 'Guardar',
          onPressed: _save,
        ),
      ],
    );
  }
}
