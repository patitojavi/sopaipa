import 'package:material_ui/material_ui.dart';

import '../theme/sopaipa_theme.dart';
import 'sopaipa_buttons.dart';

class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({
    super.key,
    required this.glasses,
    required this.goalGlasses,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int glasses;
  final int goalGlasses;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final safeGoal = goalGlasses <= 0 ? 8 : goalGlasses;
    final liters = (glasses * 0.25).toStringAsFixed(2);
    final goalReached = glasses >= safeGoal;
    final barColor =
        goalReached ? SopaipaColors.protein : SopaipaColors.textPrimary;
    final visibleSegments = safeGoal > 12 ? 12 : safeGoal;
    final filledSegments = safeGoal > 12
        ? ((glasses / safeGoal) * visibleSegments)
            .round()
            .clamp(0, visibleSegments)
        : glasses.clamp(0, visibleSegments);

    return FlatCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hidratación',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SopaipaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$glasses / $safeGoal vasos · $liters L',
                      style: TextStyle(
                        fontSize: 12,
                        color: goalReached
                            ? SopaipaColors.protein
                            : SopaipaColors.textSecondary,
                        fontWeight:
                            goalReached ? FontWeight.w600 : FontWeight.w400,
                        fontFeatures: SopaipaTheme.tabularNums,
                      ),
                    ),
                  ],
                ),
              ),
              SquircleActionButton(
                tooltip: 'Quitar vaso',
                icon: Icons.remove,
                onPressed: glasses > 0 ? onDecrement : null,
                size: 40,
                iconSize: 18,
              ),
              const SizedBox(width: 8),
              SquircleActionButton(
                tooltip: 'Agregar vaso',
                icon: Icons.add,
                onPressed: onIncrement,
                size: 40,
                iconSize: 18,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(visibleSegments, (index) {
              final active = index < filledSegments;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == visibleSegments - 1 ? 0 : 4,
                  ),
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: active ? barColor : SopaipaColors.track,
                      borderRadius: SopaipaRadii.bar,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
