import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/food.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('food_management.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textTypeNullable = 'TEXT';

    await db.execute('''
      CREATE TABLE foods (
        id $idType,
        name $textType,
        description $textType,
        photoPath $textTypeNullable,
        createdAt $textType
      )
    ''');
  }

  Future<Food> insertFood(Food food) async {
    final db = await database;
    final id = await db.insert('foods', food.toMap());
    return food.copyWith(id: id);
  }

  Future<Food?> getFood(int id) async {
    final db = await database;
    final maps = await db.query('foods', where: 'id = ?', whereArgs: [id]);

    if (maps.isNotEmpty) {
      return Food.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Food>> getAllFoods() async {
    final db = await database;
    final result = await db.query('foods', orderBy: 'createdAt DESC');
    return result.map((map) => Food.fromMap(map)).toList();
  }

  Future<int> deleteFood(int id) async {
    final db = await database;
    return db.delete('foods', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllFoods() async {
    final db = await database;
    await db.delete('foods');
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }

  Future<void> deleteDatabase() async {
    await close();
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'food_management.db');
    await databaseFactory.deleteDatabase(path);
  }
}
