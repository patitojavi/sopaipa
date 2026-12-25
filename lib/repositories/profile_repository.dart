import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  ProfileRepository({this.databaseOverride});

  final Database? databaseOverride;
  static const _uuid = Uuid();

  Future<Database> get _db async =>
      databaseOverride ?? await AppDatabase.instance.database;

  Future<UserProfile?> getProfile() async {
    final db = await _db;
    final rows = await db.query(
      'user_profile',
      orderBy: 'created_at ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  Future<UserProfile> saveProfile(
    UserProfile profile, {
    bool recordInitialWeight = false,
  }) async {
    final db = await _db;
    final now = DateTime.now();
    final updatedProfile = profile.copyWith(
      updatedAt: now,
      syncPending: true,
    );

    await db.transaction((txn) async {
      await txn.insert(
        'user_profile',
        updatedProfile.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      if (recordInitialWeight) {
        final existingWeights = await txn.query('weight_logs', limit: 1);
        if (existingWeights.isEmpty) {
          await txn.insert('weight_logs', {
            'id': _uuid.v4(),
            'logged_at': now.toUtc().toIso8601String(),
            'weight_kg': updatedProfile.weightKg,
            'note': 'Peso inicial',
            'updated_at': now.toUtc().toIso8601String(),
            'sync_pending': 1,
          });
        }
      }
    });

    return updatedProfile;
  }
}
