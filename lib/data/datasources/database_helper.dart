import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final path = join(await getDatabasesPath(), 'homeflow.db');

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE devices (
            userId TEXT,
            id TEXT,
            name TEXT,
            room TEXT,
            status TEXT,
            iconKey TEXT,
            isActive INTEGER,
            PRIMARY KEY (userId, id)
          )
        ''');

        await db.execute('''
          CREATE TABLE sensor_readings (
            userId TEXT,
            id TEXT,
            deviceId TEXT,
            temperature REAL,
            humidity REAL,
            light REAL,
            timestamp TEXT,
            PRIMARY KEY (userId, id)
          )
        ''');
      },
    );

    return _database!;
  }

  Future<List<Map<String, dynamic>>> getDevices(String userId) async {
    final db = await database;
    return db.query('devices', where: 'userId = ?', whereArgs: [userId]);
  }

  Future<void> saveDevices(
    String userId,
    List<Map<String, dynamic>> devices,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('devices', where: 'userId = ?', whereArgs: [userId]);

      for (final device in devices) {
        await txn.insert('devices', {
          ...device,
          'userId': userId,
          'isActive': device['isActive'] == true ? 1 : 0,
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getSensorReadings(String userId) async {
    final db = await database;
    return db.query(
      'sensor_readings',
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  Future<void> saveSensorReadings(
    String userId,
    List<Map<String, dynamic>> readings,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete(
        'sensor_readings',
        where: 'userId = ?',
        whereArgs: [userId],
      );

      for (final reading in readings) {
        await txn.insert('sensor_readings', {...reading, 'userId': userId});
      }
    });
  }
}
