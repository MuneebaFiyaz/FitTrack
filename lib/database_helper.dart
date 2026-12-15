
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
      version: 2,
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
      },
    );
  }

  // Get the start and end of a selected day.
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

    final newActivity = Map<String, dynamic>.from(activity);
    newActivity['createdAt'] = DateTime.now().toIso8601String();

    return await db.insert('activities', newActivity);
  }

  Future<List<Map<String, dynamic>>> getActivities() async {
    final db = await database;
    return await db.query('activities');
  }

  Future<List<Map<String, dynamic>>> getActivitiesForDate(
      DateTime date) async {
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
      int id, Map<String, dynamic> activity) async {
    final db = await database;

    return await db.update(
      'activities',
      activity,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteActivity(int id) async {
    final db = await database;

    return await db.delete(
      'activities',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Water
  Future<int> insertWater(int amount) async {
    final db = await database;

    return await db.insert('water', {
      'amount': amount,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getWaterEntries() async {
    final db = await database;
    return await db.query('water');
  }

  Future<List<Map<String, dynamic>>> getWaterForDate(
      DateTime date) async {
    final db = await database;
    final range = _getDateRange(date);

    return await db.query(
      'water',
      where: 'createdAt >= ? AND createdAt < ?',
      whereArgs: range,
      orderBy: 'createdAt DESC',
    );
  }

  Future<int> deleteWater(int id) async {
    final db = await database;

    return await db.delete(
      'water',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Meals
  Future<int> insertMeal(Map<String, dynamic> meal) async {
    final db = await database;

    final newMeal = Map<String, dynamic>.from(meal);
    newMeal['createdAt'] = DateTime.now().toIso8601String();

    return await db.insert('meals', newMeal);
  }

  Future<List<Map<String, dynamic>>> getMeals() async {
    final db = await database;
    return await db.query('meals');
  }

  Future<List<Map<String, dynamic>>> getMealsForDate(
      DateTime date) async {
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
      int id, Map<String, dynamic> meal) async {
    final db = await database;

    return await db.update(
      'meals',
      meal,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteMeal(int id) async {
    final db = await database;

    return await db.delete(
      'meals',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
