import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress_models.dart';
import '../models/user_profile.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../services/calorie_calculator.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';

class WeightProgressScreen extends StatelessWidget {
  const WeightProgressScreen({super.key});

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

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')} ${_months[dt.month - 1]}';

  String _formatDelta(double? delta) {
    if (delta == null) return '—';
    final sign = delta > 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)} kg';
  }

  Future<void> _openAddWeightDialog(
    BuildContext context,
    UserProfile profile,
  ) async {
    final latestWeight =
        context.read<ProgressProvider>().weightSummary?.currentWeightKg ??
            profile.weightKg;
    final result = await showDialog<_NewWeightInput>(
      context: context,
      builder: (_) => _AddWeightDialog(initialWeight: latestWeight),
    );
    if (result == null || !context.mounted) return;

    final progressProvider = context.read<ProgressProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final shouldSuggestRecalc = await progressProvider.addWeightLog(
      weightKg: result.weightKg,
      date: result.date,
      note: result.note,
      profile: profile,
    );

    if (!context.mounted) return;
    if (!shouldSuggestRecalc) {
      await profileProvider.syncCurrentWeight(result.weightKg);
      return;
    }

    final calc = CalorieCalculator.calculate(
      sex: profile.sex,
      weightKg: result.weightKg,
      heightCm: profile.heightCm,
      age: profile.age,
      activityLevel: profile.activityLevel,
      goalPace: profile.goalPace,
      proteinPct: profile.proteinPct,
      carbsPct: profile.carbsPct,
      fatPct: profile.fatPct,
    );

    if (calc.targetCalories == profile.dailyCalorieGoal) return;

    final accept = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Recalcular meta diaria'),
        content: Text(
          'Nuevo peso: ${result.weightKg.toStringAsFixed(1)} kg.\n'
          'Meta sugerida: ${calc.targetCalories} kcal/día (actual: ${profile.dailyCalorieGoal} kcal).',
          style: const TextStyle(
            fontSize: 13,
            color: SopaipaColors.textSecondary,
            fontFeatures: SopaipaTheme.tabularNums,
          ),
        ),
        actions: [
          SecondaryButton(
            label: 'Mantener',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Actualizar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    if (!context.mounted) return;
    if (accept == true) {
      await profileProvider.createOrUpdateProfile(
        name: profile.name,
        sex: profile.sex,
        age: profile.age,
        weightKg: result.weightKg,
        targetWeightKg: profile.targetWeightKg,
        heightCm: profile.heightCm,
        activityLevel: profile.activityLevel,
        goalPace: profile.goalPace,
        proteinPct: profile.proteinPct,
        carbsPct: profile.carbsPct,
        fatPct: profile.fatPct,
        customCalorieGoal: calc.targetCalories,
      );
    } else {
      await profileProvider.syncCurrentWeight(result.weightKg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final progress = context.watch<ProgressProvider>();

    if (profile == null) return const SizedBox.shrink();

    final summary = progress.weightSummary;
    final logs = [...progress.weightLogs]
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Peso',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                  if (summary != null)
                    Text(
                      '${summary.goalDirection.label} · ${summary.initialWeightKg.toStringAsFixed(1)} → ${summary.targetWeightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SopaipaColors.textSecondary,
                        fontFeatures: SopaipaTheme.tabularNums,
                      ),
                    ),
                ],
              ),
            ),
            AmberGlowButton(
              compact: true,
              icon: Icons.add,
              label: 'Registrar',
              onPressed: () => _openAddWeightDialog(context, profile),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (summary != null) ...[
          // 1 sola card plana con grilla dividida por líneas de 1px
          FlatCard(
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricCell(
                          label: 'Actual',
                          value: '${summary.currentWeightKg.toStringAsFixed(1)} kg',
                          sub: 'Media 7d: ${summary.currentTrendKg.toStringAsFixed(1)} kg',
                        ),
                      ),
                      Container(width: 1, color: SopaipaColors.border),
                      Expanded(
                        child: _MetricCell(
                          label: 'Cambio total',
                          value: _formatDelta(summary.changeFromInitialKg),
                          sub: 'Inicio: ${summary.initialWeightKg.toStringAsFixed(1)} kg',
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricCell(
                          label: 'Últimos 7 días',
                          value: _formatDelta(summary.changeLast7DaysKg),
                          sub: 'Tendencia móvil',
                        ),
                      ),
                      Container(width: 1, color: SopaipaColors.border),
                      Expanded(
                        child: _MetricCell(
                          label: 'Progreso meta',
                          value: '${(summary.progressRatio * 100).round()}%',
                          sub: summary.estimatedWeeksRemaining == null
                              ? (summary.goalDirection == GoalDirection.maintain
                                  ? 'Margen ±0.5 kg'
                                  : 'Sin proyección aún')
                              : summary.estimatedWeeksRemaining == 0
                                  ? 'Meta alcanzada'
                                  : '~${summary.estimatedWeeksRemaining!.ceil()} sem.',
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: ClipRRect(
                    borderRadius: SopaipaRadii.bar,
                    child: LinearProgressIndicator(
                      value: summary.progressRatio,
                      minHeight: 4,
                      backgroundColor: SopaipaColors.track,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        SopaipaColors.amber,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _WeightChartCard(points: summary.points),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            const Text(
              'Registros',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: SopaipaColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              '${logs.length}',
              style: const TextStyle(
                fontSize: 12,
                color: SopaipaColors.textSecondary,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          const FlatCard(
            padding: EdgeInsets.all(18),
            child: Text(
              'Sin pesajes registrados.',
              textAlign: TextAlign.center,
              style: TextStyle(color: SopaipaColors.textSecondary, fontSize: 13),
            ),
          )
        else
          FlatCard(
            child: Column(
              children: [
                for (var i = 0; i < logs.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 58,
                          child: Text(
                            _formatDate(logs[i].loggedAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: SopaipaColors.textSecondary,
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                          ),
                        ),
                        Text(
                          '${logs[i].weightKg.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SopaipaColors.textPrimary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            logs[i].note ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close,
                            size: 16,
                            color: SopaipaColors.textSecondary,
                          ),
                          onPressed: () =>
                              progress.deleteWeightLog(logs[i].id, profile),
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
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: SopaipaColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: SopaipaColors.textPrimary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: SopaipaColors.textSecondary,
              fontFeatures: SopaipaTheme.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightChartCard extends StatelessWidget {
  const _WeightChartCard({required this.points});

  final List<WeightTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const FlatCard(
        padding: EdgeInsets.all(16),
        child: Text(
          'Registra 2+ pesajes para habilitar la curva de tendencia.',
          style: TextStyle(color: SopaipaColors.textSecondary, fontSize: 12),
        ),
      );
    }

    final rawSpots = <FlSpot>[];
    final maSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      rawSpots.add(FlSpot(i.toDouble(), pt.weightKg));
      maSpots.add(FlSpot(i.toDouble(), pt.movingAverage7d));
      minY = math.min(minY, math.min(pt.weightKg, pt.movingAverage7d));
      maxY = math.max(maxY, math.max(pt.weightKg, pt.movingAverage7d));
    }

    final paddingY = math.max(1.0, (maxY - minY) * 0.28);

    return FlatCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text(
                'Curva 7 días',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SopaipaColors.textPrimary,
                ),
              ),
              Spacer(),
              _LegendItem(color: SopaipaColors.textSecondary, label: 'Puntual'),
              SizedBox(width: 12),
              _LegendItem(color: SopaipaColors.amber, label: 'Media 7d'),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 196,
            child: LineChart(
              LineChartData(
                minY: minY - paddingY,
                maxY: maxY + paddingY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: SopaipaColors.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => SopaipaColors.background,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) => Text(
                        value.toStringAsFixed(1),
                        style: const TextStyle(
                          color: SopaipaColors.textSecondary,
                          fontSize: 10,
                          fontFeatures: SopaipaTheme.tabularNums,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: math.max(1, (points.length / 4).ceilToDouble()),
                      getTitlesWidget: (value, meta) {
                        final idx = value.round();
                        if (idx < 0 || idx >= points.length) {
                          return const SizedBox.shrink();
                        }
                        final d = points[idx].date;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: SopaipaColors.textSecondary,
                              fontSize: 10,
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: rawSpots,
                    isCurved: false,
                    color: SopaipaColors.textSecondary.withValues(alpha: 0.5),
                    barWidth: 1.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) =>
                          FlDotCirclePainter(
                        radius: 3,
                        color: SopaipaColors.textPrimary,
                        strokeWidth: 1,
                        strokeColor: SopaipaColors.surface,
                      ),
                    ),
                  ),
                  LineChartBarData(
                    spots: maSpots,
                    isCurved: true,
                    color: SopaipaColors.amber,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 2, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: SopaipaColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _NewWeightInput {
  const _NewWeightInput({
    required this.weightKg,
    required this.date,
    this.note,
  });

  final double weightKg;
  final DateTime date;
  final String? note;
}

class _AddWeightDialog extends StatefulWidget {
  const _AddWeightDialog({required this.initialWeight});

  final double initialWeight;

  @override
  State<_AddWeightDialog> createState() => _AddWeightDialogState();
}

class _AddWeightDialogState extends State<_AddWeightDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weightController;
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: widget.initialWeight.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final weight =
        double.parse(_weightController.text.trim().replaceAll(',', '.'));
    Navigator.of(context).pop(
      _NewWeightInput(
        weightKg: weight,
        date: _selectedDate,
        note: _noteController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registrar peso'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _weightController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Peso',
                suffixText: 'kg',
              ),
              validator: (v) {
                final parsed =
                    double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                if (parsed == null || parsed < 30 || parsed > 350) {
                  return '30–350 kg';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nota (opcional)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: SopaipaColors.textPrimary,
                      fontFeatures: SopaipaTheme.tabularNums,
                    ),
                  ),
                ),
                SecondaryButton(
                  label: 'Cambiar fecha',
                  onPressed: _pickDate,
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
