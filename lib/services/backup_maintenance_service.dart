import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/backup_models.dart';
import '../models/food_models.dart';
import 'progress_calculator.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BackupMaintenanceService {
  BackupMaintenanceService({
    this.databaseOverride,
    this.backupDirectoryOverride,
  });

  final Database? databaseOverride;
  final Directory? backupDirectoryOverride;

  static const int currentBackupFormatVersion = 1;
  static const String appIdentifier = 'sopaipillapp';
  static const Set<String> _acceptedAppIdentifiers = {
    'sopaipillapp',
    'sopaipa',
  };

  Future<Database> get _db async =>
      databaseOverride ?? await AppDatabase.instance.database;

  Future<Directory> _resolveBackupDir() async {
    if (backupDirectoryOverride != null) {
      await backupDirectoryOverride!.create(recursive: true);
      return backupDirectoryOverride!;
    }
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, 'sopaipa_backups'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<StorageStats> getStorageStats() async {
    final db = await _db;

    Future<int> countTable(String table) async {
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
      return (rows.first['c'] as num?)?.toInt() ?? 0;
    }

    final foodLogs = await countTable('food_logs');
    final compactedDays = await countTable('daily_summaries');
    final customFoods = await countTable('custom_foods');
    final weightLogs = await countTable('weight_logs');
    final waterLogs = await countTable('water_logs');
    final recentOff = await countTable('recent_off_products');

    int bytes = 0;
    final dbPath = db.path;
    if (dbPath.isNotEmpty && dbPath != inMemoryDatabasePath) {
      final file = File(dbPath);
      if (await file.exists()) {
        bytes = await file.length();
      }
    }
    if (bytes == 0) {
      // Estimación liviana cuando corre en memoria (tests).
      final totalRows = foodLogs +
          compactedDays +
          customFoods +
          weightLogs +
          waterLogs +
          recentOff;
      bytes = 16384 + (totalRows * 180);
    }

    return StorageStats(
      foodLogsCount: foodLogs,
      compactedDaysCount: compactedDays,
      customFoodsCount: customFoods,
      weightLogsCount: weightLogs,
      waterLogsCount: waterLogs,
      recentOffCount: recentOff,
      databaseBytes: bytes,
    );
  }

  /// Compacta registros antiguos de `food_logs` anteriores a [retentionDays]
  /// guardando su resumen diario en `daily_summaries` para conservar estadísticas y logros.
  Future<CompactionResult> runCompaction({
    required int? retentionDays,
    required int currentCalorieGoal,
    DateTime? nowOverride,
  }) async {
    if (retentionDays == null || retentionDays <= 0) {
      return const CompactionResult(compactedDays: 0, deletedFoodLogs: 0);
    }

    final db = await _db;
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cutoffDate = today.subtract(Duration(days: retentionDays));
    final cutoffKey = formatDateKey(cutoffDate);
    final nowUtcIso = now.toUtc().toIso8601String();
    final safeGoal = currentCalorieGoal <= 0 ? 2000 : currentCalorieGoal;

    var compactedDays = 0;
    var deletedLogs = 0;

    await db.transaction((txn) async {
      final grouped = await txn.rawQuery(
        '''
        SELECT
          date_key,
          SUM(calories) AS total_calories,
          SUM(protein_grams) AS total_protein,
          SUM(carbs_grams) AS total_carbs,
          SUM(fat_grams) AS total_fat,
          COUNT(*) AS entries_count,
          COUNT(DISTINCT meal_type) AS meals_count
        FROM food_logs
        WHERE date_key < ?
        GROUP BY date_key
        ''',
        [cutoffKey],
      );

      if (grouped.isEmpty) return;

      for (final row in grouped) {
        final dateKey = row['date_key'] as String;
        final existingRows = await txn.query(
          'daily_summaries',
          where: 'date_key = ?',
          whereArgs: [dateKey],
          limit: 1,
        );

        int totalCalories = (row['total_calories'] as num?)?.toInt() ?? 0;
        double totalProtein = (row['total_protein'] as num?)?.toDouble() ?? 0;
        double totalCarbs = (row['total_carbs'] as num?)?.toDouble() ?? 0;
        double totalFat = (row['total_fat'] as num?)?.toDouble() ?? 0;
        int entriesCount = (row['entries_count'] as num?)?.toInt() ?? 0;
        int mealsCount = (row['meals_count'] as num?)?.toInt() ?? 0;
        int goalSnapshot = safeGoal;

        if (existingRows.isNotEmpty) {
          final prev = CompactedDaySummary.fromMap(existingRows.first);
          totalCalories += prev.totalCalories;
          totalProtein += prev.totalProtein;
          totalCarbs += prev.totalCarbs;
          totalFat += prev.totalFat;
          entriesCount += prev.foodEntriesCount;
          if (prev.distinctMealsCount > mealsCount) {
            mealsCount = prev.distinctMealsCount;
          }
          goalSnapshot = prev.calorieGoalSnapshot;
        }

        final goalMet =
            ProgressCalculator.isInHealthyRange(totalCalories, goalSnapshot);

        await txn.insert(
          'daily_summaries',
          {
            'date_key': dateKey,
            'total_calories': totalCalories,
            'total_protein': totalProtein,
            'total_carbs': totalCarbs,
            'total_fat': totalFat,
            'food_entries_count': entriesCount,
            'distinct_meals_count': mealsCount > 5 ? 5 : mealsCount,
            'calorie_goal_snapshot': goalSnapshot,
            'goal_met': goalMet ? 1 : 0,
            'updated_at': nowUtcIso,
            'sync_pending': 1,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        compactedDays++;
      }

      deletedLogs = await txn.delete(
        'food_logs',
        where: 'date_key < ?',
        whereArgs: [cutoffKey],
      );
    });

    return CompactionResult(
      compactedDays: compactedDays,
      deletedFoodLogs: deletedLogs,
    );
  }

  /// Exporta toda la base de datos local a un JSON estructurado listo para restaurar.
  Future<String> exportBackupJson({DateTime? nowOverride}) async {
    final db = await _db;
    final now = (nowOverride ?? DateTime.now()).toUtc();

    final payload = <String, Object?>{
      'app': appIdentifier,
      'formatVersion': currentBackupFormatVersion,
      'exportedAt': now.toIso8601String(),
      'tables': {
        'user_profile': await db.query('user_profile'),
        'custom_foods': await db.query('custom_foods'),
        'food_logs': await db.query('food_logs'),
        'daily_summaries': await db.query('daily_summaries'),
        'water_logs': await db.query('water_logs'),
        'weight_logs': await db.query('weight_logs'),
        'flex_days': await db.query('flex_days'),
        'recent_off_products': await db.query('recent_off_products'),
        'lifetime_counters': await db.query('lifetime_counters'),
        'meal_plans': await db.query('meal_plans'),
        'meal_plan_items': await db.query('meal_plan_items'),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Guarda una copia de seguridad JSON en la carpeta local del dispositivo.
  Future<SavedBackupFile> saveBackupToDevice({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final jsonContent = await exportBackupJson(nowOverride: now);
    final dir = await _resolveBackupDir();

    final stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final fileName = 'sopaipillapp_respaldo_$stamp.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(jsonContent, flush: true);
    final stat = await file.stat();

    return SavedBackupFile(
      path: file.path,
      fileName: fileName,
      modifiedAt: stat.modified,
      sizeBytes: stat.size,
    );
  }

  Future<List<SavedBackupFile>> listSavedBackups() async {
    final dir = await _resolveBackupDir();
    if (!await dir.exists()) return const [];

    final files = <SavedBackupFile>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.json')) {
        final stat = await entity.stat();
        files.add(
          SavedBackupFile(
            path: entity.path,
            fileName: p.basename(entity.path),
            modifiedAt: stat.modified,
            sizeBytes: stat.size,
          ),
        );
      }
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  Future<void> deleteSavedBackup(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<BackupImportResult> importBackupFromFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const BackupFormatException(
        'No se encontró el archivo de respaldo seleccionado.',
      );
    }
    final content = await file.readAsString();
    return importBackupJson(content);
  }

  /// Valida y restaura un respaldo JSON de forma atómica dentro de una transacción.
  Future<BackupImportResult> importBackupJson(String jsonContent) async {
    final trimmed = jsonContent.trim();
    if (trimmed.isEmpty) {
      throw const BackupFormatException('El contenido JSON está vacío.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      throw const BackupFormatException(
        'El texto no tiene un formato JSON válido.',
      );
    }

    if (decoded is! Map) {
      throw const BackupFormatException(
        'Estructura de respaldo inválida: se esperaba un objeto JSON.',
      );
    }

    final root = Map<String, dynamic>.from(decoded);
    if (!_acceptedAppIdentifiers.contains(root['app'])) {
      throw const BackupFormatException(
        'Este archivo no pertenece a un respaldo de Sopaipillapp.',
      );
    }

    final version = (root['formatVersion'] as num?)?.toInt();
    if (version == null || version < 1 || version > currentBackupFormatVersion) {
      throw BackupFormatException(
        'Versión de respaldo no compatible ($version).',
      );
    }

    final rawTables = root['tables'];
    if (rawTables is! Map) {
      throw const BackupFormatException(
        'El respaldo no contiene la sección de tablas.',
      );
    }
    final tables = Map<String, dynamic>.from(rawTables);

    List<Map<String, Object?>> parseRows(
      String key,
      List<String> requiredColumns,
    ) {
      final list = tables[key];
      if (list == null) return const [];
      if (list is! List) {
        throw BackupFormatException('La tabla "$key" tiene formato inválido.');
      }
      final result = <Map<String, Object?>>[];
      for (final item in list) {
        if (item is! Map) {
          throw BackupFormatException(
            'Registro inválido dentro de la tabla "$key".',
          );
        }
        final map = Map<String, Object?>.from(item);
        for (final col in requiredColumns) {
          if (!map.containsKey(col) || map[col] == null) {
            throw BackupFormatException(
              'Falta el campo "$col" en un registro de "$key".',
            );
          }
        }
        result.add(map);
      }
      return result;
    }

    final profiles = parseRows('user_profile', [
      'id',
      'sex',
      'age',
      'weight_kg',
      'target_weight_kg',
      'height_cm',
      'activity_level',
      'goal_pace',
      'daily_calorie_goal',
      'created_at',
      'updated_at',
    ]);
    final customFoods = parseRows('custom_foods', [
      'id',
      'name',
      'calories',
      'created_at',
      'updated_at',
    ]);
    final foodLogs = parseRows('food_logs', [
      'id',
      'date_key',
      'meal_type',
      'name',
      'calories',
      'logged_at',
      'updated_at',
    ]);
    final dailySummaries = parseRows('daily_summaries', [
      'date_key',
      'total_calories',
      'updated_at',
    ]);
    final waterLogs = parseRows('water_logs', [
      'date_key',
      'glasses',
      'updated_at',
    ]);
    final weightLogs = parseRows('weight_logs', [
      'id',
      'logged_at',
      'weight_kg',
      'updated_at',
    ]);
    final flexDays = parseRows('flex_days', ['date_key', 'updated_at']);
    final recentOff = parseRows('recent_off_products', [
      'code',
      'name',
      'kcal_per_100g',
      'last_used_at',
    ]);
    final lifetimeCounters = parseRows('lifetime_counters', [
      'counter_key',
      'int_value',
      'updated_at',
    ]);
    final mealPlans = parseRows('meal_plans', [
      'id',
      'name',
      'target_calories_snapshot',
      'created_at',
      'updated_at',
    ]);
    final mealPlanItems = parseRows('meal_plan_items', [
      'id',
      'plan_id',
      'day_of_week',
      'meal_type',
      'name',
      'calories',
    ]);

    final db = await _db;
    await db.transaction((txn) async {
      for (final table in const [
        'meal_plan_items',
        'meal_plans',
        'food_logs',
        'daily_summaries',
        'water_logs',
        'weight_logs',
        'flex_days',
        'recent_off_products',
        'lifetime_counters',
        'custom_foods',
        'user_profile',
      ]) {
        await txn.delete(table);
      }

      Future<void> insertAll(
        String table,
        List<Map<String, Object?>> rows,
      ) async {
        for (final row in rows) {
          await txn.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await insertAll('user_profile', profiles);
      await insertAll('custom_foods', customFoods);
      await insertAll('food_logs', foodLogs);
      await insertAll('daily_summaries', dailySummaries);
      await insertAll('water_logs', waterLogs);
      await insertAll('weight_logs', weightLogs);
      await insertAll('flex_days', flexDays);
      await insertAll('recent_off_products', recentOff);
      await insertAll('lifetime_counters', lifetimeCounters);
      await insertAll('meal_plans', mealPlans);
      await insertAll('meal_plan_items', mealPlanItems);
    });

    return BackupImportResult(
      hasProfile: profiles.isNotEmpty,
      foodLogsRestored: foodLogs.length,
      compactedDaysRestored: dailySummaries.length,
      customFoodsRestored: customFoods.length,
      weightLogsRestored: weightLogs.length,
      waterDaysRestored: waterLogs.length,
    );
  }
}
