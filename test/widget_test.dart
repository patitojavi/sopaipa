import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sopaipa/data/app_database.dart';
import 'package:sopaipa/main.dart';
import 'package:sopaipa/models/food_models.dart';
import 'package:sopaipa/models/progress_models.dart';
import 'package:sopaipa/models/user_profile.dart';
import 'package:sopaipa/providers/daily_log_provider.dart';
import 'package:sopaipa/providers/profile_provider.dart';
import 'package:sopaipa/providers/progress_provider.dart';
import 'package:sopaipa/repositories/food_log_repository.dart';
import 'package:sopaipa/repositories/profile_repository.dart';
import 'package:sopaipa/repositories/progress_repository.dart';
import 'package:sopaipa/services/backup_maintenance_service.dart';
import 'package:sopaipa/services/calorie_calculator.dart';
import 'package:sopaipa/services/open_food_facts_service.dart';
import 'package:sopaipa/services/progress_calculator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('CalorieCalculator (Mifflin-St Jeor)', () {
    test('calcula TMB, TDEE, déficit recomendado y macros para hombre', () {
      final res = CalorieCalculator.calculate(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderate,
        goalPace: GoalPace.recommended,
      );

      expect(res.bmr, 1780);
      expect(res.tdee, closeTo(2759, 0.01));
      expect(res.safetyFloorApplied, isFalse);
      expect(res.targetCalories, 2259);
      expect(res.proteinGrams, ((2259 * 0.30) / 4).round());
      expect(res.carbsGrams, ((2259 * 0.40) / 4).round());
      expect(res.fatGrams, ((2259 * 0.30) / 9).round());
    });

    test('respeta el piso mínimo saludable de 1200 kcal en mujeres', () {
      final res = CalorieCalculator.calculate(
        sex: BiologicalSex.female,
        weightKg: 52,
        heightCm: 158,
        age: 35,
        activityLevel: ActivityLevel.sedentary,
        goalPace: GoalPace.intense,
      );

      expect(res.bmr, closeTo(1171.5, 0.01));
      expect(res.safetyFloorApplied, isTrue);
      expect(res.minSafeCalories, 1200);
      expect(res.targetCalories, 1200);
    });

    test('respeta el piso mínimo saludable de 1500 kcal en hombres', () {
      final res = CalorieCalculator.calculate(
        sex: BiologicalSex.male,
        weightKg: 60,
        heightCm: 165,
        age: 45,
        activityLevel: ActivityLevel.sedentary,
        goalPace: GoalPace.intense,
      );

      expect(res.safetyFloorApplied, isTrue);
      expect(res.minSafeCalories, 1500);
      expect(res.targetCalories, 1500);
    });

    test('calcula superávit calórico para subir de peso', () {
      final res = CalorieCalculator.calculate(
        sex: BiologicalSex.male,
        weightKg: 65,
        heightCm: 175,
        age: 25,
        activityLevel: ActivityLevel.moderate,
        goalPace: GoalPace.gainRecommended,
      );

      expect(res.safetyFloorApplied, isFalse);
      expect(res.targetCalories, (res.tdee + 500).round());
    });
  });

  group('OpenFoodFactsService y OffProduct', () {
    test('parsea Search-a-licious (hits + brands lista con prefijo xx:)', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'search.openfoodfacts.org');
        expect(request.url.queryParameters['langs'], 'es');
        expect(request.url.queryParameters['q'], 'yogur');

        final payload = {
          'hits': [
            {
              'code': '7790080065145',
              'product_name': 'Yogs Firme Natural',
              'brands': ['xx:sancor', 'xx:yogs'],
              'nutriscore_grade': 'unknown',
              'serving_size': '190 g',
              'serving_quantity': 190,
              'nutriments': {
                'energy-kcal_100g': 66.3,
                'proteins_100g': 4.2,
                'carbohydrates_100g': 5.8,
                'fat_100g': 3.0,
              },
            },
          ],
        };
        return http.Response(jsonEncode(payload), 200);
      });

      final service = OpenFoodFactsService(client: mockClient);
      final products = await service.searchProducts('yogur');

      expect(products.length, 1);
      expect(products.first.brand, 'sancor, yogs');
      expect(products.first.nutriScore, isNull);
      expect(products.first.caloriesForGrams(190), 126);
    });

    test('hace fallback al endpoint legacy si Search-a-licious devuelve 503', () async {
      var calls = 0;
      final mockClient = MockClient((request) async {
        calls++;
        if (request.url.host == 'search.openfoodfacts.org') {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'products': [
              {
                'code': '7801234567890',
                'product_name_es': 'Yogur Griego Natural',
                'brands': 'Soprole',
                'nutriscore_grade': 'A',
                'nutriments': {
                  'energy-kcal_100g': 90,
                  'proteins_100g': 10,
                  'carbohydrates_100g': 4.5,
                  'fat_100g': 3.5,
                },
              },
            ],
          }),
          200,
        );
      });

      final service = OpenFoodFactsService(client: mockClient);
      final products = await service.searchProducts('yogur');

      expect(calls, 2);
      expect(products.length, 1);
      expect(products.first.name, 'Yogur Griego Natural');
      expect(products.first.nutriScore, 'a');
    });
  });

  group('ProgressCalculator (Peso, Tendencia 7 días, Rachas y Medallas)', () {
    test('calcula media móvil de 7 días, progreso y semanas estimadas', () {
      final base = DateTime(2026, 12, 1);
      final logs = [
        WeightLog(
          id: '1',
          loggedAt: base,
          weightKg: 80.0,
          updatedAt: base,
        ),
        WeightLog(
          id: '2',
          loggedAt: base.add(const Duration(days: 7)),
          weightKg: 78.5,
          updatedAt: base.add(const Duration(days: 7)),
        ),
        WeightLog(
          id: '3',
          loggedAt: base.add(const Duration(days: 14)),
          weightKg: 78.0,
          updatedAt: base.add(const Duration(days: 14)),
        ),
      ];

      final summary = ProgressCalculator.calculateWeightSummary(
        logs: logs,
        targetWeightKg: 72.0,
        fallbackInitialWeightKg: 80.0,
      );

      expect(summary.initialWeightKg, 80.0);
      expect(summary.currentWeightKg, 78.0);
      expect(summary.currentTrendKg, closeTo(78.0, 0.01));
      expect(summary.changeFromInitialKg, closeTo(-2.0, 0.01));
      expect(summary.changeLast7DaysKg, closeTo(-0.5, 0.01));
      expect(summary.progressRatio, closeTo(0.25, 0.01));
      expect(summary.estimatedWeeksRemaining, closeTo(6.0, 0.01));
    });

    test('calcula rachas con día flexible, XP, niveles y medallas', () {
      final today = DateTime(2026, 12, 24);
      final d1 = formatDateKey(today.subtract(const Duration(days: 2)));
      final d2 = formatDateKey(today.subtract(const Duration(days: 1)));
      final d3 = formatDateKey(today);

      final weightSummary = ProgressCalculator.calculateWeightSummary(
        logs: [
          WeightLog(
            id: 'w1',
            loggedAt: today.subtract(const Duration(days: 10)),
            weightKg: 80,
            updatedAt: today,
          ),
          WeightLog(
            id: 'w2',
            loggedAt: today,
            weightKg: 78,
            updatedAt: today,
          ),
        ],
        targetWeightKg: 72,
        fallbackInitialWeightKg: 80,
      );

      final g = ProgressCalculator.calculateGamification(
        dailyCaloriesByDate: {
          d1: 2000, // en meta 85%-105%
          d2: 2600, // fuera de meta, cubierto por día flexible
          d3: 1900, // en meta
        },
        dailyWaterByDate: {d1: 8, d2: 8, d3: 8},
        flexDayDates: {d2},
        totalFoodLogCount: 6,
        totalWaterGlasses: 24,
        customFoodCount: 5,
        weightLogCount: 2,
        calorieGoal: 2000,
        waterGoal: 8,
        weightSummary: weightSummary,
        today: today,
      );

      expect(g.loggingStreak, 3);
      expect(g.goalStreak, 3);
      expect(g.waterStreak, 3);
      expect(g.flexDayUsedThisWeek, isTrue);
      expect(g.totalXp, (6 * 10) + (24 * 2) + (2 * 25) + (2 * 50) + (3 * 20) + (5 * 15));
      expect(g.level, (g.totalXp ~/ 200) + 1);

      bool isUnlocked(String id) =>
          g.badges.firstWhere((b) => b.id == id).unlocked;

      expect(isUnlocked('first_day'), isTrue);
      expect(isUnlocked('streak_3'), isTrue);
      expect(isUnlocked('chef_5'), isTrue);
      expect(isUnlocked('weight_1kg'), isTrue);
      expect(isUnlocked('weight_25'), isTrue);
      expect(isUnlocked('streak_7'), isFalse);
      expect(g.badges.length, 20);
    });

    test('adapta hitos de peso y desbloquea logros para subir de peso y nutrición', () {
      final today = DateTime(2026, 12, 24);
      final weightSummary = ProgressCalculator.calculateWeightSummary(
        logs: [
          WeightLog(
            id: 'g1',
            loggedAt: today.subtract(const Duration(days: 14)),
            weightKg: 60.0,
            updatedAt: today,
          ),
          WeightLog(
            id: 'g2',
            loggedAt: today,
            weightKg: 62.0,
            updatedAt: today,
          ),
        ],
        targetWeightKg: 68.0,
        fallbackInitialWeightKg: 60.0,
      );

      expect(weightSummary.goalDirection, GoalDirection.gain);
      expect(weightSummary.progressRatio, closeTo(0.25, 0.01));

      final dKey = formatDateKey(today);
      final g = ProgressCalculator.calculateGamification(
        dailyCaloriesByDate: {dKey: 2600},
        dailyWaterByDate: {dKey: 8},
        dailyProteinByDate: {dKey: 150},
        dailyMealTypeCounts: {dKey: 4},
        flexDayDates: const {},
        totalFoodLogCount: 4,
        totalWaterGlasses: 8,
        customFoodCount: 3,
        favoriteFoodCount: 3,
        recentOffProductsCount: 3,
        weightLogCount: 2,
        calorieGoal: 2600,
        waterGoal: 8,
        proteinGoalGrams: 150,
        weightSummary: weightSummary,
        today: today,
      );

      AchievementBadge badge(String id) =>
          g.badges.firstWhere((b) => b.id == id);

      expect(badge('weight_1kg').title, 'Primer kilo ganado');
      expect(badge('weight_1kg').unlocked, isTrue);
      expect(badge('protein_day').unlocked, isTrue);
      expect(badge('balanced_macros').unlocked, isTrue);
      expect(badge('hydration_1').unlocked, isTrue);
      expect(badge('favorites_3').unlocked, isTrue);
      expect(badge('weight_tracking_2').unlocked, isTrue);
      expect(badge('full_day_4').unlocked, isTrue);
      expect(badge('explorer_off_3').unlocked, isTrue);
    });
  });

  group('Persistencia SQLite v5, Fase 5 (Compactación y Respaldo JSON) y UI', () {
    late Database db;
    late ProfileRepository profileRepo;
    late FoodLogRepository foodRepo;
    late ProgressRepository progressRepo;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, _) => AppDatabase.createSchema(db),
        ),
      );
      profileRepo = ProfileRepository(databaseOverride: db);
      foodRepo = FoodLogRepository(databaseOverride: db);
      progressRepo = ProgressRepository(databaseOverride: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('guarda perfil con sync_pending y crea registro de peso inicial', () async {
      final provider = ProfileProvider(repository: profileRepo);
      await provider.loadProfile();
      expect(provider.hasProfile, isFalse);

      await provider.createOrUpdateProfile(
        name: 'Pato',
        sex: BiologicalSex.male,
        age: 28,
        weightKg: 78,
        targetWeightKg: 72,
        heightCm: 175,
        activityLevel: ActivityLevel.light,
        goalPace: GoalPace.recommended,
        proteinPct: 30,
        carbsPct: 40,
        fatPct: 30,
      );

      expect(provider.hasProfile, isTrue);
      expect(provider.profile!.name, 'Pato');
      expect(provider.profile!.syncPending, isTrue);

      final weights = await db.query('weight_logs');
      expect(weights.length, 1);
      expect(weights.first['weight_kg'], 78.0);
      expect(weights.first['sync_pending'], 1);
    });

    test('limita día flexible a 1 por semana y sugiere recálculo de meta', () async {
      final profileProvider = ProfileProvider(repository: profileRepo);
      await profileProvider.createOrUpdateProfile(
        name: 'Pato',
        sex: BiologicalSex.male,
        age: 28,
        weightKg: 78,
        targetWeightKg: 72,
        heightCm: 175,
        activityLevel: ActivityLevel.light,
        goalPace: GoalPace.recommended,
        proteinPct: 30,
        carbsPct: 40,
        fatPct: 30,
      );
      final profile = profileProvider.profile!;
      final progress = ProgressProvider(repository: progressRepo);

      // Jueves 24 dic 2026 y Viernes 25 dic 2026 (misma semana)
      final err1 = await progress.toggleFlexDay(
        DateTime(2026, 12, 24),
        profile,
        todayOverride: DateTime(2026, 12, 24),
      );
      expect(err1, isNull);

      final err2 = await progress.toggleFlexDay(
        DateTime(2026, 12, 25),
        profile,
        todayOverride: DateTime(2026, 12, 25),
      );
      expect(err2, isNotNull);

      final shouldRecalc = await progress.addWeightLog(
        weightKg: 76.5,
        date: DateTime(2026, 12, 24),
        note: 'En ayunas',
        profile: profile,
        todayOverride: DateTime(2026, 12, 24),
      );
      expect(shouldRecalc, isTrue);
    });

    testWidgets('muestra Dashboard con anillo, agua, comidas y navegación', (tester) async {
      final profileProvider = ProfileProvider(repository: profileRepo);
      final dailyProvider = DailyLogProvider(repository: foodRepo);
      final progressProvider = ProgressProvider(repository: progressRepo);

      await tester.runAsync(() async {
        await profileProvider.createOrUpdateProfile(
          name: 'Pato',
          sex: BiologicalSex.male,
          age: 28,
          weightKg: 78,
          targetWeightKg: 72,
          heightCm: 175,
          activityLevel: ActivityLevel.light,
          goalPace: GoalPace.recommended,
          proteinPct: 30,
          carbsPct: 40,
          fatPct: 30,
        );
        await profileProvider.loadProfile();
        await dailyProvider.loadDay(DateTime.now());
        await progressProvider.loadProgress(profileProvider.profile!);
      });

      await tester.pumpWidget(
        SopaipaApp(
          profileProvider: profileProvider,
          dailyLogProvider: dailyProvider,
          progressProvider: progressProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resumen del día'), findsOneWidget);
      expect(find.text('Hidratación'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Peso'), findsOneWidget);
      expect(find.text('Logros'), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);
    });

    test('compacta comidas antiguas (>90 días) conservando resumen, XP y medallas', () async {
      final backupService = BackupMaintenanceService(databaseOverride: db);
      final profileProvider = ProfileProvider(
        repository: profileRepo,
        maintenanceService: backupService,
      );
      final daily = DailyLogProvider(repository: foodRepo);
      final progress = ProgressProvider(repository: progressRepo);

      await profileProvider.createOrUpdateProfile(
        name: 'Pato',
        sex: BiologicalSex.male,
        age: 28,
        weightKg: 78,
        targetWeightKg: 72,
        heightCm: 175,
        activityLevel: ActivityLevel.light,
        goalPace: GoalPace.recommended,
        proteinPct: 30,
        carbsPct: 40,
        fatPct: 30,
        customCalorieGoal: 2000,
      );
      final profile = profileProvider.profile!;

      final today = DateTime(2026, 12, 24);
      final oldDate = today.subtract(const Duration(days: 120));

      // Registrar 4 momentos distintos en día antiguo (2000 kcal, 160g proteína -> cumple meta y 4 momentos)
      await daily.loadDay(oldDate);
      for (final meal in [
        MealType.breakfast,
        MealType.lunch,
        MealType.afternoonSnack,
        MealType.dinner,
      ]) {
        await daily.addManualFoodLog(
          mealType: meal,
          name: 'Comida ${meal.label}',
          servingLabel: '1 plato',
          calories: 500,
          proteinGrams: 40,
          carbsGrams: 45,
          fatGrams: 15,
        );
      }

      // Registrar 1 comida hoy (no debe compactarse)
      await daily.loadDay(today);
      await daily.addManualFoodLog(
        mealType: MealType.breakfast,
        name: 'Desayuno hoy',
        servingLabel: '1 porción',
        calories: 400,
        proteinGrams: 25,
        saveToCustomFoods: true,
      );

      await progress.loadProgress(profile, todayOverride: today);
      final xpBefore = progress.gamification!.totalXp;
      final unlockedBefore = progress.gamification!.unlockedCount;

      // Activar retención de 90 días -> compacta oldDate y conserva today
      final compaction = await profileProvider.updatePreferences(
        retentionDays: 90,
        nowOverride: today,
      );
      expect(compaction.compactedDays, 1);
      expect(compaction.deletedFoodLogs, 4);

      final stats = await backupService.getStorageStats();
      expect(stats.foodLogsCount, 1);
      expect(stats.compactedDaysCount, 1);

      // Al navegar al día antiguo, el resumen compactado mantiene las 2000 kcal y 160g proteína
      await daily.loadDay(oldDate);
      expect(daily.entries, isEmpty);
      expect(daily.compactedSummary, isNotNull);
      expect(daily.compactedSummary!.goalMet, isTrue);
      expect(daily.totalCalories, 2000);
      expect(daily.totalProtein, closeTo(160, 0.01));

      // XP y medallas desbloqueadas permanecen idénticos tras compactar
      await progress.loadProgress(
        profileProvider.profile!,
        todayOverride: today,
      );
      expect(progress.gamification!.totalXp, xpBefore);
      expect(progress.gamification!.unlockedCount, unlockedBefore);
    });

    test('exporta e importa respaldo JSON completo y rechaza JSON inválido', () async {
      final tempDir = await Directory.systemTemp.createTemp('sopaipa_backup_test_');
      try {
        final sourceBackup = BackupMaintenanceService(
          databaseOverride: db,
          backupDirectoryOverride: tempDir,
        );
        final profileProvider = ProfileProvider(
          repository: profileRepo,
          maintenanceService: sourceBackup,
        );
        final daily = DailyLogProvider(repository: foodRepo);

        await profileProvider.createOrUpdateProfile(
          name: 'Pato',
          sex: BiologicalSex.male,
          age: 28,
          weightKg: 78,
          targetWeightKg: 72,
          heightCm: 175,
          activityLevel: ActivityLevel.light,
          goalPace: GoalPace.recommended,
          proteinPct: 30,
          carbsPct: 40,
          fatPct: 30,
        );

        final today = DateTime(2026, 12, 24);
        final oldDate = today.subtract(const Duration(days: 100));
        await daily.loadDay(oldDate);
        await daily.addManualFoodLog(
          mealType: MealType.lunch,
          name: 'Cazuela casera',
          servingLabel: '1 plato',
          calories: 650,
          proteinGrams: 42,
          saveToCustomFoods: true,
        );
        await profileProvider.updatePreferences(
          retentionDays: 90,
          nowOverride: today,
        );

        await daily.loadDay(today);
        await daily.addManualFoodLog(
          mealType: MealType.breakfast,
          name: 'Huevos revueltos',
          servingLabel: '2 unidades',
          calories: 220,
          proteinGrams: 16,
        );
        await daily.incrementWater();
        await daily.incrementWater();

        final savedFile = await sourceBackup.saveBackupToDevice(
          nowOverride: today,
        );
        final listed = await sourceBackup.listSavedBackups();
        expect(listed.length, 1);
        expect(listed.first.fileName, savedFile.fileName);

        // Abrir segunda base limpia para simular otro teléfono
        final targetDb = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 5,
            onCreate: (db, _) => AppDatabase.createSchema(db),
          ),
        );
        try {
          final targetBackup = BackupMaintenanceService(
            databaseOverride: targetDb,
            backupDirectoryOverride: tempDir,
          );

          // JSON inválido debe lanzar BackupFormatException sin romper la base
          await expectLater(
            targetBackup.importBackupJson('{"app": "otra_app"}'),
            throwsA(isA<BackupFormatException>()),
          );

          final restored = await targetBackup.importBackupFromFile(
            savedFile.path,
          );
          expect(restored.hasProfile, isTrue);
          expect(restored.foodLogsRestored, 1);
          expect(restored.compactedDaysRestored, 1);
          expect(restored.customFoodsRestored, 1);
          expect(restored.weightLogsRestored, 1);
          expect(restored.waterDaysRestored, 1);

          final restoredProfile =
              await ProfileRepository(databaseOverride: targetDb).getProfile();
          expect(restoredProfile?.name, 'Pato');
          expect(restoredProfile?.retentionDays, 90);
        } finally {
          await targetDb.close();
        }
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('desbloquea logro oculto de sopaipillas y conserva el contador para siempre (borrado, compactación y respaldo)', () async {
      final tempDir = await Directory.systemTemp.createTemp('sopaipillapp_secret_');
      try {
        final backupService = BackupMaintenanceService(
          databaseOverride: db,
          backupDirectoryOverride: tempDir,
        );
        final profileProvider = ProfileProvider(
          repository: profileRepo,
          maintenanceService: backupService,
        );
        final daily = DailyLogProvider(repository: foodRepo);
        final progress = ProgressProvider(repository: progressRepo);

        await profileProvider.createOrUpdateProfile(
          name: 'Pato',
          sex: BiologicalSex.male,
          age: 28,
          weightKg: 78,
          targetWeightKg: 72,
          heightCm: 175,
          activityLevel: ActivityLevel.light,
          goalPace: GoalPace.recommended,
          proteinPct: 30,
          carbsPct: 40,
          fatPct: 30,
        );
        final today = DateTime(2026, 12, 24);
        final oldDate = today.subtract(const Duration(days: 120));

        // Antes de registrar sopaipillas, el logro oculto NO aparece en la lista
        await progress.loadProgress(profileProvider.profile!, todayOverride: today);
        expect(
          progress.gamification!.badges.any((b) => b.id == 'secret_sopaipilla'),
          isFalse,
        );

        // 1. Primera sopaipilla (hace 120 días, 2 porciones) -> desbloquea por primera vez
        await daily.loadDay(oldDate);
        final ev1 = await daily.addManualFoodLog(
          mealType: MealType.afternoonSnack,
          name: 'Sopaipilla casera',
          servingLabel: '1 unidad',
          calories: 180,
          quantity: 2,
        );
        expect(ev1, isNotNull);
        expect(ev1!.isFirstUnlock, isTrue);
        expect(ev1.newTotal, 2);

        // 2. Registrar "3 sopaipillas con pebre" hoy -> suma 3 (total = 5)
        await daily.loadDay(today);
        final ev2 = await daily.addManualFoodLog(
          mealType: MealType.snacks,
          name: '3 sopaipillas con pebre',
          servingLabel: '1 porción',
          calories: 540,
          quantity: 1,
        );
        expect(ev2, isNotNull);
        expect(ev2!.isFirstUnlock, isFalse);
        expect(ev2.newTotal, 5);

        // 3. Borrar el registro de hoy Y compactar el registro antiguo (>90 días):
        //    el contador eterno debe mantenerse en 5 para siempre.
        await daily.deleteFoodLog(daily.entries.first.id);
        await profileProvider.updatePreferences(
          retentionDays: 90,
          nowOverride: today,
        );

        await progress.loadProgress(profileProvider.profile!, todayOverride: today);
        expect(progress.gamification!.sopaipillaCount, 5);
        final secretBadge = progress.gamification!.badges
            .firstWhere((b) => b.id == 'secret_sopaipilla');
        expect(secretBadge.isSecret, isTrue);
        expect(secretBadge.unlocked, isTrue);
        expect(secretBadge.counterValue, 5);

        // 4. Exportar e importar JSON en otro dispositivo conserva las 5 sopaipillas
        final jsonText = await backupService.exportBackupJson(nowOverride: today);
        final targetDb = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(
            version: 6,
            onCreate: (db, _) => AppDatabase.createSchema(db),
          ),
        );
        try {
          await BackupMaintenanceService(databaseOverride: targetDb)
              .importBackupJson(jsonText);
          final restoredCount = await ProgressRepository(databaseOverride: targetDb)
              .getSopaipillaLifetimeCount();
          expect(restoredCount, 5);
        } finally {
          await targetDb.close();
        }
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('consolida múltiples pesajes del mismo día y conserva medallas de racha histórica', () {
      final today = DateTime(2026, 12, 24);
      final summary = ProgressCalculator.calculateWeightSummary(
        logs: [
          WeightLog(
            id: 'a',
            loggedAt: DateTime(2026, 12, 20, 8, 0),
            weightKg: 80.0,
            updatedAt: today,
          ),
          WeightLog(
            id: 'b',
            loggedAt: DateTime(2026, 12, 20, 21, 0),
            weightKg: 79.6,
            updatedAt: today,
          ),
          WeightLog(
            id: 'c',
            loggedAt: DateTime(2026, 12, 24, 8, 0),
            weightKg: 79.0,
            updatedAt: today,
          ),
        ],
        targetWeightKg: 74.0,
        fallbackInitialWeightKg: 80.0,
      );

      // Dos pesajes el 20/12 producen un único punto diario en el gráfico
      expect(summary.points.length, 2);
      expect(summary.initialWeightKg, 79.6);

      // Racha histórica de 7 días hace un mes (aunque la racha actual sea 0) mantiene desbloqueada streak_7
      final oldStart = DateTime(2026, 11, 1);
      final caloriesMap = <String, int>{
        for (var i = 0; i < 7; i++)
          formatDateKey(oldStart.add(Duration(days: i))): 2000,
      };
      final g = ProgressCalculator.calculateGamification(
        dailyCaloriesByDate: caloriesMap,
        dailyWaterByDate: const {},
        flexDayDates: const {},
        totalFoodLogCount: 7,
        totalWaterGlasses: 0,
        customFoodCount: 0,
        weightLogCount: 3,
        calorieGoal: 2000,
        waterGoal: 8,
        weightSummary: summary,
        today: today,
      );

      expect(g.loggingStreak, 0);
      expect(
        g.badges.firstWhere((b) => b.id == 'streak_7').unlocked,
        isTrue,
      );
    });
  });
}
