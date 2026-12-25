import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/backup_models.dart';
import '../models/user_profile.dart';
import '../providers/daily_log_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/progress_provider.dart';
import '../services/backup_maintenance_service.dart';
import '../theme/sopaipa_theme.dart';
import '../widgets/sopaipa_buttons.dart';
import 'custom_foods_screen.dart';
import 'onboarding_screen.dart';

class SettingsBackupScreen extends StatefulWidget {
  const SettingsBackupScreen({super.key});

  @override
  State<SettingsBackupScreen> createState() => _SettingsBackupScreenState();
}

class _SettingsBackupScreenState extends State<SettingsBackupScreen> {
  StorageStats? _stats;
  List<SavedBackupFile> _backups = const [];
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshData();
    });
  }

  BackupMaintenanceService get _service =>
      context.read<ProfileProvider>().maintenanceService;

  Future<void> _refreshData() async {
    try {
      final stats = await _service.getStorageStats();
      List<SavedBackupFile> backups = const [];
      try {
        backups = await _service.listSavedBackups();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _backups = backups;
      });
    } catch (_) {}
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? SopaipaColors.warning : SopaipaColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Future<void> _reloadAllProviders() async {
    final profileProvider = context.read<ProfileProvider>();
    final dailyProvider = context.read<DailyLogProvider>();
    final progressProvider = context.read<ProgressProvider>();

    await profileProvider.loadProfile();
    await dailyProvider.loadDay(dailyProvider.selectedDate);
    final profile = profileProvider.profile;
    if (profile != null) {
      await progressProvider.loadProgress(profile);
    }
    await _refreshData();
  }

  Future<void> _onRetentionChanged(
    RetentionOption? option,
    UserProfile profile,
  ) async {
    if (option == null || _isBusy) return;
    final profileProvider = context.read<ProfileProvider>();
    final daily = context.read<DailyLogProvider>();
    final progressProvider = context.read<ProgressProvider>();

    setState(() => _isBusy = true);
    try {
      final result = await profileProvider.updatePreferences(
        retentionDays: option.days,
        clearRetentionDays: option.days == null,
      );
      await daily.loadDay(daily.selectedDate);
      final updatedProfile = profileProvider.profile;
      if (updatedProfile != null) {
        await progressProvider.loadProgress(updatedProfile);
      }
      await _refreshData();

      if (result.compactedDays > 0) {
        _showSnack(
          '${result.compactedDays} días compactados (${result.deletedFoodLogs} ítems liberados).',
        );
      } else {
        _showSnack('Retención: ${option.label}.');
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _runManualCompaction(UserProfile profile) async {
    if (profile.retentionDays == null || _isBusy) return;
    setState(() => _isBusy = true);
    try {
      final result = await _service.runCompaction(
        retentionDays: profile.retentionDays,
        currentCalorieGoal: profile.dailyCalorieGoal,
      );
      if (!mounted) return;
      await _reloadAllProviders();
      if (result.compactedDays > 0) {
        _showSnack(
          '${result.compactedDays} días compactados (${result.deletedFoodLogs} ítems).',
        );
      } else {
        _showSnack('Sin registros fuera de plazo.');
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _changeWaterGoal(UserProfile profile, int delta) async {
    final next = (profile.dailyWaterGoalGlasses + delta).clamp(4, 20);
    if (next == profile.dailyWaterGoalGlasses) return;
    await context.read<ProfileProvider>().updatePreferences(
          dailyWaterGoalGlasses: next,
        );
  }

  Future<void> _saveBackupFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final saved = await _service.saveBackupToDevice();
      await _refreshData();
      _showSnack('Guardado: ${saved.fileName}');
    } catch (e) {
      _showSnack('Error al guardar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyJsonToClipboard() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final jsonText = await _service.exportBackupJson();
      await Clipboard.setData(ClipboardData(text: jsonText));
      _showSnack('JSON copiado al portapapeles.');
    } catch (e) {
      _showSnack('Error al exportar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool> _confirmRestore(String sourceLabel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurar respaldo'),
        content: Text(
          'Reemplazará los datos actuales con $sourceLabel.',
          style: const TextStyle(
            fontSize: 13,
            color: SopaipaColors.textSecondary,
          ),
        ),
        actions: [
          SecondaryButton(
            label: 'Cancelar',
            ghost: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AmberGlowButton(
            compact: true,
            label: 'Restaurar',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _restoreFromSavedFile(SavedBackupFile backup) async {
    if (_isBusy) return;
    final ok = await _confirmRestore(backup.fileName);
    if (!ok || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final res = await _service.importBackupFromFile(backup.path);
      if (!mounted) return;
      await _reloadAllProviders();
      _showSnack(
        'Restaurado: ${res.foodLogsRestored} comidas · ${res.weightLogsRestored} pesajes.',
      );
    } on BackupFormatException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('Error al restaurar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openPasteImportDialog() async {
    if (_isBusy) return;
    final jsonContent = await showDialog<String>(
      context: context,
      builder: (_) => const _PasteJsonBackupDialog(),
    );
    if (jsonContent == null || jsonContent.trim().isEmpty || !mounted) return;

    final ok = await _confirmRestore('el JSON pegado');
    if (!ok || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final res = await _service.importBackupJson(jsonContent);
      if (!mounted) return;
      await _reloadAllProviders();
      _showSnack(
        'Importado: ${res.foodLogsRestored} comidas · ${res.customFoodsRestored} alimentos.',
      );
    } on BackupFormatException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('Error al importar: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _formatBackupDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $h:$min';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    if (profile == null) return const SizedBox.shrink();

    final selectedRetention = RetentionOption.fromDays(profile.retentionDays);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const Text(
          'Ajustes',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        // Bloque 1: Perfil, agua y alimentos (1 sola capa de card con divisores 1px)
        FlatCard(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name.isEmpty ? 'Perfil' : profile.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SopaipaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.dailyCalorieGoal} kcal · ${profile.goalPace.label}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SopaipaColors.textSecondary,
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SecondaryButton(
                      label: 'Editar meta',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                OnboardingScreen(initialProfile: profile),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Meta de agua',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SopaipaColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${profile.dailyWaterGoalGlasses} vasos · ${(profile.dailyWaterGoalGlasses * 0.25).toStringAsFixed(2)} L',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SopaipaColors.textSecondary,
                              fontFeatures: SopaipaTheme.tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SquircleActionButton(
                      icon: Icons.remove,
                      size: 40,
                      onPressed: profile.dailyWaterGoalGlasses > 4
                          ? () => _changeWaterGoal(profile, -1)
                          : null,
                    ),
                    const SizedBox(width: 8),
                    SquircleActionButton(
                      icon: Icons.add,
                      size: 40,
                      onPressed: profile.dailyWaterGoalGlasses < 20
                          ? () => _changeWaterGoal(profile, 1)
                          : null,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              TactilePress(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CustomFoodsScreen(),
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mis alimentos y favoritos',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: SopaipaColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: SopaipaColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Retención de registros',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        // Bloque 2: Retención y métricas SQLite sin anidar cards
        FlatCard(
          child: Column(
            children: [
              RadioGroup<RetentionOption>(
                groupValue: selectedRetention,
                onChanged: (opt) => _onRetentionChanged(opt, profile),
                child: Column(
                  children: [
                    for (var i = 0; i < RetentionOption.values.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      RadioListTile<RetentionOption>(
                        dense: true,
                        value: RetentionOption.values[i],
                        title: Text(
                          RetentionOption.values[i].label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          RetentionOption.values[i].subtitle,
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
              if (_stats != null) ...[
                const Divider(height: 1),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _InlineStat(
                          label: 'SQLite',
                          value: _stats!.formattedSize,
                        ),
                      ),
                      Container(width: 1, color: SopaipaColors.border),
                      Expanded(
                        child: _InlineStat(
                          label: 'Comidas',
                          value: '${_stats!.foodLogsCount}',
                        ),
                      ),
                      Container(width: 1, color: SopaipaColors.border),
                      Expanded(
                        child: _InlineStat(
                          label: 'Compactados',
                          value: '${_stats!.compactedDaysCount} d',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (profile.retentionDays != null) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SecondaryButton(
                    expand: true,
                    label: 'Compactar ahora',
                    onPressed:
                        _isBusy ? null : () => _runManualCompaction(profile),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Respaldo JSON',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SopaipaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        // Bloque 3: Respaldo JSON + lista plana con divisores de 1px
        FlatCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    AmberGlowButton(
                      expand: true,
                      label: 'Guardar respaldo JSON',
                      isLoading: _isBusy,
                      onPressed: _isBusy ? null : _saveBackupFile,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            expand: true,
                            label: 'Copiar JSON',
                            onPressed: _isBusy ? null : _copyJsonToClipboard,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SecondaryButton(
                            expand: true,
                            label: 'Pegar JSON',
                            onPressed: _isBusy ? null : _openPasteImportDialog,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              for (final b in _backups) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: SopaipaColors.textPrimary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatBackupDate(b.modifiedAt)} · ${_formatBytes(b.sizeBytes)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SopaipaColors.textSecondary,
                                fontFeatures: SopaipaTheme.tabularNums,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SecondaryButton(
                        label: 'Restaurar',
                        ghost: true,
                        onPressed:
                            _isBusy ? null : () => _restoreFromSavedFile(b),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: SopaipaColors.textSecondary,
                        ),
                        onPressed: _isBusy
                            ? null
                            : () async {
                                await _service.deleteSavedBackup(b.path);
                                await _refreshData();
                              },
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

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
          const SizedBox(height: 2),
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
      ),
    );
  }
}

class _PasteJsonBackupDialog extends StatefulWidget {
  const _PasteJsonBackupDialog();

  @override
  State<_PasteJsonBackupDialog> createState() => _PasteJsonBackupDialogState();
}

class _PasteJsonBackupDialogState extends State<_PasteJsonBackupDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && mounted) {
      setState(() => _controller.text = data!.text!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pegar respaldo JSON'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              minLines: 5,
              maxLines: 9,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '{ "app": "sopaipillapp", ... }',
              ),
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              label: 'Pegar del portapapeles',
              onPressed: _pasteFromClipboard,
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
          label: 'Continuar',
          onPressed: _controller.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_controller.text),
        ),
      ],
    );
  }
}
