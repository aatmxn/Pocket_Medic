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
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createSymptomLogTable(db);
    await _createHospitalTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createHospitalTables(db);
    }
  }

  Future<void> _createSymptomLogTable(Database db) async {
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

  Future<void> _createHospitalTables(Database db) async {
    await db.execute('''
      CREATE TABLE hospitals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        osm_id TEXT UNIQUE,
        name TEXT NOT NULL,
        lat REAL NOT NULL,
        lon REAL NOT NULL,
        region TEXT,
        source TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_hospitals_lat_lon ON hospitals(lat, lon)',
    );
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