import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/backup_models.dart';
import '../models/food_models.dart';
import '../models/off_product.dart';

class FoodLogRepository {
  FoodLogRepository({this.databaseOverride});

  final Database? databaseOverride;

  Future<Database> get _db async =>
      databaseOverride ?? await AppDatabase.instance.database;

  Future<List<FoodLogEntry>> getLogsForDate(String dateKey) async {
    final db = await _db;
    final rows = await db.query(
      'food_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'logged_at ASC',
    );
    return rows.map(FoodLogEntry.fromMap).toList();
  }

  Future<CompactedDaySummary?> getCompactedSummary(String dateKey) async {
    final db = await _db;
    final rows = await db.query(
      'daily_summaries',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CompactedDaySummary.fromMap(rows.first);
  }

  Future<void> addFoodLog(FoodLogEntry entry) async {
    final db = await _db;
    await db.insert(
      'food_logs',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateFoodLog(FoodLogEntry entry) async {
    final db = await _db;
    await db.update(
      'food_logs',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteFoodLog(String id) async {
    final db = await _db;
    await db.delete(
      'food_logs',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getWaterGlasses(String dateKey) async {
    final db = await _db;
    final rows = await db.query(
      'water_logs',
      columns: ['glasses'],
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['glasses'] as num?)?.toInt() ?? 0;
  }

  Future<void> setWaterGlasses(String dateKey, int glasses) async {
    final db = await _db;
    final safeGlasses = glasses < 0 ? 0 : glasses;
    await db.insert(
      'water_logs',
      {
        'date_key': dateKey,
        'glasses': safeGlasses,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'sync_pending': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<CustomFood>> getCustomFoods({
    bool favoritesOnly = false,
    String query = '',
  }) async {
    final db = await _db;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (favoritesOnly) {
      whereClauses.add('is_favorite = 1');
    }
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      whereClauses.add('(name LIKE ? OR COALESCE(brand, \'\') LIKE ?)');
      whereArgs.addAll(['%$trimmed%', '%$trimmed%']);
    }

    final rows = await db.query(
      'custom_foods',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'is_favorite DESC, name COLLATE NOCASE ASC',
    );
    return rows.map(CustomFood.fromMap).toList();
  }

  Future<void> saveCustomFood(CustomFood food) async {
    final db = await _db;
    await db.insert(
      'custom_foods',
      food.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> toggleFavorite(String id, bool isFavorite) async {
    final db = await _db;
    await db.update(
      'custom_foods',
      {
        'is_favorite': isFavorite ? 1 : 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'sync_pending': 1,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteCustomFood(String id) async {
    final db = await _db;
    await db.delete(
      'custom_foods',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<OffProduct>> getRecentOffProducts({int limit = 25}) async {
    final db = await _db;
    final rows = await db.query(
      'recent_off_products',
      orderBy: 'last_used_at DESC',
      limit: limit,
    );
    return rows.map(OffProduct.fromMap).toList();
  }

  Future<void> saveRecentOffProduct(OffProduct product) async {
    final db = await _db;
    await db.insert(
      'recent_off_products',
      product.copyWith(lastUsedAt: DateTime.now()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecentOffProduct(String code) async {
    final db = await _db;
    await db.delete(
      'recent_off_products',
      where: 'code = ?',
      whereArgs: [code],
    );
  }

  Future<int> getLifetimeCounter(String counterKey) async {
    final db = await _db;
    final rows = await db.query(
      'lifetime_counters',
      columns: ['int_value'],
      where: 'counter_key = ?',
      whereArgs: [counterKey],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['int_value'] as num?)?.toInt() ?? 0;
  }

  /// Incrementa de forma permanente un contador eterno y devuelve el nuevo total.
  Future<int> incrementLifetimeCounter(String counterKey, int delta) async {
    if (delta <= 0) return getLifetimeCounter(counterKey);
    final db = await _db;
    return db.transaction<int>((txn) async {
      final rows = await txn.query(
        'lifetime_counters',
        columns: ['int_value'],
        where: 'counter_key = ?',
        whereArgs: [counterKey],
        limit: 1,
      );
      final current =
          rows.isEmpty ? 0 : ((rows.first['int_value'] as num?)?.toInt() ?? 0);
      final next = current + delta;
      await txn.insert(
        'lifetime_counters',
        {
          'counter_key': counterKey,
          'int_value': next,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return next;
    });
  }
}
