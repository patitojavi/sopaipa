import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import '../theme/sopaipa_theme.dart';
import 'sopaipa_buttons.dart';

Future<void> showActivityInfoSheet(
  BuildContext context, {
  ActivityLevel? focusLevel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: SopaipaColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: SopaipaRadii.cardRadius),
      side: BorderSide(color: SopaipaColors.border, width: 1),
    ),
    builder: (sheetContext) => _ActivityInfoSheet(focusLevel: focusLevel),
  );
}

class _ActivityInfoSheet extends StatelessWidget {
  const _ActivityInfoSheet({this.focusLevel});

  final ActivityLevel? focusLevel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '¿Qué significa cada nivel de actividad?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => Navigator.of(sheetContextOrContext(context)).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'El nivel de actividad estima cuánta energía gastas al día según tu trabajo y el ejercicio que haces en una semana normal. Si dudas entre dos opciones, elige la más baja.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: SopaipaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            for (final level in ActivityLevel.values) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: focusLevel == level
                      ? SopaipaColors.inputFill
                      : Colors.transparent,
                  borderRadius: SopaipaRadii.card,
                  border: Border.all(
                    color: focusLevel == level
                        ? SopaipaColors.amber
                        : SopaipaColors.border,
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          level.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: focusLevel == level
                                ? SopaipaColors.amber
                                : SopaipaColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            level.description,
                            style: const TextStyle(
                              fontSize: 11,
                              color: SopaipaColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      level.detailedExplanation,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: SopaipaColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 6),
            AmberGlowButton(
              expand: true,
              label: 'Entendido',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  BuildContext sheetContextOrContext(BuildContext context) => context;
}

Future<void> showMacrosInfoSheet(
  BuildContext context, {
  int? proteinPct,
  int? carbsPct,
  int? fatPct,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: SopaipaColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: SopaipaRadii.cardRadius),
      side: BorderSide(color: SopaipaColors.border, width: 1),
    ),
    builder: (_) => _MacrosInfoSheet(
      proteinPct: proteinPct,
      carbsPct: carbsPct,
      fatPct: fatPct,
    ),
  );
}

class _MacrosInfoSheet extends StatelessWidget {
  const _MacrosInfoSheet({
    this.proteinPct,
    this.carbsPct,
    this.fatPct,
  });

  final int? proteinPct;
  final int? carbsPct;
  final int? fatPct;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Entendiendo los macronutrientes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: SopaipaColors.textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Los macronutrientes son los tres grandes grupos de nutrientes que te entregan energía (calorías) todos los días.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: SopaipaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SopaipaColors.inputFill,
                borderRadius: SopaipaRadii.card,
                border: Border.all(color: SopaipaColors.protein, width: 1),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '¿Por qué suele convenir consumir más proteína?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: SopaipaColors.protein,
                    ),
                  ),
                  SizedBox(height: 8),
                  _InfoBullet(
                    title: 'Mayor saciedad',
                    body:
                        'Te mantiene satisfecho por más horas, reduciendo los antojos cuando quieres bajar de peso.',
                  ),
                  SizedBox(height: 6),
                  _InfoBullet(
                    title: 'Protege y construye músculo',
                    body:
                        'Evita perder masa muscular durante un déficit calórico y ayuda a recuperarte al entrenar.',
                  ),
                  SizedBox(height: 6),
                  _InfoBullet(
                    title: 'Más gasto energético al digerirla',
                    body:
                        'Tu cuerpo usa más energía digiriendo proteína (~20–30%) que carbohidratos (~5–10%) o grasas (~0–3%).',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _MacroDetailTile(
              color: SopaipaColors.protein,
              title: 'Proteína · 4 kcal/g',
              percentage: proteinPct,
              body:
                  'Es el ladrillo del cuerpo: músculos, piel y recuperación. Ejemplos: pollo, huevos, pescado, atún, yogur griego, legumbres y carne magra.',
            ),
            const SizedBox(height: 8),
            _MacroDetailTile(
              color: SopaipaColors.carbs,
              title: 'Carbohidratos · 4 kcal/g',
              percentage: carbsPct,
              body:
                  'Son tu fuente rápida de energía para moverte, entrenar y concentrarte. Ejemplos: avena, arroz, papas, fideos, frutas y pan integral.',
            ),
            const SizedBox(height: 8),
            _MacroDetailTile(
              color: SopaipaColors.fat,
              title: 'Grasas · 9 kcal/g',
              percentage: fatPct,
              body:
                  'Clave para tus hormonas y absorber vitaminas. Aportan más calorías por gramo, por eso se cuidan las porciones. Ejemplos: palta, aceite de oliva, frutos secos y yema de huevo.',
            ),
            const SizedBox(height: 14),
            AmberGlowButton(
              expand: true,
              label: 'Listo, entendido',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  const _InfoBullet({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          height: 1.35,
          color: SopaipaColors.textSecondary,
        ),
        children: [
          TextSpan(
            text: '• $title: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: SopaipaColors.textPrimary,
            ),
          ),
          TextSpan(text: body),
        ],
      ),
    );
  }
}

class _MacroDetailTile extends StatelessWidget {
  const _MacroDetailTile({
    required this.color,
    required this.title,
    required this.body,
    this.percentage,
  });

  final Color color;
  final String title;
  final String body;
  final int? percentage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: SopaipaRadii.card,
        border: Border.all(color: SopaipaColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.all(Radius.circular(2)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SopaipaColors.textPrimary,
                    fontFeatures: SopaipaTheme.tabularNums,
                  ),
                ),
              ),
              if (percentage != null)
                Text(
                  'Actual: $percentage%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                    fontFeatures: SopaipaTheme.tabularNums,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: SopaipaColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
