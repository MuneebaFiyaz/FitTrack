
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
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE activities (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            duration INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE water (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE meals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            calories INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  // Activities
  Future<int> insertActivity(Map<String, dynamic> activity) async {
    final db = await database;
    return await db.insert('activities', activity);
  }

  Future<List<Map<String, dynamic>>> getActivities() async {
    final db = await database;
    return await db.query('activities');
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
    return await db.insert('water', {'amount': amount});
  }

  Future<List<Map<String, dynamic>>> getWaterEntries() async {
    final db = await database;
    return await db.query('water');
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
    return await db.insert('meals', meal);
  }

  Future<List<Map<String, dynamic>>> getMeals() async {
    final db = await database;
    return await db.query('meals');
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
