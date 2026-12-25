import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/sopaipa_theme.dart';
import 'nutrition_info_sheets.dart';
import 'sopaipa_buttons.dart';

class CalorieRingCard extends StatelessWidget {
  const CalorieRingCard({
    super.key,
    required this.consumedCalories,
    required this.goalCalories,
    required this.proteinGrams,
    required this.proteinGoal,
    required this.carbsGrams,
    required this.carbsGoal,
    required this.fatGrams,
    required this.fatGoal,
  });

  final int consumedCalories;
  final int goalCalories;
  final double proteinGrams;
  final int proteinGoal;
  final double carbsGrams;
  final int carbsGoal;
  final double fatGrams;
  final int fatGoal;

  @override
  Widget build(BuildContext context) {
    final safeGoal = goalCalories <= 0 ? 1 : goalCalories;
    final ratio = consumedCalories / safeGoal;
    final clampedProgress = ratio.clamp(0.0, 1.0);
    final remaining = goalCalories - consumedCalories;
    final inHealthyRange = ratio >= 0.85 && ratio <= 1.05;
    final isOver = ratio > 1.05;

    final ringColor = isOver
        ? SopaipaColors.warning
        : inHealthyRange
            ? SopaipaColors.protein
            : SopaipaColors.amber;

    final statusText = isOver
        ? '+${remaining.abs()} kcal sobre límite'
        : inHealthyRange
            ? 'Rango objetivo (85–105%)'
            : remaining >= 0
                ? '$remaining kcal restantes'
                : '+${remaining.abs()} kcal sobre meta';

    return FlatCard(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                RepaintBoundary(
                  child: SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: _CalorieRingPainter(
                        progress: clampedProgress,
                        trackColor: SopaipaColors.track,
                        progressColor: ringColor,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${remaining >= 0 ? remaining : remaining.abs()}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                color: SopaipaColors.textPrimary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                            Text(
                              remaining >= 0 ? 'libres' : 'exceso',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: isOver
                                    ? SopaipaColors.warning
                                    : SopaipaColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Resumen del día',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Entender macronutrientes',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            icon: const Icon(
                              Icons.help_outline,
                              size: 16,
                              color: SopaipaColors.textSecondary,
                            ),
                            onPressed: () => showMacrosInfoSheet(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                          children: [
                            TextSpan(
                              text: '$consumedCalories',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: SopaipaColors.textPrimary,
                              ),
                            ),
                            TextSpan(
                              text: ' / $goalCalories kcal',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: SopaipaColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isOver
                              ? SopaipaColors.warning
                              : inHealthyRange
                                  ? SopaipaColors.protein
                                  : SopaipaColors.textPrimary,
                          fontFeatures: SopaipaTheme.tabularNums,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${(ratio * 100).round()}% completado',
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
          ),
          const Divider(height: 1),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _MacroCell(
                    label: 'Proteína',
                    consumed: proteinGrams,
                    goal: proteinGoal,
                    barColor: SopaipaColors.protein,
                  ),
                ),
                Container(width: 1, color: SopaipaColors.border),
                Expanded(
                  child: _MacroCell(
                    label: 'Carbos',
                    consumed: carbsGrams,
                    goal: carbsGoal,
                    barColor: SopaipaColors.carbs,
                  ),
                ),
                Container(width: 1, color: SopaipaColors.border),
                Expanded(
                  child: _MacroCell(
                    label: 'Grasas',
                    consumed: fatGrams,
                    goal: fatGoal,
                    barColor: SopaipaColors.fat,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

class _MacroCell extends StatelessWidget {
  const _MacroCell({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.barColor,
  });

  final String label;
  final double consumed;
  final int goal;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final safeGoal = goal <= 0 ? 1 : goal;
    final progress = (consumed / safeGoal).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: SopaipaColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontFeatures: SopaipaTheme.tabularNums),
              children: [
                TextSpan(
                  text: '${consumed.round()}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: SopaipaColors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: ' / ${goal}g',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SopaipaColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: SopaipaRadii.bar,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: SopaipaColors.track,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}
