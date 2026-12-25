import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/meal_plan_models.dart';

class MealPlanRepository {
  MealPlanRepository({this.databaseOverride});

  final Database? databaseOverride;

  Future<Database> get _db async =>
      databaseOverride ?? await AppDatabase.instance.database;

  Future<List<MealPlan>> getAllPlans() async {
    final db = await _db;
    final planRows = await db.query(
      'meal_plans',
      orderBy: 'is_recommended DESC, is_active DESC, updated_at DESC',
    );
    if (planRows.isEmpty) return const [];

    final itemRows = await db.query(
      'meal_plan_items',
      orderBy: 'day_of_week ASC, sort_order ASC',
    );

    final itemsByPlan = <String, List<MealPlanItem>>{};
    for (final row in itemRows) {
      final item = MealPlanItem.fromMap(row);
      itemsByPlan.putIfAbsent(item.planId, () => []).add(item);
    }

    return planRows
        .map(
          (row) => MealPlan.fromMap(
            row,
            items: itemsByPlan[row['id'] as String] ?? const [],
          ),
        )
        .toList();
  }

  Future<void> savePlan(MealPlan plan) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (plan.isActive) {
        await txn.update('meal_plans', {'is_active': 0});
      }
      await txn.insert(
        'meal_plans',
        plan.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete(
        'meal_plan_items',
        where: 'plan_id = ?',
        whereArgs: [plan.id],
      );
      for (final item in plan.items) {
        await txn.insert(
          'meal_plan_items',
          item.copyWith(planId: plan.id).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> setActivePlan(String planId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update('meal_plans', {'is_active': 0});
      await txn.update(
        'meal_plans',
        {
          'is_active': 1,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        where: 'id = ?',
        whereArgs: [planId],
      );
    });
  }

  Future<void> deletePlan(String planId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'meal_plan_items',
        where: 'plan_id = ?',
        whereArgs: [planId],
      );
      await txn.delete(
        'meal_plans',
        where: 'id = ?',
        whereArgs: [planId],
      );
    });
  }

  Future<void> upsertItem(MealPlanItem item) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'meal_plan_items',
        item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.update(
        'meal_plans',
        {
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        where: 'id = ?',
        whereArgs: [item.planId],
      );
    });
  }

  Future<void> deleteItem(String planId, String itemId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'meal_plan_items',
        where: 'id = ?',
        whereArgs: [itemId],
      );
      await txn.update(
        'meal_plans',
        {
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        where: 'id = ?',
        whereArgs: [planId],
      );
    });
  }
}
