import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/profile_provider.dart';
import '../services/calorie_calculator.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initialProfile,
  });

  final UserProfile? initialProfile;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _targetWeightController;
  late final TextEditingController _heightController;

  late BiologicalSex _sex;
  late ActivityLevel _activityLevel;
  late GoalPace _goalPace;

  late int _proteinPct;
  late int _carbsPct;
  late int _fatPct;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameController = TextEditingController(text: p?.name ?? '');
    _ageController = TextEditingController(text: (p?.age ?? 28).toString());
    _weightController = TextEditingController(
      text: (p?.weightKg ?? 78.0).toStringAsFixed(1),
    );
    _targetWeightController = TextEditingController(
      text: (p?.targetWeightKg ?? 72.0).toStringAsFixed(1),
    );
    _heightController = TextEditingController(
      text: (p?.heightCm ?? 175.0).toStringAsFixed(0),
    );

    _sex = p?.sex ?? BiologicalSex.male;
    _activityLevel = p?.activityLevel ?? ActivityLevel.light;
    _goalPace = p?.goalPace ?? GoalPace.recommended;

    _proteinPct = p?.proteinPct ?? 30;
    _carbsPct = p?.carbsPct ?? 40;
    _fatPct = p?.fatPct ?? 30;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  double? _parseDouble(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  int? _parseInt(String value) => int.tryParse(value.trim());

  CalorieCalculationResult? _currentCalculation() {
    final age = _parseInt(_ageController.text);
    final weight = _parseDouble(_weightController.text);
    final height = _parseDouble(_heightController.text);

    if (age == null ||
        weight == null ||
        height == null ||
        age < 14 ||
        age > 110 ||
        weight < 30 ||
        weight > 350 ||
        height < 100 ||
        height > 250) {
      return null;
    }

    return CalorieCalculator.calculate(
      sex: _sex,
      weightKg: weight,
      heightCm: height,
      age: age,
      activityLevel: _activityLevel,
      goalPace: _goalPace,
      proteinPct: _proteinPct,
      carbsPct: _carbsPct,
      fatPct: _fatPct,
    );
  }

  int get _macroSum => _proteinPct + _carbsPct + _fatPct;

  ({String message, GoalPace suggested})? _goalMismatch() {
    final weight = _parseDouble(_weightController.text);
    final target = _parseDouble(_targetWeightController.text);
    if (weight == null || target == null) return null;

    final diff = target - weight;
    if (diff > 0.5 && _goalPace.dailyDeficit >= 0) {
      return (
        message:
            'Tu peso meta es mayor al actual (+${diff.toStringAsFixed(1)} kg), pero elegiste déficit o mantenimiento.',
        suggested: GoalPace.gainGentle,
      );
    }
    if (diff < -0.5 && _goalPace.dailyDeficit <= 0) {
      return (
        message:
            'Tu peso meta es menor al actual (${diff.toStringAsFixed(1)} kg), pero elegiste superávit o mantenimiento.',
        suggested: GoalPace.recommended,
      );
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_macroSum != 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los macronutrientes deben sumar 100%.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await context.read<ProfileProvider>().createOrUpdateProfile(
            name: _nameController.text,
            sex: _sex,
            age: _parseInt(_ageController.text)!,
            weightKg: _parseDouble(_weightController.text)!,
            targetWeightKg: _parseDouble(_targetWeightController.text)!,
            heightCm: _parseDouble(_heightController.text)!,
            activityLevel: _activityLevel,
            goalPace: _goalPace,
            proteinPct: _proteinPct,
            carbsPct: _carbsPct,
            fatPct: _fatPct,
          );
      if (mounted && widget.initialProfile != null) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final calc = _currentCalculation();
    final mismatch = _goalMismatch();
    final isEditing = widget.initialProfile != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Perfil y meta' : 'Configuración inicial'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          onChanged: () => setState(() {}),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              const Text(
                'Datos corporales',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SopaipaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              FlatCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre (opcional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<BiologicalSex>(
                      segments: BiologicalSex.values
                          .map(
                            (s) => ButtonSegment<BiologicalSex>(
                              value: s,
                              label: Text(s.label),
                            ),
                          )
                          .toList(),
                      selected: {_sex},
                      onSelectionChanged: (selection) {
                        setState(() => _sex = selection.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ageController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Edad',
                              suffixText: 'años',
                            ),
                            validator: (v) {
                              final age = _parseInt(v ?? '');
                              if (age == null || age < 14 || age > 110) {
                                return '14–110';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _heightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Altura',
                              suffixText: 'cm',
                            ),
                            validator: (v) {
                              final h = _parseDouble(v ?? '');
                              if (h == null || h < 100 || h > 250) {
                                return '100–250';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _weightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Peso actual',
                              suffixText: 'kg',
                            ),
                            validator: (v) {
                              final w = _parseDouble(v ?? '');
                              if (w == null || w < 30 || w > 350) {
                                return '30–350';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _targetWeightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Peso meta',
                              suffixText: 'kg',
                            ),
                            validator: (v) {
                              final w = _parseDouble(v ?? '');
                              if (w == null || w < 30 || w > 350) {
                                return '30–350';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Actividad',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SopaipaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              FlatCard(
                child: RadioGroup<ActivityLevel>(
                  groupValue: _activityLevel,
                  onChanged: (val) {
                    if (val != null) setState(() => _activityLevel = val);
                  },
                  child: Column(
                    children: [
                      for (var i = 0; i < ActivityLevel.values.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        RadioListTile<ActivityLevel>(
                          dense: true,
                          value: ActivityLevel.values[i],
                          title: Text(
                            '${ActivityLevel.values[i].label} (×${ActivityLevel.values[i].factor})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            ActivityLevel.values[i].description,
                            style: const TextStyle(
                              fontSize: 11,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Objetivo',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SopaipaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              FlatCard(
                child: RadioGroup<GoalPace>(
                  groupValue: _goalPace,
                  onChanged: (val) {
                    if (val != null) setState(() => _goalPace = val);
                  },
                  child: Column(
                    children: [
                      for (var i = 0; i < GoalPace.values.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        RadioListTile<GoalPace>(
                          dense: true,
                          value: GoalPace.values[i],
                          title: Text(
                            GoalPace.values[i].label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            GoalPace.values[i].description,
                            style: const TextStyle(
                              fontSize: 11,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (mismatch != null) ...[
                const SizedBox(height: 10),
                FlatCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          mismatch.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SopaipaColors.warning,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SecondaryButton(
                        label: 'Alinear',
                        onPressed: () {
                          setState(() => _goalPace = mismatch.suggested);
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              const Text(
                'Macronutrientes',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SopaipaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              FlatCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _MacroSliderRow(
                      label: 'Proteína',
                      percentage: _proteinPct,
                      grams: calc?.proteinGrams,
                      color: SopaipaColors.protein,
                      onChanged: (val) => setState(() => _proteinPct = val),
                    ),
                    const SizedBox(height: 8),
                    _MacroSliderRow(
                      label: 'Carbohidratos',
                      percentage: _carbsPct,
                      grams: calc?.carbsGrams,
                      color: SopaipaColors.carbs,
                      onChanged: (val) => setState(() => _carbsPct = val),
                    ),
                    const SizedBox(height: 8),
                    _MacroSliderRow(
                      label: 'Grasas',
                      percentage: _fatPct,
                      grams: calc?.fatGrams,
                      color: SopaipaColors.fat,
                      onChanged: (val) => setState(() => _fatPct = val),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Suma: $_macroSum%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _macroSum == 100
                                ? SopaipaColors.protein
                                : SopaipaColors.warning,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                        if (_macroSum != 100)
                          SecondaryButton(
                            label: '30 / 40 / 30',
                            ghost: true,
                            onPressed: () {
                              setState(() {
                                _proteinPct = 30;
                                _carbsPct = 40;
                                _fatPct = 30;
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (calc != null) _CaloriePreviewCard(result: calc, sex: _sex),
              const SizedBox(height: 18),
              AmberGlowButton(
                expand: true,
                label: isEditing ? 'Guardar cambios' : 'Guardar y continuar',
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroSliderRow extends StatelessWidget {
  const _MacroSliderRow({
    required this.label,
    required this.percentage,
    required this.grams,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final int percentage;
  final int? grams;
  final Color color;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: SopaipaColors.textPrimary,
              ),
            ),
            Text(
              grams != null ? '$percentage% · $grams g' : '$percentage%',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SopaipaColors.textPrimary,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Slider(
          value: percentage.toDouble(),
          min: 10,
          max: 70,
          divisions: 12,
          activeColor: color,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}

class _CaloriePreviewCard extends StatelessWidget {
  const _CaloriePreviewCard({
    required this.result,
    required this.sex,
  });

  final CalorieCalculationResult result;
  final BiologicalSex sex;

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Meta diaria sugerida (Mifflin-St Jeor)',
            style: TextStyle(
              fontSize: 12,
              color: SopaipaColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontFeatures: SopaipaTheme.tabularNums),
              children: [
                TextSpan(
                  text: '${result.targetCalories}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: SopaipaColors.textPrimary,
                  ),
                ),
                const TextSpan(
                  text: ' kcal / día',
                  style: TextStyle(
                    fontSize: 14,
                    color: SopaipaColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'TMB ${result.bmr.round()} kcal · TDEE ${result.tdee.round()} kcal · P ${result.proteinGrams}g · C ${result.carbsGrams}g · G ${result.fatGrams}g',
            style: const TextStyle(
              fontSize: 12,
              color: SopaipaColors.textSecondary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
          if (result.safetyFloorApplied) ...[
            const SizedBox(height: 8),
            Text(
              'Piso mínimo aplicado: ${result.minSafeCalories} kcal (${sex.label.toLowerCase()}).',
              style: const TextStyle(
                fontSize: 12,
                color: SopaipaColors.warning,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
