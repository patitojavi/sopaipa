import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/food_models.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const String _dbName = 'sopaipa_calories.db';
  static const int schemaVersion = 7;
  static const int _dbVersion = schemaVersion;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final String dbDir;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      final supportDir = await getApplicationSupportDirectory();
      await supportDir.create(recursive: true);
      dbDir = supportDir.path;
    } else {
      dbDir = await getDatabasesPath();
    }

    final dbPath = p.join(dbDir, _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> createSchema(Database db) => _onCreate(db, _dbVersion);

  static Future<void> _onCreate(Database db, int version) async {
    await _createV1Tables(db);
    await _createV2Tables(db);
    await _createV3Tables(db);
    await _createV4Tables(db);
    await _createV5Tables(db);
    await _createV6Tables(db);
    await _createV7Tables(db);
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createV2Tables(db);
    }
    if (oldVersion < 3) {
      await _createV3Tables(db);
    }
    if (oldVersion < 4) {
      await _createV4Tables(db);
    }
    if (oldVersion < 5) {
      await _createV5Tables(db);
    }
    if (oldVersion < 6) {
      await _createV6Tables(db);
      await _seedLifetimeSopaipillasFromExistingLogs(db);
    }
    if (oldVersion < 7) {
      await _ensureBirthDateColumn(db);
      await _createV7Tables(db);
    }
  }

  static Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_profile (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        sex TEXT NOT NULL,
        age INTEGER NOT NULL,
        birth_date TEXT,
        weight_kg REAL NOT NULL,
        target_weight_kg REAL NOT NULL,
        height_cm REAL NOT NULL,
        activity_level TEXT NOT NULL,
        goal_pace TEXT NOT NULL,
        daily_calorie_goal INTEGER NOT NULL,
        protein_pct INTEGER NOT NULL DEFAULT 30,
        carbs_pct INTEGER NOT NULL DEFAULT 40,
        fat_pct INTEGER NOT NULL DEFAULT 30,
        daily_water_goal_glasses INTEGER NOT NULL DEFAULT 8,
        retention_days INTEGER,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS weight_logs (
        id TEXT PRIMARY KEY,
        logged_at TEXT NOT NULL,
        weight_kg REAL NOT NULL,
        note TEXT,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_foods (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        brand TEXT,
        serving_label TEXT NOT NULL DEFAULT '1 porción',
        calories INTEGER NOT NULL,
        protein_grams REAL NOT NULL DEFAULT 0,
        carbs_grams REAL NOT NULL DEFAULT 0,
        fat_grams REAL NOT NULL DEFAULT 0,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS food_logs (
        id TEXT PRIMARY KEY,
        date_key TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        food_id TEXT,
        name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 1,
        serving_label TEXT NOT NULL DEFAULT '1 porción',
        calories INTEGER NOT NULL,
        protein_grams REAL NOT NULL DEFAULT 0,
        carbs_grams REAL NOT NULL DEFAULT 0,
        fat_grams REAL NOT NULL DEFAULT 0,
        logged_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_food_logs_date_key
      ON food_logs (date_key)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS water_logs (
        date_key TEXT PRIMARY KEY,
        glasses INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _createV3Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recent_off_products (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        brand TEXT,
        image_url TEXT,
        kcal_per_100g REAL NOT NULL,
        protein_per_100g REAL NOT NULL DEFAULT 0,
        carbs_per_100g REAL NOT NULL DEFAULT 0,
        fat_per_100g REAL NOT NULL DEFAULT 0,
        fiber_per_100g REAL,
        sugars_per_100g REAL,
        salt_per_100g REAL,
        serving_size_label TEXT,
        serving_quantity_grams REAL,
        nutri_score TEXT,
        last_used_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createV4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS flex_days (
        date_key TEXT PRIMARY KEY,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _createV5Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_summaries (
        date_key TEXT PRIMARY KEY,
        total_calories INTEGER NOT NULL,
        total_protein REAL NOT NULL DEFAULT 0,
        total_carbs REAL NOT NULL DEFAULT 0,
        total_fat REAL NOT NULL DEFAULT 0,
        food_entries_count INTEGER NOT NULL DEFAULT 0,
        distinct_meals_count INTEGER NOT NULL DEFAULT 0,
        calorie_goal_snapshot INTEGER NOT NULL DEFAULT 2000,
        goal_met INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _createV6Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lifetime_counters (
        counter_key TEXT PRIMARY KEY,
        int_value INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> _ensureBirthDateColumn(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(user_profile)');
    final hasBirthDate = cols.any((c) => c['name'] == 'birth_date');
    if (!hasBirthDate) {
      await db.execute('ALTER TABLE user_profile ADD COLUMN birth_date TEXT');
    }
  }

  static Future<void> _createV7Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plans (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        is_recommended INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 0,
        target_calories_snapshot INTEGER NOT NULL,
        protein_goal_snapshot INTEGER NOT NULL DEFAULT 0,
        carbs_goal_snapshot INTEGER NOT NULL DEFAULT 0,
        fat_goal_snapshot INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sync_pending INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plan_items (
        id TEXT PRIMARY KEY,
        plan_id TEXT NOT NULL,
        day_of_week INTEGER NOT NULL,
        meal_type TEXT NOT NULL,
        name TEXT NOT NULL,
        serving_label TEXT NOT NULL DEFAULT '1 porción',
        calories INTEGER NOT NULL,
        protein_grams REAL NOT NULL DEFAULT 0,
        carbs_grams REAL NOT NULL DEFAULT 0,
        fat_grams REAL NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_meal_plan_items_plan_day
      ON meal_plan_items (plan_id, day_of_week)
    ''');
  }

  static Future<void> _seedLifetimeSopaipillasFromExistingLogs(
    Database db,
  ) async {
    final rows = await db.query('food_logs', columns: ['name', 'quantity']);
    var seeded = 0;
    for (final row in rows) {
      final name = (row['name'] as String?) ?? '';
      final qty = (row['quantity'] as num?)?.toDouble() ?? 1.0;
      seeded += SopaipillaMatcher.countFromEntry(name: name, quantity: qty);
    }
    if (seeded > 0) {
      await db.insert(
        'lifetime_counters',
        {
          'counter_key': SopaipillaMatcher.counterKey,
          'int_value': seeded,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'sync_pending': 1,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
