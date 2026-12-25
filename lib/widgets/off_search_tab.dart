import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_models.dart';
import '../models/off_product.dart';
import '../models/progress_models.dart';
import '../providers/daily_log_provider.dart';
import '../services/open_food_facts_service.dart';
import '../theme/sopaipa_theme.dart';
import 'sopaipa_buttons.dart';

class OffSearchTab extends StatefulWidget {
  const OffSearchTab({
    super.key,
    required this.mealType,
    required this.scrollController,
    required this.onAdded,
    this.service,
  });

  final MealType mealType;
  final ScrollController scrollController;
  final ValueChanged<SopaipillaUnlockEvent?> onAdded;
  final OpenFoodFactsService? service;

  @override
  State<OffSearchTab> createState() => _OffSearchTabState();
}

class _OffSearchTabState extends State<OffSearchTab> {
  final _searchController = TextEditingController();
  late final OpenFoodFactsService _service;

  Timer? _debounce;
  List<OffProduct> _results = const [];
  bool _isSearching = false;
  String? _errorMessage;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OpenFoodFactsService();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _results = const [];
        _isSearching = false;
        _errorMessage = null;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 450), () {
      _runSearch(trimmed);
    });
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;

    final token = ++_requestToken;
    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final items = await _service.searchProducts(trimmed);
      if (!mounted || token != _requestToken) return;
      setState(() {
        _results = items;
        _isSearching = false;
      });
    } on OpenFoodFactsException catch (e) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _results = const [];
        _isSearching = false;
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _openProductDetail(OffProduct product) async {
    final result = await showDialog<_OffAddSelection>(
      context: context,
      builder: (_) => _OffProductDetailDialog(
        product: product,
        mealLabel: widget.mealType.label,
      ),
    );
    if (result == null || !mounted) return;

    final event = await context.read<DailyLogProvider>().addFromOffProduct(
          product: product,
          mealType: widget.mealType,
          grams: result.grams,
          saveToCustomFoods: result.saveToCustomFoods,
        );
    widget.onAdded(event);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DailyLogProvider>();
    final query = _searchController.text.trim();
    final showingRecents = query.length < 2;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: _runSearch,
            decoration: InputDecoration(
              hintText: 'Buscar en Open Food Facts...',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () {
                        _searchController.clear();
                        _onQueryChanged('');
                      },
                    ),
            ),
          ),
        ),
        if (_isSearching)
          const LinearProgressIndicator(minHeight: 2)
        else
          const Divider(height: 1),
        Expanded(
          child: _buildBody(provider, showingRecents),
        ),
      ],
    );
  }

  Widget _buildBody(DailyLogProvider provider, bool showingRecents) {
    if (showingRecents) {
      final recents = provider.recentOffProducts;
      if (recents.isEmpty) {
        return const Center(
          child: Text(
            'Escribe 2+ letras para buscar productos.',
            style: TextStyle(
              color: SopaipaColors.textSecondary,
              fontSize: 13,
            ),
          ),
        );
      }

      return ListView.separated(
        controller: widget.scrollController,
        itemCount: recents.length + 1,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Text(
                'RECIENTES OFFLINE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: SopaipaColors.textSecondary,
                ),
              ),
            );
          }

          final product = recents[index - 1];
          return _OffProductTile(
            product: product,
            onTap: () => _openProductDetail(product),
            trailing: IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.close,
                size: 16,
                color: SopaipaColors.textSecondary,
              ),
              onPressed: () => provider.deleteRecentOffProduct(product.code),
            ),
          );
        },
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: SopaipaColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Reintentar',
                icon: Icons.refresh,
                onPressed: () => _runSearch(_searchController.text),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isSearching && _results.isEmpty) {
      return Center(
        child: Text(
          'Sin resultados para "${_searchController.text.trim()}".',
          style: const TextStyle(
            color: SopaipaColors.textSecondary,
            fontSize: 13,
          ),
        ),
      );
    }

    return ListView.separated(
      controller: widget.scrollController,
      itemCount: _results.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final product = _results[index];
        return _OffProductTile(
          product: product,
          onTap: () => _openProductDetail(product),
          trailing: const Icon(
            Icons.chevron_right,
            size: 18,
            color: SopaipaColors.textSecondary,
          ),
        );
      },
    );
  }
}

class _OffProductTile extends StatelessWidget {
  const _OffProductTile({
    required this.product,
    required this.onTap,
    required this.trailing,
  });

  final OffProduct product;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final brandText = product.brand == null ? '' : '${product.brand} · ';

    return ListTile(
      dense: true,
      leading: _ProductThumbnail(imageUrl: product.imageUrl),
      title: Text(
        product.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '$brandText${product.kcalPer100g.round()} kcal/100g · P ${product.proteinPer100g.toStringAsFixed(1)}g C ${product.carbsPer100g.toStringAsFixed(1)}g G ${product.fatPer100g.toStringAsFixed(1)}g',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          color: SopaipaColors.textSecondary,
          fontFeatures: SopaipaTheme.tabularNums,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: SopaipaColors.inputFill,
        borderRadius: SopaipaRadii.control,
        border: Border.all(color: SopaipaColors.border, width: 1),
      ),
      child: const Icon(
        Icons.restaurant_outlined,
        size: 16,
        color: SopaipaColors.textSecondary,
      ),
    );

    if (imageUrl == null) return fallback;

    return ClipRRect(
      borderRadius: SopaipaRadii.control,
      child: Image.network(
        imageUrl!,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _OffAddSelection {
  const _OffAddSelection({
    required this.grams,
    required this.saveToCustomFoods,
  });

  final double grams;
  final bool saveToCustomFoods;
}

class _OffProductDetailDialog extends StatefulWidget {
  const _OffProductDetailDialog({
    required this.product,
    required this.mealLabel,
  });

  final OffProduct product;
  final String mealLabel;

  @override
  State<_OffProductDetailDialog> createState() =>
      _OffProductDetailDialogState();
}

class _OffProductDetailDialogState extends State<_OffProductDetailDialog> {
  late final TextEditingController _gramsController;
  bool _saveToCustomFoods = false;

  @override
  void initState() {
    super.initState();
    final initialGrams = widget.product.servingQuantityGrams != null &&
            widget.product.servingQuantityGrams! > 0
        ? widget.product.servingQuantityGrams!
        : 100.0;
    _gramsController = TextEditingController(
      text: initialGrams == initialGrams.roundToDouble()
          ? initialGrams.toInt().toString()
          : initialGrams.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  double get _currentGrams {
    final parsed =
        double.tryParse(_gramsController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 0;
    return parsed;
  }

  void _setGrams(double value) {
    _gramsController.text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final grams = _currentGrams;
    final kcal = p.caloriesForGrams(grams);
    final protein = p.proteinForGrams(grams);
    final carbs = p.carbsForGrams(grams);
    final fat = p.fatForGrams(grams);
    final fiber = p.fiberForGrams(grams);
    final sugars = p.sugarsForGrams(grams);
    final salt = p.saltForGrams(grams);

    const presets = <double>[25, 50, 100, 150, 200];

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.name,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          if (p.brand != null)
            Text(
              p.brand!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: SopaipaColors.textSecondary,
              ),
            ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _gramsController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Cantidad',
                suffixText: 'g',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (p.servingQuantityGrams != null &&
                    p.servingQuantityGrams! > 0)
                  ActionChip(
                    label: Text(
                      p.servingSizeLabel ??
                          '${p.servingQuantityGrams!.round()} g',
                    ),
                    onPressed: () => _setGrams(p.servingQuantityGrams!),
                  ),
                ...presets.map(
                  (g) => ActionChip(
                    label: Text('${g.toInt()} g'),
                    onPressed: () => _setGrams(g),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              '$kcal kcal',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: SopaipaColors.textPrimary,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
            const SizedBox(height: 8),
            _NutrientRow(
              label: 'Proteína',
              value: '${protein.toStringAsFixed(1)} g',
            ),
            _NutrientRow(
              label: 'Carbohidratos',
              value: '${carbs.toStringAsFixed(1)} g',
            ),
            _NutrientRow(
              label: 'Grasas',
              value: '${fat.toStringAsFixed(1)} g',
            ),
            if (fiber != null)
              _NutrientRow(
                label: 'Fibra',
                value: '${fiber.toStringAsFixed(1)} g',
              ),
            if (sugars != null)
              _NutrientRow(
                label: 'Azúcares',
                value: '${sugars.toStringAsFixed(1)} g',
              ),
            if (salt != null)
              _NutrientRow(
                label: 'Sal',
                value: '${salt.toStringAsFixed(2)} g',
              ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _saveToCustomFoods,
              title: const Text(
                'Guardar en Mis alimentos',
                style: TextStyle(fontSize: 13),
              ),
              onChanged: (val) =>
                  setState(() => _saveToCustomFoods = val ?? false),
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
          label: 'Agregar',
          onPressed: grams <= 0
              ? null
              : () => Navigator.of(context).pop(
                    _OffAddSelection(
                      grams: grams,
                      saveToCustomFoods: _saveToCustomFoods,
                    ),
                  ),
        ),
      ],
    );
  }
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: SopaipaColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SopaipaColors.textPrimary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}
