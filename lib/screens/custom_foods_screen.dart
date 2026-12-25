import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_models.dart';
import '../providers/daily_log_provider.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';

class CustomFoodsScreen extends StatefulWidget {
  const CustomFoodsScreen({super.key});

  @override
  State<CustomFoodsScreen> createState() => _CustomFoodsScreenState();
}

class _CustomFoodsScreenState extends State<CustomFoodsScreen> {
  final _searchController = TextEditingController();
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({CustomFood? existing}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _CustomFoodDialog(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DailyLogProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final foods = provider.customFoods.where((food) {
      if (_favoritesOnly && !food.isFavorite) return false;
      if (query.isEmpty) return true;
      final brand = (food.brand ?? '').toLowerCase();
      return food.name.toLowerCase().contains(query) || brand.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis alimentos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: AmberGlowButton(
                compact: true,
                icon: Icons.add,
                label: 'Nuevo',
                onPressed: () => _openEditor(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Filtrar por nombre o marca...',
                      prefixIcon: Icon(Icons.search, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SecondaryButton(
                  label: _favoritesOnly ? '★ Favoritos' : 'Favoritos',
                  onPressed: () =>
                      setState(() => _favoritesOnly = !_favoritesOnly),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: foods.isEmpty
                ? Center(
                    child: Text(
                      _favoritesOnly
                          ? 'Sin favoritos.'
                          : 'Sin alimentos propios.',
                      style: const TextStyle(
                        color: SopaipaColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: foods.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      return ListTile(
                        dense: true,
                        leading: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            food.isFavorite ? Icons.star : Icons.star_border,
                            size: 18,
                            color: food.isFavorite
                                ? SopaipaColors.amber
                                : SopaipaColors.textSecondary,
                          ),
                          onPressed: () => provider.toggleFavorite(food),
                        ),
                        title: Text(
                          food.brand == null
                              ? food.name
                              : '${food.name} · ${food.brand}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text(
                          '${food.servingLabel} · ${food.calories} kcal · P ${food.proteinGrams.round()}g C ${food.carbsGrams.round()}g G ${food.fatGrams.round()}g',
                          style: const TextStyle(
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                        onTap: () => _openEditor(existing: food),
                        trailing: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close,
                            size: 16,
                            color: SopaipaColors.textSecondary,
                          ),
                          onPressed: () => provider.deleteCustomFood(food.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CustomFoodDialog extends StatefulWidget {
  const _CustomFoodDialog({this.existing});

  final CustomFood? existing;

  @override
  State<_CustomFoodDialog> createState() => _CustomFoodDialogState();
}

class _CustomFoodDialogState extends State<_CustomFoodDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _servingController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    final f = widget.existing;
    _nameController = TextEditingController(text: f?.name ?? '');
    _brandController = TextEditingController(text: f?.brand ?? '');
    _servingController = TextEditingController(
      text: f?.servingLabel ?? '1 porción',
    );
    _caloriesController = TextEditingController(
      text: f == null ? '' : f.calories.toString(),
    );
    _proteinController = TextEditingController(
      text: f == null ? '0' : f.proteinGrams.toStringAsFixed(0),
    );
    _carbsController = TextEditingController(
      text: f == null ? '0' : f.carbsGrams.toStringAsFixed(0),
    );
    _fatController = TextEditingController(
      text: f == null ? '0' : f.fatGrams.toStringAsFixed(0),
    );
    _isFavorite = f?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _servingController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  double _parseDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<DailyLogProvider>().saveCustomFood(
          id: widget.existing?.id,
          name: _nameController.text,
          brand: _brandController.text,
          servingLabel: _servingController.text,
          calories: int.parse(_caloriesController.text.trim()),
          proteinGrams: _parseDouble(_proteinController.text),
          carbsGrams: _parseDouble(_carbsController.text),
          fatGrams: _parseDouble(_fatController.text),
          isFavorite: _isFavorite,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar alimento' : 'Nuevo alimento'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _brandController,
                decoration: const InputDecoration(
                  labelText: 'Marca o nota (opcional)',
                ),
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
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  'Favorito',
                  style: TextStyle(fontSize: 13),
                ),
                value: _isFavorite,
                onChanged: (val) => setState(() => _isFavorite = val),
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
          label: isEditing ? 'Guardar' : 'Crear',
          onPressed: _save,
        ),
      ],
    );
  }
}
