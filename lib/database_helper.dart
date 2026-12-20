
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'fittrack.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE activities (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            duration INTEGER NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE water (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount INTEGER NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE meals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            calories INTEGER NOT NULL,
            createdAt TEXT NOT NULL
          )
        ''');

        await _createSyncQueue(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE activities ADD COLUMN createdAt TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE water ADD COLUMN createdAt TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE meals ADD COLUMN createdAt TEXT NOT NULL DEFAULT ''",
          );

          String now = DateTime.now().toIso8601String();

          await db.update('activities', {'createdAt': now});
          await db.update('water', {'createdAt': now});
          await db.update('meals', {'createdAt': now});
        }

        if (oldVersion < 3) {
          await _createSyncQueue(db);
        }
      },
    );
  }

  Future<void> _createSyncQueue(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        collectionName TEXT NOT NULL,
        recordId INTEGER NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _addSyncItem(
      DatabaseExecutor db,
      String collectionName,
      int recordId,
      String operation,
      Map<String, dynamic>? payload,
      ) async {
    await db.insert('sync_queue', {
      'collectionName': collectionName,
      'recordId': recordId,
      'operation': operation,
      'payload': payload == null ? null : jsonEncode(payload),
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  List<String> _getDateRange(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    return [
      start.toIso8601String(),
      end.toIso8601String(),
    ];
  }

  // Activities

  Future<int> insertActivity(Map<String, dynamic> activity) async {
    final db = await database;

    return await db.transaction((txn) async {
      final newActivity = Map<String, dynamic>.from(activity);
      newActivity['createdAt'] = DateTime.now().toIso8601String();

      final id = await txn.insert('activities', newActivity);
      newActivity['id'] = id;

      await _addSyncItem(
        txn, 'activities', id, 'set', newActivity,
      );

      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getActivities() async {
    final db = await database;
    return await db.query('activities');
  }

  Future<List<Map<String, dynamic>>> getActivitiesForDate(
      DateTime date,
      ) async {
    final db = await database;
    final range = _getDateRange(date);

    return await db.query(
      'activities',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: range,
      orderBy: 'createdAt DESC',
    );
  }

  Future<int> updateActivity(
      int id,
      Map<String, dynamic> activity,
      ) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.update(
        'activities',
        activity,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        final rows = await txn.query(
          'activities',
          where: 'id = ?',
          whereArgs: [id],
        );

        if (rows.isNotEmpty) {
          await _addSyncItem(
            txn, 'activities', id, 'set', rows.first,
          );
        }
      }

      return result;
    });
  }

  Future<int> deleteActivity(int id) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.delete(
        'activities',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        await _addSyncItem(
          txn, 'activities', id, 'delete', null,
        );
      }

      return result;
    });
  }

  // Water

  Future<int> insertWater(int amount) async {
    final db = await database;

    return await db.transaction((txn) async {
      final Map<String, dynamic> newWater = {
        'amount': amount,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final id = await txn.insert('water', newWater);
      newWater['id'] = id;

      await _addSyncItem(
        txn, 'water', id, 'set', newWater,
      );

      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getWaterEntries() async {
    final db = await database;
    return await db.query('water');
  }

  Future<List<Map<String, dynamic>>> getWaterForDate(
      DateTime date,
      ) async {
    final db = await database;
    final range = _getDateRange(date);

    return await db.query(
      'water',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: range,
      orderBy: 'createdAt DESC',
    );
  }

  Future<int> updateWater(
      int id,
      Map<String, dynamic> water,
      ) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.update(
        'water',
        water,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        final rows = await txn.query(
          'water',
          where: 'id = ?',
          whereArgs: [id],
        );

        if (rows.isNotEmpty) {
          await _addSyncItem(
            txn, 'water', id, 'set', rows.first,
          );
        }
      }

      return result;
    });
  }

  Future<int> deleteWater(int id) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.delete(
        'water',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        await _addSyncItem(
          txn, 'water', id, 'delete', null,
        );
      }

      return result;
    });
  }

  // Meals

  Future<int> insertMeal(Map<String, dynamic> meal) async {
    final db = await database;

    return await db.transaction((txn) async {
      final newMeal = Map<String, dynamic>.from(meal);
      newMeal['createdAt'] = DateTime.now().toIso8601String();

      final id = await txn.insert('meals', newMeal);
      newMeal['id'] = id;

      await _addSyncItem(
        txn, 'meals', id, 'set', newMeal,
      );

      return id;
    });
  }

  Future<List<Map<String, dynamic>>> getMeals() async {
    final db = await database;
    return await db.query('meals');
  }

  Future<List<Map<String, dynamic>>> getMealsForDate(
      DateTime date,
      ) async {
    final db = await database;
    final range = _getDateRange(date);

    return await db.query(
      'meals',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: range,
      orderBy: 'createdAt DESC',
    );
  }

  Future<int> updateMeal(
      int id,
      Map<String, dynamic> meal,
      ) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.update(
        'meals',
        meal,
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        final rows = await txn.query(
          'meals',
          where: 'id = ?',
          whereArgs: [id],
        );

        if (rows.isNotEmpty) {
          await _addSyncItem(
            txn, 'meals', id, 'set', rows.first,
          );
        }
      }

      return result;
    });
  }

  Future<int> deleteMeal(int id) async {
    final db = await database;

    return await db.transaction((txn) async {
      final result = await txn.delete(
        'meals',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (result > 0) {
        await _addSyncItem(
          txn, 'meals', id, 'delete', null,
        );
      }

      return result;
    });
  }

  // Sync queue
  Future<List<Map<String, dynamic>>> getPendingSyncItems() async {
    final db = await database;

    return await db.query(
      'sync_queue',
      orderBy: 'id ASC',
    );
  }

  Future<int> removeSyncItem(int id) async {
    final db = await database;

    return await db.delete(
      'sync_queue',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM sync_queue',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }
}
