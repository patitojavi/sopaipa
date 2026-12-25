import 'package:material_ui/material_ui.dart';

/// Sistema de color técnico y sobrio para Sopaipa (anti-genérico, sin colores chillones).
class SopaipaColors {
  const SopaipaColors._();

  /// Fondo base obligatorio
  static const Color background = Color(0xFF121316);

  /// Superficie de cards (1 sola capa por bloque)
  static const Color surface = Color(0xFF1C1F26);

  /// Fondo sutil para inputs y pistas de progreso
  static const Color inputFill = Color(0xFF15171C);

  /// Pista inactiva de barras
  static const Color track = Color(0xFF252932);

  /// Borde y divisor obligatorio de 1px
  static const Color border = Color(0xFF2A2F3A);

  /// Acento primario (solo acción primaria y foco clave)
  static const Color amber = Color(0xFFE59A2B);

  /// Texto principal
  static const Color textPrimary = Color(0xFFF3F4F6);

  /// Texto secundario / metadatos
  static const Color textSecondary = Color(0xFF9CA3AF);

  /// Texto terciario / deshabilitado
  static const Color textMuted = Color(0xFF6B7280);

  /// Proteína / estado cumplido
  static const Color protein = Color(0xFF34D399);

  /// Macros secundarios sobrios (sin arcoíris SaaS)
  static const Color carbs = Color(0xFFD6B370);
  static const Color fat = Color(0xFF94A3B8);

  /// Límite excedido
  static const Color warning = Color(0xFFF87171);

  /// Tinta oscura sobre botón primario #E59A2B
  static const Color onAmber = Color(0xFF121316);
}

class SopaipaRadii {
  const SopaipaRadii._();

  /// 6px obligatorio en botones, inputs, chips y controles
  static const Radius controlRadius = Radius.circular(6);
  static const BorderRadius control = BorderRadius.all(controlRadius);

  /// 8px obligatorio en cards, diálogos y hojas
  static const Radius cardRadius = Radius.circular(8);
  static const BorderRadius card = BorderRadius.all(cardRadius);

  /// 2px en barras métricas delgadas (prohibido pill)
  static const BorderRadius bar = BorderRadius.all(Radius.circular(2));
}

class SopaipaTheme {
  const SopaipaTheme._();

  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  static ThemeData buildDarkTheme() {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: SopaipaColors.amber,
      onPrimary: SopaipaColors.onAmber,
      primaryContainer: SopaipaColors.surface,
      onPrimaryContainer: SopaipaColors.textPrimary,
      secondary: SopaipaColors.protein,
      onSecondary: SopaipaColors.onAmber,
      secondaryContainer: SopaipaColors.surface,
      onSecondaryContainer: SopaipaColors.textPrimary,
      tertiary: SopaipaColors.textSecondary,
      onTertiary: SopaipaColors.onAmber,
      tertiaryContainer: SopaipaColors.surface,
      onTertiaryContainer: SopaipaColors.textPrimary,
      error: SopaipaColors.warning,
      onError: SopaipaColors.onAmber,
      errorContainer: SopaipaColors.surface,
      onErrorContainer: SopaipaColors.warning,
      surface: SopaipaColors.background,
      onSurface: SopaipaColors.textPrimary,
      onSurfaceVariant: SopaipaColors.textSecondary,
      surfaceContainerLowest: SopaipaColors.background,
      surfaceContainerLow: SopaipaColors.inputFill,
      surfaceContainer: SopaipaColors.surface,
      surfaceContainerHigh: SopaipaColors.surface,
      surfaceContainerHighest: SopaipaColors.track,
      outline: SopaipaColors.border,
      outlineVariant: SopaipaColors.border,
    );

    final baseText = ThemeData.dark(useMaterial3: true).textTheme.apply(
          bodyColor: SopaipaColors.textPrimary,
          displayColor: SopaipaColors.textPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SopaipaColors.background,
      canvasColor: SopaipaColors.surface,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.white.withValues(alpha: 0.04),
      hoverColor: Colors.transparent,
      textTheme: baseText.copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          fontFeatures: tabularNums,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          fontFeatures: tabularNums,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 14,
          color: SopaipaColors.textPrimary,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          fontSize: 12,
          color: SopaipaColors.textSecondary,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: baseText.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          fontSize: 11,
          color: SopaipaColors.textSecondary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SopaipaColors.background,
        foregroundColor: SopaipaColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(
          bottom: BorderSide(color: SopaipaColors.border, width: 1),
        ),
      ),
      cardTheme: const CardThemeData(
        color: SopaipaColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: SopaipaRadii.card,
          side: BorderSide(color: SopaipaColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SopaipaColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: SopaipaColors.inputFill,
        isDense: true,
        hintStyle: TextStyle(color: SopaipaColors.textMuted, fontSize: 13),
        labelStyle: TextStyle(color: SopaipaColors.textSecondary, fontSize: 13),
        floatingLabelStyle: TextStyle(
          color: SopaipaColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: SopaipaRadii.control,
          borderSide: BorderSide(color: SopaipaColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SopaipaRadii.control,
          borderSide: BorderSide(color: SopaipaColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SopaipaRadii.control,
          borderSide: BorderSide(color: SopaipaColors.amber, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SopaipaRadii.control,
          borderSide: BorderSide(color: SopaipaColors.warning, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: SopaipaRadii.control,
          borderSide: BorderSide(color: SopaipaColors.warning, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SopaipaColors.amber,
          foregroundColor: SopaipaColors.onAmber,
          disabledBackgroundColor: SopaipaColors.track,
          disabledForegroundColor: SopaipaColors.textMuted,
          elevation: 0,
          minimumSize: const Size(0, 42),
          maximumSize: const Size(double.infinity, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: SopaipaRadii.control,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: SopaipaColors.textPrimary,
          disabledForegroundColor: SopaipaColors.textMuted,
          elevation: 0,
          minimumSize: const Size(0, 40),
          maximumSize: const Size(double.infinity, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          side: const BorderSide(color: SopaipaColors.border, width: 1),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: SopaipaRadii.control,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: SopaipaColors.textSecondary,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: SopaipaRadii.control,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: Colors.transparent,
        disabledColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const BorderSide(color: SopaipaColors.amber, width: 1);
          }
          return const BorderSide(color: SopaipaColors.border, width: 1);
        }),
        labelStyle: const TextStyle(
          color: SopaipaColors.textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        secondaryLabelStyle: const TextStyle(
          color: SopaipaColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: SopaipaRadii.control,
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: SopaipaColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: SopaipaRadii.card,
          side: BorderSide(color: SopaipaColors.border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SopaipaColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: SopaipaRadii.cardRadius),
          side: BorderSide(color: SopaipaColors.border, width: 1),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: SopaipaColors.textPrimary,
        unselectedLabelColor: SopaipaColors.textSecondary,
        indicatorColor: SopaipaColors.amber,
        dividerColor: SopaipaColors.border,
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SopaipaColors.amber,
        linearTrackColor: SopaipaColors.track,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SopaipaColors.onAmber;
          }
          return SopaipaColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SopaipaColors.amber;
          }
          return Colors.transparent;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SopaipaColors.amber;
          }
          return SopaipaColors.border;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        side: const BorderSide(color: SopaipaColors.border, width: 1.2),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SopaipaColors.amber;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(SopaipaColors.onAmber),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SopaipaColors.amber;
          }
          return SopaipaColors.textSecondary;
        }),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: SopaipaColors.surface,
        elevation: 0,
        contentTextStyle: TextStyle(
          color: SopaipaColors.textPrimary,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: SopaipaRadii.card,
          side: BorderSide(color: SopaipaColors.border, width: 1),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: SopaipaColors.amber,
        inactiveTrackColor: SopaipaColors.track,
        thumbColor: SopaipaColors.textPrimary,
        trackHeight: 3,
        overlayShape: SliderComponentShape.noOverlay,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all(const Size(0, 40)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return SopaipaColors.inputFill;
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return SopaipaColors.textPrimary;
            }
            return SopaipaColors.textSecondary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const BorderSide(color: SopaipaColors.amber, width: 1);
            }
            return const BorderSide(color: SopaipaColors.border, width: 1);
          }),
          shape: WidgetStateProperty.all(
            const RoundedRectangleBorder(borderRadius: SopaipaRadii.control),
          ),
        ),
      ),
    );
  }
}
