import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'pocket_medic.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE symptom_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp TEXT NOT NULL,
        input_type TEXT NOT NULL,
        severity TEXT NOT NULL,
        summary TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertLog({
    required String inputType,
    required String severity,
    required String summary,
  }) async {
    final db = await instance.database;
    return await db.insert('symptom_log', {
      'timestamp': DateTime.now().toIso8601String(),
      'input_type': inputType,
      'severity': severity,
      'summary': summary,
    });
  }

  Future<List<Map<String, dynamic>>> getAllLogs() async {
    final db = await instance.database;
    return await db.query('symptom_log', orderBy: 'timestamp DESC');
  }

  Future<void> clearLogs() async {
    final db = await instance.database;
    await db.delete('symptom_log');
  }
}