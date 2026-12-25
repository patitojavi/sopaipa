import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_models.dart';
import '../providers/daily_log_provider.dart';
import '../theme/sopaipa_theme.dart';
import 'off_search_tab.dart';
import 'sopaipa_buttons.dart';

class AddFoodSheet extends StatefulWidget {
  const AddFoodSheet({
    super.key,
    required this.mealType,
  });

  final MealType mealType;

  @override
  State<AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<AddFoodSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _servingController = TextEditingController(text: '1 porción');
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController(text: '0');
  final _carbsController = TextEditingController(text: '0');
  final _fatController = TextEditingController(text: '0');
  final _quantityController = TextEditingController(text: '1');
  final _searchController = TextEditingController();

  bool _saveToCustomFoods = false;
  bool _favoritesOnly = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _quantityController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  double _parseDouble(String text, {double fallback = 0}) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return fallback;
    return double.tryParse(normalized) ?? fallback;
  }

  int? _parseInt(String text) => int.tryParse(text.trim());

  Future<void> _submitManual() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final quantity = _parseDouble(_quantityController.text, fallback: 1.0);
      final event = await context.read<DailyLogProvider>().addManualFoodLog(
            mealType: widget.mealType,
            name: _nameController.text,
            servingLabel: _servingController.text,
            calories: _parseInt(_caloriesController.text)!,
            proteinGrams: _parseDouble(_proteinController.text),
            carbsGrams: _parseDouble(_carbsController.text),
            fatGrams: _parseDouble(_fatController.text),
            quantity: quantity <= 0 ? 1.0 : quantity,
            saveToCustomFoods: _saveToCustomFoods,
          );
      if (mounted) Navigator.of(context).pop(event);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickCustomFood(CustomFood food) async {
    final quantity = await showDialog<double>(
      context: context,
      builder: (_) => _QuantityPickerDialog(food: food),
    );
    if (quantity == null || !mounted) return;

    final event = await context.read<DailyLogProvider>().addFromCustomFood(
          food: food,
          mealType: widget.mealType,
          quantity: quantity,
        );
    if (mounted) Navigator.of(context).pop(event);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DailyLogProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final filteredFoods = provider.customFoods.where((food) {
      if (_favoritesOnly && !food.isFavorite) return false;
      if (query.isEmpty) return true;
      final brand = (food.brand ?? '').toLowerCase();
      return food.name.toLowerCase().contains(query) || brand.contains(query);
    }).toList();

    return DefaultTabController(
      length: 3,
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.mealType.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: SopaipaColors.textPrimary,
                        ),
                      ),
                    ),
                    SquircleActionButton(
                      icon: Icons.close,
                      ghost: true,
                      size: 40,
                      iconSize: 18,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Buscar'),
                  Tab(text: 'Manual'),
                  Tab(text: 'Guardados'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    OffSearchTab(
                      mealType: widget.mealType,
                      scrollController: scrollController,
                      onAdded: (event) {
                        if (mounted) Navigator.of(context).pop(event);
                      },
                    ),
                    Form(
                      key: _formKey,
                      child: ListView(
                        controller: scrollController,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          MediaQuery.of(context).viewInsets.bottom + 24,
                        ),
                        children: [
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Alimento o plato',
                              hintText: 'Ej. Pan con palta',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Requerido';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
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
                                  validator: (value) {
                                    final cal = _parseInt(value ?? '');
                                    if (cal == null || cal < 0 || cal > 5000) {
                                      return 'Inválido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _quantityController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Porciones',
                                  ),
                                  validator: (value) {
                                    final q = _parseDouble(
                                      value ?? '',
                                      fallback: -1,
                                    );
                                    if (q <= 0 || q > 50) {
                                      return 'Inválido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _servingController,
                            decoration: const InputDecoration(
                              labelText: 'Porción',
                              hintText: '100 g, 1 unidad',
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Macros por porción (opcional)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _proteinController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Prot.',
                                    suffixText: 'g',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _carbsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Carbos',
                                    suffixText: 'g',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _fatController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Grasas',
                                    suffixText: 'g',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            value: _saveToCustomFoods,
                            title: const Text('Guardar en Mis alimentos'),
                            onChanged: (val) {
                              setState(() => _saveToCustomFoods = val ?? false);
                            },
                          ),
                          const SizedBox(height: 12),
                          AmberGlowButton(
                            expand: true,
                            label: 'Agregar a ${widget.mealType.label}',
                            isLoading: _isSaving,
                            onPressed: _isSaving ? null : _submitManual,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    hintText: 'Filtrar guardados...',
                                    prefixIcon: Icon(Icons.search, size: 18),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SecondaryButton(
                                label: _favoritesOnly ? '★ Favoritos' : 'Favoritos',
                                onPressed: () => setState(
                                  () => _favoritesOnly = !_favoritesOnly,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: filteredFoods.isEmpty
                              ? Center(
                                  child: Text(
                                    _favoritesOnly
                                        ? 'Sin favoritos.'
                                        : 'Sin alimentos guardados.',
                                    style: const TextStyle(
                                      color: SopaipaColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  controller: scrollController,
                                  itemCount: filteredFoods.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final food = filteredFoods[index];
                                    return ListTile(
                                      dense: true,
                                      title: Text(
                                        food.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${food.servingLabel} · ${food.calories} kcal · P ${food.proteinGrams.round()}g C ${food.carbsGrams.round()}g G ${food.fatGrams.round()}g',
                                        style: const TextStyle(
                                          fontFeatures:
                                              SopaipaTheme.tabularNums,
                                        ),
                                      ),
                                      leading: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          food.isFavorite
                                              ? Icons.star
                                              : Icons.star_border,
                                          size: 18,
                                          color: food.isFavorite
                                              ? SopaipaColors.amber
                                              : SopaipaColors.textSecondary,
                                        ),
                                        onPressed: () =>
                                            provider.toggleFavorite(food),
                                      ),
                                      trailing: const Icon(
                                        Icons.add,
                                        size: 18,
                                        color: SopaipaColors.textSecondary,
                                      ),
                                      onTap: () => _pickCustomFood(food),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuantityPickerDialog extends StatefulWidget {
  const _QuantityPickerDialog({required this.food});

  final CustomFood food;

  @override
  State<_QuantityPickerDialog> createState() => _QuantityPickerDialogState();
}

class _QuantityPickerDialogState extends State<_QuantityPickerDialog> {
  double _quantity = 1.0;

  @override
  Widget build(BuildContext context) {
    final totalCalories = (widget.food.calories * _quantity).round();
    const presets = [0.5, 1.0, 1.5, 2.0, 3.0];

    return AlertDialog(
      title: Text(widget.food.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.food.servingLabel} · ${widget.food.calories} kcal',
            style: const TextStyle(
              color: SopaipaColors.textSecondary,
              fontSize: 12,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((q) {
              final label = q == q.roundToDouble() ? '${q.toInt()}×' : '$q×';
              return ChoiceChip(
                label: Text(label),
                selected: _quantity == q,
                onSelected: (_) => setState(() => _quantity = q),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            '$totalCalories kcal',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: SopaipaColors.textPrimary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: 'Cancelar',
          ghost: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AmberGlowButton(
          compact: true,
          label: 'Agregar',
          onPressed: () => Navigator.of(context).pop(_quantity),
        ),
      ],
    );
  }
}
