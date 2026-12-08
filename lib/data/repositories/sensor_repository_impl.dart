import '../../domain/models/sensor_reading.dart';
import '../../domain/repositories/sensor_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/database_helper.dart';
import '../datasources/remote_api.dart';

class SensorRepositoryImpl implements SensorRepository {
  final AuthRepository _authRepository;
  final DatabaseHelper _database;
  final RemoteApi _remoteApi;

  SensorRepositoryImpl(this._authRepository, this._database, this._remoteApi);

  Future<String> _getUserId() async {
    final user = await _authRepository.getCurrentUser();

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return user.id;
  }

  Future<List<SensorReading>> _getCachedReadings(String userId) async {
    final rows = await _database.getSensorReadings(userId);

    return rows
        .map((row) => SensorReading.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  @override
  Future<List<SensorReading>> getSensorReadings() async {
    final userId = await _getUserId();

    try {
      final data = await _remoteApi.getSensorReadings();

      final readings = data.map((item) {
        return SensorReading.fromJson(Map<String, dynamic>.from(item as Map));
      }).toList();

      await _database.saveSensorReadings(
        userId,
        readings.map((reading) => reading.toJson()).toList(),
      );

      return readings;
    } catch (e) {
      final cached = await _getCachedReadings(userId);

      if (cached.isNotEmpty) {
        return cached;
      }

      rethrow;
    }
  }
}
