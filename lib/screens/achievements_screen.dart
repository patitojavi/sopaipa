import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_models.dart';
import '../models/progress_models.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  BadgeCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final progress = context.watch<ProgressProvider>();

    if (profile == null) return const SizedBox.shrink();

    final g = progress.gamification;
    if (g == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final today = DateTime.now();
    final todayKey = formatDateKey(today);
    final isTodayFlex = g.flexDayDates.contains(todayKey);
    final levelProgress = g.xpForNextLevel == 0
        ? 0.0
        : (g.xpIntoLevel / g.xpForNextLevel).clamp(0.0, 1.0);

    final filteredBadges = _selectedCategory == null
        ? g.badges
        : g.badges.where((b) => b.category == _selectedCategory).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            const Text(
              'Logros y constancia',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: SopaipaColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              '${g.unlockedCount} / ${g.badges.length}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SopaipaColors.textSecondary,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 1 sola card plana para Nivel + XP + las 3 rachas separadas por 1px
        FlatCard(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Nivel ${g.level}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: SopaipaColors.textPrimary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${g.totalXp} XP totales',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: SopaipaColors.textSecondary,
                            fontFeatures: SopaipaTheme.tabularNums,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: SopaipaRadii.bar,
                      child: LinearProgressIndicator(
                        value: levelProgress,
                        minHeight: 4,
                        backgroundColor: SopaipaColors.track,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          SopaipaColors.amber,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${g.xpIntoLevel} / ${g.xpForNextLevel} XP para Nivel ${g.level + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SopaipaColors.textSecondary,
                        fontFeatures: SopaipaTheme.tabularNums,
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
                      child: _StreakCell(
                        label: 'Registro',
                        days: g.loggingStreak,
                      ),
                    ),
                    Container(width: 1, color: SopaipaColors.border),
                    Expanded(
                      child: _StreakCell(
                        label: 'En meta',
                        days: g.goalStreak,
                      ),
                    ),
                    Container(width: 1, color: SopaipaColors.border),
                    Expanded(
                      child: _StreakCell(
                        label: 'Agua',
                        days: g.waterStreak,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        FlatCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Día flexible semanal',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SopaipaColors.textPrimary,
                      ),
                    ),
                    Text(
                      isTodayFlex
                          ? 'Activo hoy · racha protegida'
                          : g.flexDayUsedThisWeek
                              ? 'Usado esta semana'
                              : '1 día libre por semana disponible',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SopaipaColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: isTodayFlex,
                onChanged: (_) async {
                  final error = await progress.toggleFlexDay(today, profile);
                  if (error != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              ...BadgeCategory.values.map(
                (category) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(category.label),
                    selected: _selectedCategory == category,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = category),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Lista única con divisores de 1px en vez de grilla de 20 cards anidadas
        FlatCard(
          child: Column(
            children: [
              for (var i = 0; i < filteredBadges.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _AchievementRow(badge: filteredBadges[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakCell extends StatelessWidget {
  const _StreakCell({
    required this.label,
    required this.days,
  });

  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: SopaipaColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontFeatures: SopaipaTheme.tabularNums),
              children: [
                TextSpan(
                  text: '$days',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: days > 0
                        ? SopaipaColors.textPrimary
                        : SopaipaColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: days == 1 ? ' día' : ' días',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SopaipaColors.textSecondary,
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

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.badge});

  final AchievementBadge badge;

  void _openSecretCounterDialog(BuildContext context, int count) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logro oculto · Alma de Sopaipilla'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CONTADOR HISTÓRICO PERMANENTE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: SopaipaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.0,
                color: SopaipaColors.amber,
                fontFeatures: SopaipaTheme.tabularNums,
              ),
            ),
            Text(
              count == 1
                  ? 'sopaipilla registrada en Sopaipillapp'
                  : 'sopaipillas registradas en Sopaipillapp',
              style: const TextStyle(
                fontSize: 13,
                color: SopaipaColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Este contador se guarda para siempre aunque compactes o limpies registros antiguos.',
              style: TextStyle(
                fontSize: 12,
                color: SopaipaColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          AmberGlowButton(
            compact: true,
            label: 'Cerrar',
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                badge.isSecret
                    ? Icons.auto_awesome_outlined
                    : (badge.unlocked ? Icons.check : Icons.remove),
                size: 15,
                color: badge.isSecret
                    ? SopaipaColors.amber
                    : (badge.unlocked
                        ? SopaipaColors.protein
                        : SopaipaColors.textMuted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        badge.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: badge.unlocked
                              ? SopaipaColors.textPrimary
                              : SopaipaColors.textSecondary,
                        ),
                      ),
                    ),
                    if (badge.isSecret) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: SopaipaRadii.control,
                          border: Border.all(
                            color: SopaipaColors.amber,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'OCULTO',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: SopaipaColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (badge.isSecret && badge.counterValue != null)
                Text(
                  '${badge.counterValue} total',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SopaipaColors.amber,
                    fontFeatures: SopaipaTheme.tabularNums,
                  ),
                )
              else if (badge.progressText != null)
                Text(
                  badge.progressText!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: badge.unlocked
                        ? SopaipaColors.protein
                        : SopaipaColors.textSecondary,
                    fontFeatures: SopaipaTheme.tabularNums,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.isSecret
                      ? '${badge.description} Toca para abrir tu contador.'
                      : badge.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SopaipaColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: SopaipaRadii.bar,
                  child: LinearProgressIndicator(
                    value: badge.progressRatio.clamp(0.0, 1.0),
                    minHeight: 3,
                    backgroundColor: SopaipaColors.track,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      badge.isSecret
                          ? SopaipaColors.amber
                          : (badge.unlocked
                              ? SopaipaColors.protein
                              : SopaipaColors.amber),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (badge.isSecret && badge.counterValue != null) {
      return TactilePress(
        onTap: () => _openSecretCounterDialog(context, badge.counterValue!),
        child: rowContent,
      );
    }
    return rowContent;
  }
}
