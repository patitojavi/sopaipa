import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/profile_provider.dart';
import '../services/calorie_calculator.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/nutrition_info_sheets.dart';
import '../widgets/sopaipa_buttons.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initialProfile,
    this.forceWizard = false,
    this.skipGenerationDelay = false,
  });

  final UserProfile? initialProfile;
  final bool forceWizard;
  final bool skipGenerationDelay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _targetWeightController;
  late final TextEditingController _heightController;

  late BiologicalSex _sex;
  late ActivityLevel _activityLevel;
  late GoalPace _goalPace;
  DateTime? _birthDate;
  late int _fallbackAge;

  late int _proteinPct;
  late int _carbsPct;
  late int _fatPct;

  int _step = 0; // 0..4 preguntas, 5 = generando / resumen listo
  bool _isGenerating = false;
  int _generationStage = 0;
  bool _isSaving = false;
  String? _stepError;

  final List<Timer> _generationTimers = [];

  bool get _isWizardMode => widget.initialProfile == null || widget.forceWizard;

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

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameController = TextEditingController(text: p?.name ?? '');
    final initialWeight = p?.weightKg ?? 78.0;
    final initialTarget = p?.targetWeightKg ?? 72.0;
    _weightController = TextEditingController(
      text: initialWeight.toStringAsFixed(1),
    );
    _targetWeightController = TextEditingController(
      text: initialTarget.toStringAsFixed(1),
    );
    _heightController = TextEditingController(
      text: (p?.heightCm ?? 175.0).toStringAsFixed(0),
    );

    _sex = p?.sex ?? BiologicalSex.male;
    _activityLevel = p?.activityLevel ?? ActivityLevel.light;
    _birthDate = p?.birthDate;
    _fallbackAge = p?.age ?? 28;

    final allowed = GoalPace.allowedForWeights(
      currentKg: initialWeight,
      targetKg: initialTarget,
    );
    final initialPace = p?.goalPace ??
        GoalPace.defaultForWeights(
          currentKg: initialWeight,
          targetKg: initialTarget,
        );
    _goalPace = allowed.contains(initialPace)
        ? initialPace
        : GoalPace.defaultForWeights(
            currentKg: initialWeight,
            targetKg: initialTarget,
          );

    _proteinPct = p?.proteinPct ?? 30;
    _carbsPct = p?.carbsPct ?? 40;
    _fatPct = p?.fatPct ?? 30;
  }

  @override
  void dispose() {
    _cancelGenerationTimers();
    _nameController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _cancelGenerationTimers() {
    for (final timer in _generationTimers) {
      timer.cancel();
    }
    _generationTimers.clear();
  }

  double? _parseDouble(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  int _effectiveAge() {
    final bd = _birthDate;
    if (bd == null) return _fallbackAge;
    final now = DateTime.now();
    var years = now.year - bd.year;
    final hasHadBirthday = now.month > bd.month ||
        (now.month == bd.month && now.day >= bd.day);
    if (!hasHadBirthday) years -= 1;
    return years.clamp(14, 110);
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    return '$day ${_months[dt.month - 1]} ${dt.year}';
  }

  List<GoalPace> _allowedPaces() {
    final w = _parseDouble(_weightController.text) ?? 78.0;
    final t = _parseDouble(_targetWeightController.text) ?? w;
    return GoalPace.allowedForWeights(currentKg: w, targetKg: t);
  }

  void _syncGoalPaceWithWeights() {
    final w = _parseDouble(_weightController.text);
    final t = _parseDouble(_targetWeightController.text);
    if (w == null || t == null) return;
    final allowed = GoalPace.allowedForWeights(currentKg: w, targetKg: t);
    if (!allowed.contains(_goalPace)) {
      _goalPace = GoalPace.defaultForWeights(currentKg: w, targetKg: t);
    }
  }

  CalorieCalculationResult? _currentCalculation() {
    final age = _effectiveAge();
    final weight = _parseDouble(_weightController.text);
    final height = _parseDouble(_heightController.text);

    if (age < 14 ||
        age > 110 ||
        weight == null ||
        height == null ||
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

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 14, now.month, now.day);
    final minDate = DateTime(1920, 1, 1);
    final fallbackDate = DateTime(now.year - _fallbackAge, 6, 15);
    final initial = _birthDate ??
        (fallbackDate.isAfter(maxDate) ? maxDate : fallbackDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(minDate)
          ? minDate
          : (initial.isAfter(maxDate) ? maxDate : initial),
      firstDate: minDate,
      lastDate: maxDate,
      helpText: 'Fecha de cumpleaños',
    );
    if (picked != null && mounted) {
      setState(() {
        _birthDate = DateTime(picked.year, picked.month, picked.day);
        _fallbackAge = _effectiveAge();
        _stepError = null;
      });
    }
  }

  void _applyMacroPreset(int protein, int carbs, int fat) {
    setState(() {
      _proteinPct = protein;
      _carbsPct = carbs;
      _fatPct = fat;
      _stepError = null;
    });
  }

  bool _validateCurrentWizardStep() {
    setState(() => _stepError = null);
    if (_step == 1) {
      final h = _parseDouble(_heightController.text);
      final w = _parseDouble(_weightController.text);
      final t = _parseDouble(_targetWeightController.text);
      if (h == null || h < 100 || h > 250) {
        setState(() => _stepError = 'Ingresa una altura entre 100 y 250 cm.');
        return false;
      }
      if (w == null || w < 30 || w > 350) {
        setState(() => _stepError = 'Ingresa un peso actual entre 30 y 350 kg.');
        return false;
      }
      if (t == null || t < 30 || t > 350) {
        setState(() => _stepError = 'Ingresa un peso meta entre 30 y 350 kg.');
        return false;
      }
      _syncGoalPaceWithWeights();
    } else if (_step == 4) {
      if (_macroSum != 100) {
        setState(
          () => _stepError = 'Los macronutrientes deben sumar exactamente 100%.',
        );
        return false;
      }
    }
    return true;
  }

  void _nextStep() {
    if (!_validateCurrentWizardStep()) return;
    if (_step < 4) {
      setState(() => _step += 1);
      return;
    }
    _startGeneratingPlan();
  }

  void _previousStep() {
    if (_step == 0) return;
    setState(() {
      _stepError = null;
      _step -= 1;
    });
  }

  void _startGeneratingPlan() {
    _cancelGenerationTimers();
    if (widget.skipGenerationDelay) {
      setState(() {
        _step = 5;
        _isGenerating = false;
        _generationStage = 3;
      });
      return;
    }

    setState(() {
      _step = 5;
      _isGenerating = true;
      _generationStage = 0;
    });

    _generationTimers.add(
      Timer(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        setState(() => _generationStage = 1);
      }),
    );
    _generationTimers.add(
      Timer(const Duration(milliseconds: 950), () {
        if (!mounted) return;
        setState(() => _generationStage = 2);
      }),
    );
    _generationTimers.add(
      Timer(const Duration(milliseconds: 1450), () {
        if (!mounted) return;
        setState(() {
          _generationStage = 3;
          _isGenerating = false;
        });
      }),
    );
  }

  Future<void> _submit({bool refreshRecommendedMenu = false}) async {
    if (!_isWizardMode && !_formKey.currentState!.validate()) return;
    if (_macroSum != 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los macronutrientes deben sumar 100%.'),
        ),
      );
      return;
    }

    _syncGoalPaceWithWeights();
    setState(() => _isSaving = true);
    try {
      final profileProvider = context.read<ProfileProvider>();
      final mealPlanProvider = context.read<MealPlanProvider>();
      await profileProvider.createOrUpdateProfile(
        name: _nameController.text,
        sex: _sex,
        age: _effectiveAge(),
        birthDate: _birthDate,
        weightKg: _parseDouble(_weightController.text)!,
        targetWeightKg: _parseDouble(_targetWeightController.text)!,
        heightCm: _parseDouble(_heightController.text)!,
        activityLevel: _activityLevel,
        goalPace: _goalPace,
        proteinPct: _proteinPct,
        carbsPct: _carbsPct,
        fatPct: _fatPct,
      );

      final savedProfile = profileProvider.profile;
      if (savedProfile != null) {
        if (refreshRecommendedMenu) {
          await mealPlanProvider.loadPlans(savedProfile);
          await mealPlanProvider.regenerateRecommendedPlan(savedProfile);
        } else {
          await mealPlanProvider.loadPlans(savedProfile);
        }
      }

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
    if (_isWizardMode) {
      return _buildWizardScaffold();
    }
    return _buildEditScaffold();
  }

  Widget _buildWizardScaffold() {
    final isSummary = _step == 5;
    final progress = isSummary ? 1.0 : ((_step + 1) / 5.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isSummary
              ? (_isGenerating ? 'Preparando tu plan' : 'Tu plan está listo')
              : 'Paso ${_step + 1} de 5',
        ),
        leading: _step > 0 && !_isGenerating
            ? IconButton(
                tooltip: 'Volver',
                icon: const Icon(Icons.arrow_back, size: 20),
                onPressed: _previousStep,
              )
            : (widget.initialProfile != null && !_isGenerating
                ? IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null),
      ),
      body: SafeArea(
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.zero,
              child: LinearProgressIndicator(
                value: _isGenerating ? null : progress,
                minHeight: 3,
                backgroundColor: SopaipaColors.track,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  SopaipaColors.amber,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWizardStepBody(),
                    if (_stepError != null) ...[
                      const SizedBox(height: 12),
                      FlatCard(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _stepError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SopaipaColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!_isGenerating)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: const BoxDecoration(
                  color: SopaipaColors.background,
                  border: Border(
                    top: BorderSide(color: SopaipaColors.border, width: 1),
                  ),
                ),
                child: isSummary
                    ? AmberGlowButton(
                        expand: true,
                        label: widget.initialProfile != null
                            ? 'Aplicar nuevo plan'
                            : 'Comenzar',
                        isLoading: _isSaving,
                        onPressed: _isSaving
                            ? null
                            : () => _submit(refreshRecommendedMenu: true),
                      )
                    : Row(
                        children: [
                          if (_step > 0) ...[
                            SecondaryButton(
                              label: 'Atrás',
                              onPressed: _previousStep,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: AmberGlowButton(
                              expand: true,
                              label:
                                  _step == 4 ? 'Generar mi plan' : 'Siguiente',
                              onPressed: _nextStep,
                            ),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWizardStepBody() {
    switch (_step) {
      case 0:
        return _buildStepAboutYou();
      case 1:
        return _buildStepWeights();
      case 2:
        return _buildStepGoal();
      case 3:
        return _buildStepActivity();
      case 4:
        return _buildStepMacros();
      default:
        return _isGenerating ? _buildGeneratingView() : _buildPlanSummary();
    }
  }

  Widget _buildStepHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            height: 1.35,
            color: SopaipaColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStepAboutYou() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          'Cuéntanos sobre ti',
          'Usaremos estos datos para personalizar tus calorías y mostrar tu perfil.',
        ),
        FlatCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Tu nombre',
                  hintText: 'Ej. Camila, Pato...',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              const Text(
                'Sexo biológico',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: SopaipaColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<BiologicalSex>(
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
              ),
              const SizedBox(height: 14),
              const Text(
                'Fecha de cumpleaños',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: SopaipaColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _BirthDateField(
                birthDate: _birthDate,
                age: _effectiveAge(),
                formattedDate:
                    _birthDate == null ? null : _formatDate(_birthDate!),
                onTap: _pickBirthDate,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepWeights() {
    final current = _parseDouble(_weightController.text);
    final target = _parseDouble(_targetWeightController.text);
    final summary = (current != null && target != null)
        ? GoalPace.directionSummary(currentKg: current, targetKg: target)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          'Tus medidas y meta',
          'Indícanos tu altura, peso actual y a qué peso te gustaría llegar.',
        ),
        FlatCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _heightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Altura',
                  suffixText: 'cm',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Peso actual',
                        suffixText: 'kg',
                      ),
                      onChanged: (_) => setState(_syncGoalPaceWithWeights),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _targetWeightController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Peso meta',
                        suffixText: 'kg',
                      ),
                      onChanged: (_) => setState(_syncGoalPaceWithWeights),
                    ),
                  ),
                ],
              ),
              if (summary != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: SopaipaColors.inputFill,
                    borderRadius: SopaipaRadii.control,
                    border: Border.all(color: SopaipaColors.amber, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.flag_outlined,
                        size: 16,
                        color: SopaipaColors.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Objetivo detectado: $summary',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SopaipaColors.textPrimary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepGoal() {
    final current = _parseDouble(_weightController.text) ?? 78.0;
    final target = _parseDouble(_targetWeightController.text) ?? current;
    final allowed = _allowedPaces();
    final summary = GoalPace.directionSummary(
      currentKg: current,
      targetKg: target,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          'Elige tu ritmo',
          'Según tu peso actual (${current.toStringAsFixed(1)} kg) y tu meta (${target.toStringAsFixed(1)} kg): $summary.',
        ),
        _GoalPaceListCard(
          options: allowed,
          selected: _goalPace,
          onChanged: (val) => setState(() => _goalPace = val),
        ),
        if (allowed.length == 1 && allowed.first == GoalPace.maintain) ...[
          const SizedBox(height: 12),
          const FlatCard(
            padding: EdgeInsets.all(12),
            child: Text(
              'Como tu peso meta es prácticamente igual a tu peso actual, te recomendamos un plan de equilibrio calórico para mantenerte.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: SopaipaColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          '¿Qué tan activo eres?',
          'Solo mostramos descripciones cotidianas. Toca el ícono de información para ver ejemplos.',
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SecondaryButton(
              label: '¿Qué significa?',
              icon: Icons.help_outline,
              height: 36,
              onPressed: () => showActivityInfoSheet(
                context,
                focusLevel: _activityLevel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _ActivityListCard(
          selected: _activityLevel,
          onChanged: (val) => setState(() => _activityLevel = val),
        ),
      ],
    );
  }

  Widget _buildStepMacros() {
    final calc = _currentCalculation();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          'Distribución de macronutrientes',
          'Puedes usar una combinación recomendada o ajustarla. La proteína ayuda a cuidar tu músculo y dar más saciedad.',
        ),
        _MacrosEditorCard(
          proteinPct: _proteinPct,
          carbsPct: _carbsPct,
          fatPct: _fatPct,
          calc: calc,
          macroSum: _macroSum,
          onProteinChanged: (v) => setState(() => _proteinPct = v),
          onCarbsChanged: (v) => setState(() => _carbsPct = v),
          onFatChanged: (v) => setState(() => _fatPct = v),
          onApplyPreset: _applyMacroPreset,
        ),
      ],
    );
  }

  Widget _buildGeneratingView() {
    const steps = [
      'Calculando tu gasto energético diario',
      'Ajustando calorías y macronutrientes',
      'Preparando tu menú semanal recomendado',
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: FlatCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: SopaipaColors.amber,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Generando tu plan personalizado...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < steps.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      _generationStage > i
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: _generationStage > i
                          ? SopaipaColors.protein
                          : SopaipaColors.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        steps[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _generationStage >= i
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: _generationStage >= i
                              ? SopaipaColors.textPrimary
                              : SopaipaColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlanSummary() {
    final calc = _currentCalculation();
    final current = _parseDouble(_weightController.text) ?? 78.0;
    final target = _parseDouble(_targetWeightController.text) ?? current;
    final summary = GoalPace.directionSummary(
      currentKg: current,
      targetKg: target,
    );
    final name = _nameController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepHeader(
          name.isEmpty ? '¡Tu plan está listo!' : '¡Listo, $name!',
          'Calculamos una meta realista para $summary y preparamos un menú semanal para que empieces hoy.',
        ),
        if (calc != null) ...[
          _CaloriePreviewCard(result: calc, sex: _sex),
          const SizedBox(height: 12),
          FlatCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _SummaryRow(label: 'Objetivo', value: _goalPace.label),
                const Divider(height: 18),
                _SummaryRow(
                  label: 'Ritmo estimado',
                  value: _goalPace.description,
                ),
                const Divider(height: 18),
                _SummaryRow(
                  label: 'Actividad',
                  value: _activityLevel.label,
                ),
                const Divider(height: 18),
                _SummaryRow(
                  label: 'Macronutrientes',
                  value: 'P $_proteinPct% · C $_carbsPct% · G $_fatPct%',
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditScaffold() {
    final calc = _currentCalculation();
    final allowed = _allowedPaces();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar perfil y meta'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          onChanged: () => setState(_syncGoalPaceWithWeights),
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
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<BiologicalSex>(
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
                    ),
                    const SizedBox(height: 12),
                    _BirthDateField(
                      birthDate: _birthDate,
                      age: _effectiveAge(),
                      formattedDate: _birthDate == null
                          ? null
                          : _formatDate(_birthDate!),
                      onTap: _pickBirthDate,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _heightController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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

              Row(
                children: [
                  const Text(
                    'Actividad',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  SecondaryButton(
                    label: '¿Qué significa?',
                    icon: Icons.help_outline,
                    height: 32,
                    ghost: true,
                    onPressed: () => showActivityInfoSheet(
                      context,
                      focusLevel: _activityLevel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _ActivityListCard(
                selected: _activityLevel,
                onChanged: (val) => setState(() => _activityLevel = val),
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
              _GoalPaceListCard(
                options: allowed,
                selected: _goalPace,
                onChanged: (val) => setState(() => _goalPace = val),
              ),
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
              _MacrosEditorCard(
                proteinPct: _proteinPct,
                carbsPct: _carbsPct,
                fatPct: _fatPct,
                calc: calc,
                macroSum: _macroSum,
                onProteinChanged: (v) => setState(() => _proteinPct = v),
                onCarbsChanged: (v) => setState(() => _carbsPct = v),
                onFatChanged: (v) => setState(() => _fatPct = v),
                onApplyPreset: _applyMacroPreset,
              ),
              const SizedBox(height: 16),

              if (calc != null) _CaloriePreviewCard(result: calc, sex: _sex),
              const SizedBox(height: 18),
              AmberGlowButton(
                expand: true,
                label: 'Guardar cambios',
                isLoading: _isSaving,
                onPressed: _isSaving ? null : () => _submit(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BirthDateField extends StatelessWidget {
  const _BirthDateField({
    required this.birthDate,
    required this.age,
    required this.formattedDate,
    required this.onTap,
  });

  final DateTime? birthDate;
  final int age;
  final String? formattedDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: SopaipaColors.inputFill,
          borderRadius: SopaipaRadii.control,
          border: Border.all(color: SopaipaColors.border, width: 1),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cake_outlined,
              size: 18,
              color: SopaipaColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formattedDate ?? 'Seleccionar cumpleaños',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: formattedDate != null
                          ? SopaipaColors.textPrimary
                          : SopaipaColors.textSecondary,
                      fontFeatures: SopaipaTheme.tabularNums,
                    ),
                  ),
                  Text(
                    'Edad usada para tu plan: $age años',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SopaipaColors.textSecondary,
                      fontFeatures: SopaipaTheme.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: SopaipaColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityListCard extends StatelessWidget {
  const _ActivityListCard({
    required this.selected,
    required this.onChanged,
  });

  final ActivityLevel selected;
  final ValueChanged<ActivityLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      child: RadioGroup<ActivityLevel>(
        groupValue: selected,
        onChanged: (val) {
          if (val != null) onChanged(val);
        },
        child: Column(
          children: [
            for (var i = 0; i < ActivityLevel.values.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              RadioListTile<ActivityLevel>(
                dense: true,
                value: ActivityLevel.values[i],
                title: Text(
                  ActivityLevel.values[i].label,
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
                secondary: IconButton(
                  tooltip: 'Ver explicación de ${ActivityLevel.values[i].label}',
                  icon: const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => showActivityInfoSheet(
                    context,
                    focusLevel: ActivityLevel.values[i],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoalPaceListCard extends StatelessWidget {
  const _GoalPaceListCard({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<GoalPace> options;
  final GoalPace selected;
  final ValueChanged<GoalPace> onChanged;

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      child: RadioGroup<GoalPace>(
        groupValue: options.contains(selected) ? selected : options.first,
        onChanged: (val) {
          if (val != null) onChanged(val);
        },
        child: Column(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              RadioListTile<GoalPace>(
                dense: true,
                value: options[i],
                title: Text(
                  options[i].label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  options[i].description,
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
    );
  }
}

class _MacrosEditorCard extends StatelessWidget {
  const _MacrosEditorCard({
    required this.proteinPct,
    required this.carbsPct,
    required this.fatPct,
    required this.calc,
    required this.macroSum,
    required this.onProteinChanged,
    required this.onCarbsChanged,
    required this.onFatChanged,
    required this.onApplyPreset,
  });

  final int proteinPct;
  final int carbsPct;
  final int fatPct;
  final CalorieCalculationResult? calc;
  final int macroSum;
  final ValueChanged<int> onProteinChanged;
  final ValueChanged<int> onCarbsChanged;
  final ValueChanged<int> onFatChanged;
  final void Function(int p, int c, int f) onApplyPreset;

  @override
  Widget build(BuildContext context) {
    return FlatCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _PresetChip(
                label: 'Equilibrado 30/40/30',
                selected: proteinPct == 30 && carbsPct == 40 && fatPct == 30,
                onTap: () => onApplyPreset(30, 40, 30),
              ),
              _PresetChip(
                label: 'Más proteína 35/35/30',
                selected: proteinPct == 35 && carbsPct == 35 && fatPct == 30,
                onTap: () => onApplyPreset(35, 35, 30),
              ),
              _PresetChip(
                label: 'Bajo en carbos 35/25/40',
                selected: proteinPct == 35 && carbsPct == 25 && fatPct == 40,
                onTap: () => onApplyPreset(35, 25, 40),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            expand: true,
            height: 36,
            icon: Icons.help_outline,
            label: '¿Por qué priorizar proteína?',
            onPressed: () => showMacrosInfoSheet(
              context,
              proteinPct: proteinPct,
              carbsPct: carbsPct,
              fatPct: fatPct,
            ),
          ),
          const SizedBox(height: 12),
          _MacroSliderRow(
            label: 'Proteína',
            percentage: proteinPct,
            grams: calc?.proteinGrams,
            color: SopaipaColors.protein,
            onChanged: onProteinChanged,
          ),
          const SizedBox(height: 8),
          _MacroSliderRow(
            label: 'Carbohidratos',
            percentage: carbsPct,
            grams: calc?.carbsGrams,
            color: SopaipaColors.carbs,
            onChanged: onCarbsChanged,
          ),
          const SizedBox(height: 8),
          _MacroSliderRow(
            label: 'Grasas',
            percentage: fatPct,
            grams: calc?.fatGrams,
            color: SopaipaColors.fat,
            onChanged: onFatChanged,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Suma: $macroSum%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: macroSum == 100
                      ? SopaipaColors.protein
                      : SopaipaColors.warning,
                  fontFeatures: SopaipaTheme.tabularNums,
                ),
              ),
              if (macroSum != 100)
                SecondaryButton(
                  label: '30 / 40 / 30',
                  ghost: true,
                  onPressed: () => onApplyPreset(30, 40, 30),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: SopaipaColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
            fontFeatures: SopaipaTheme.tabularNums,
          ),
        ),
      ],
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
            'Meta diaria recomendada',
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
            'P ${result.proteinGrams}g · C ${result.carbsGrams}g · G ${result.fatGrams}g',
            style: const TextStyle(
              fontSize: 12,
              color: SopaipaColors.textPrimary,
              fontWeight: FontWeight.w500,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'En reposo ${result.bmr.round()} kcal · Gasto total diario ${result.tdee.round()} kcal',
            style: const TextStyle(
              fontSize: 11,
              color: SopaipaColors.textSecondary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
          if (result.safetyFloorApplied) ...[
            const SizedBox(height: 8),
            Text(
              'Piso mínimo saludable aplicado: ${result.minSafeCalories} kcal (${sex.label.toLowerCase()}).',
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
