import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/food_models.dart';
import '../models/progress_models.dart';

class ProgressRepository {
  ProgressRepository({this.databaseOverride});

  final Database? databaseOverride;

  Future<Database> get _db async =>
      databaseOverride ?? await AppDatabase.instance.database;

  Future<List<WeightLog>> getWeightLogs() async {
    final db = await _db;
    final rows = await db.query(
      'weight_logs',
      orderBy: 'logged_at ASC',
    );
    return rows.map(WeightLog.fromMap).toList();
  }

  Future<void> saveWeightLog(WeightLog log) async {
    final db = await _db;
    await db.insert(
      'weight_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteWeightLog(String id) async {
    final db = await _db;
    await db.delete(
      'weight_logs',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, int>> getDailyCaloriesTotals() async {
    final db = await _db;
    final map = <String, int>{};

    final summaryRows = await db.query(
      'daily_summaries',
      columns: ['date_key', 'total_calories'],
    );
    for (final row in summaryRows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        map[key] = (row['total_calories'] as num?)?.toInt() ?? 0;
      }
    }

    final rows = await db.rawQuery('''
      SELECT date_key, SUM(calories) AS total_calories
      FROM food_logs
      GROUP BY date_key
    ''');
    for (final row in rows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        final add = (row['total_calories'] as num?)?.toInt() ?? 0;
        map[key] = (map[key] ?? 0) + add;
      }
    }
    return map;
  }

  Future<Map<String, int>> getDailyWaterTotals() async {
    final db = await _db;
    final rows = await db.query('water_logs', columns: ['date_key', 'glasses']);
    final map = <String, int>{};
    for (final row in rows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        map[key] = (row['glasses'] as num?)?.toInt() ?? 0;
      }
    }
    return map;
  }

  Future<int> getFoodLogsCount() async {
    final db = await _db;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM food_logs');
    final active = (rows.first['c'] as num?)?.toInt() ?? 0;
    final compactedRows = await db.rawQuery(
      'SELECT COALESCE(SUM(food_entries_count), 0) AS c FROM daily_summaries',
    );
    final compacted = (compactedRows.first['c'] as num?)?.toInt() ?? 0;
    return active + compacted;
  }

  Future<int> getCustomFoodsCount() async {
    final db = await _db;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM custom_foods');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<int> getFavoriteFoodsCount() async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM custom_foods WHERE is_favorite = 1',
    );
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<int> getRecentOffProductsCount() async {
    final db = await _db;
    final rows =
        await db.rawQuery('SELECT COUNT(*) AS c FROM recent_off_products');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }

  Future<int> getSopaipillaLifetimeCount() async {
    final db = await _db;
    final rows = await db.query(
      'lifetime_counters',
      columns: ['int_value'],
      where: 'counter_key = ?',
      whereArgs: [SopaipillaMatcher.counterKey],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['int_value'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, double>> getDailyProteinTotals() async {
    final db = await _db;
    final map = <String, double>{};

    final summaryRows = await db.query(
      'daily_summaries',
      columns: ['date_key', 'total_protein'],
    );
    for (final row in summaryRows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        map[key] = (row['total_protein'] as num?)?.toDouble() ?? 0;
      }
    }

    final rows = await db.rawQuery('''
      SELECT date_key, SUM(protein_grams) AS total_protein
      FROM food_logs
      GROUP BY date_key
    ''');
    for (final row in rows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        final add = (row['total_protein'] as num?)?.toDouble() ?? 0;
        map[key] = (map[key] ?? 0) + add;
      }
    }
    return map;
  }

  Future<Map<String, int>> getDailyMealTypeCounts() async {
    final db = await _db;
    final map = <String, int>{};

    final summaryRows = await db.query(
      'daily_summaries',
      columns: ['date_key', 'distinct_meals_count'],
    );
    for (final row in summaryRows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        map[key] = (row['distinct_meals_count'] as num?)?.toInt() ?? 0;
      }
    }

    final rows = await db.rawQuery('''
      SELECT date_key, COUNT(DISTINCT meal_type) AS meal_count
      FROM food_logs
      GROUP BY date_key
    ''');
    for (final row in rows) {
      final key = row['date_key'] as String?;
      if (key != null) {
        final count = (row['meal_count'] as num?)?.toInt() ?? 0;
        final prev = map[key] ?? 0;
        map[key] = count > prev ? count : prev;
      }
    }
    return map;
  }

  Future<Set<String>> getFlexDays() async {
    final db = await _db;
    final rows = await db.query('flex_days', columns: ['date_key']);
    return rows.map((r) => r['date_key'] as String).toSet();
  }

  Future<void> setFlexDay(String dateKey, bool enabled) async {
    final db = await _db;
    if (enabled) {
      await db.insert(
        'flex_days',
        {
          'date_key': dateKey,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete(
        'flex_days',
        where: 'date_key = ?',
        whereArgs: [dateKey],
      );
    }
  }
}
