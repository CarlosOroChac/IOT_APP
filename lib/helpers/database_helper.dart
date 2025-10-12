// lib/helpers/database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/sensor_data.dart';

class DatabaseHelper {
  // Singleton pattern to ensure only one instance of the database.
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sensors.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE sensor_readings ( 
        id $idType, 
        temperature $realType,
        humidity $realType,
        timestamp $textType
      )
    ''');
  }

  // Insert a new sensor reading into the database.
  Future<void> createReading(SensorData sensorData) async {
    final db = await instance.database;
    await db.insert(
      'sensor_readings',
      {
        'temperature': sensorData.temperature,
        'humidity': sensorData.humidity,
        'timestamp': sensorData.timestamp,
      },
    );
  }

  // Read all sensor readings from the database.
  Future<List<Map<String, dynamic>>> getAllReadings() async {
    final db = await instance.database;
    return await db.query('sensor_readings', orderBy: 'id DESC');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}