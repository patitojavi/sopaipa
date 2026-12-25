import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/profile_provider.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/nutrition_info_sheets.dart';
import '../widgets/sopaipa_buttons.dart';
import 'custom_foods_screen.dart';
import 'onboarding_screen.dart';
import 'settings_backup_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _monthsLong = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  String _formatBirthDate(DateTime dt) {
    return '${dt.day} de ${_monthsLong[dt.month - 1]} de ${dt.year}';
  }

  Future<void> _pickAndSaveBirthDate(
    BuildContext context,
    UserProfile profile,
  ) async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 14, now.month, now.day);
    final minDate = DateTime(1920, 1, 1);
    final fallbackDate = DateTime(now.year - profile.age, 6, 15);
    final initial = profile.birthDate ??
        (fallbackDate.isAfter(maxDate) ? maxDate : fallbackDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(minDate)
          ? minDate
          : (initial.isAfter(maxDate) ? maxDate : initial),
      firstDate: minDate,
      lastDate: maxDate,
      helpText: 'Selecciona tu cumpleaños',
    );
    if (picked == null || !context.mounted) return;

    await context.read<ProfileProvider>().createOrUpdateProfile(
          name: profile.name,
          sex: profile.sex,
          age: profile.age,
          birthDate: DateTime(picked.year, picked.month, picked.day),
          weightKg: profile.weightKg,
          targetWeightKg: profile.targetWeightKg,
          heightCm: profile.heightCm,
          activityLevel: profile.activityLevel,
          goalPace: profile.goalPace,
          proteinPct: profile.proteinPct,
          carbsPct: profile.carbsPct,
          fatPct: profile.fatPct,
          customCalorieGoal: profile.dailyCalorieGoal,
        );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    if (profile == null) return const SizedBox.shrink();

    final today = DateTime.now();
    final isBirthdayToday = profile.isBirthdayOn(today);
    final daysUntilBday = profile.daysUntilNextBirthday(today);
    final displayName = profile.name.isEmpty ? 'Tu perfil' : profile.name;
    final initialLetter =
        profile.name.trim().isNotEmpty ? profile.name.trim()[0].toUpperCase() : 'S';

    final heightM = profile.heightCm / 100.0;
    final bmi = heightM > 0 ? profile.weightKg / (heightM * heightM) : 0.0;
    final diffSummary = GoalPace.directionSummary(
      currentKg: profile.weightKg,
      targetKg: profile.targetWeightKg,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Cabecera de identidad
        FlatCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: SopaipaColors.inputFill,
                  borderRadius: SopaipaRadii.card,
                  border: Border.all(color: SopaipaColors.amber, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    initialLetter,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.amber,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: SopaipaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.goalPace.label} · ${profile.dailyCalorieGoal} kcal/día',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SopaipaColors.textSecondary,
                        fontFeatures: SopaipaTheme.tabularNums,
                      ),
                    ),
                    if (isBirthdayToday) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: SopaipaColors.inputFill,
                          borderRadius: SopaipaRadii.control,
                          border: Border.all(
                            color: SopaipaColors.amber,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          '¡Feliz cumpleaños!',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SopaipaColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Datos personales',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        FlatCard(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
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
                          const Text(
                            'Cumpleaños',
                            style: TextStyle(
                              fontSize: 11,
                              color: SopaipaColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (profile.birthDate != null) ...[
                            Text(
                              _formatBirthDate(profile.birthDate!),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: SopaipaColors.textPrimary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                            Text(
                              isBirthdayToday
                                  ? '${profile.effectiveAge} años · ¡Es hoy!'
                                  : '${profile.effectiveAge} años${daysUntilBday != null ? ' · Faltan $daysUntilBday días' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SopaipaColors.textSecondary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                          ] else
                            Text(
                              '${profile.age} años (sin fecha registrada)',
                              style: const TextStyle(
                                fontSize: 13,
                                color: SopaipaColors.textPrimary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                        ],
                      ),
                    ),
                    SecondaryButton(
                      label: profile.birthDate == null
                          ? 'Agregar cumpleaños'
                          : 'Cambiar',
                      ghost: profile.birthDate != null,
                      height: 34,
                      onPressed: () => _pickAndSaveBirthDate(context, profile),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              _DataRow(label: 'Sexo biológico', value: profile.sex.label),
              const Divider(height: 1),
              _DataRow(
                label: 'Altura',
                value: '${profile.heightCm.toStringAsFixed(0)} cm',
              ),
              const Divider(height: 1),
              _DataRow(
                label: 'Peso actual',
                value: '${profile.weightKg.toStringAsFixed(1)} kg',
              ),
              const Divider(height: 1),
              _DataRow(
                label: 'Peso meta',
                value: '${profile.targetWeightKg.toStringAsFixed(1)} kg',
              ),
              const Divider(height: 1),
              _DataRow(label: 'Meta de peso', value: diffSummary),
              const Divider(height: 1),
              _DataRow(
                label: 'IMC aproximado',
                value: bmi.toStringAsFixed(1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Mi plan nutricional',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        FlatCard(
          child: Column(
            children: [
              _DataRow(
                label: 'Meta diaria',
                value: '${profile.dailyCalorieGoal} kcal / día',
              ),
              const Divider(height: 1),
              _DataRow(label: 'Objetivo', value: profile.goalPace.label),
              const Divider(height: 1),
              _DataRow(
                label: 'Nivel de actividad',
                value: profile.activityLevel.label,
                trailingIcon: IconButton(
                  tooltip: 'Ver explicación de actividad',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.help_outline,
                    size: 16,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => showActivityInfoSheet(
                    context,
                    focusLevel: profile.activityLevel,
                  ),
                ),
              ),
              const Divider(height: 1),
              _DataRow(
                label: 'Macronutrientes',
                value:
                    'P ${profile.proteinGramsGoal}g · C ${profile.carbsGramsGoal}g · G ${profile.fatGramsGoal}g',
                trailingIcon: IconButton(
                  tooltip: 'Ver explicación de macronutrientes',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.help_outline,
                    size: 16,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => showMacrosInfoSheet(
                    context,
                    proteinPct: profile.proteinPct,
                    carbsPct: profile.carbsPct,
                    fatPct: profile.fatPct,
                  ),
                ),
              ),
              const Divider(height: 1),
              _DataRow(
                label: 'Meta de agua',
                value:
                    '${profile.dailyWaterGoalGlasses} vasos (${(profile.dailyWaterGoalGlasses * 0.25).toStringAsFixed(2)} L)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Opciones',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        FlatCard(
          child: Column(
            children: [
              _ActionRow(
                icon: Icons.edit_outlined,
                label: 'Editar perfil y metas',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OnboardingScreen(initialProfile: profile),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _ActionRow(
                icon: Icons.auto_awesome_outlined,
                label: 'Rehacer cuestionario de plan',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OnboardingScreen(
                        initialProfile: profile,
                        forceWizard: true,
                      ),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _ActionRow(
                icon: Icons.bookmark_border,
                label: 'Mis alimentos y favoritos',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CustomFoodsScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _ActionRow(
                icon: Icons.settings_outlined,
                label: 'Ajustes y respaldos JSON',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsBackupScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.label,
    required this.value,
    this.trailingIcon,
  });

  final String label;
  final String value;
  final Widget? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14, trailingIcon == null ? 11 : 4, 14, trailingIcon == null ? 11 : 4),
      child: Row(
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
          ?trailingIcon,
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: SopaipaColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: SopaipaColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: SopaipaColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
