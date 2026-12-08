import '../models/sensor_reading.dart';

abstract class SensorRepository {
  Future<List<SensorReading>> getSensorReadings();
}
