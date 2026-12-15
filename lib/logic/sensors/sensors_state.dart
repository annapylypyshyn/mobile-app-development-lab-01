import 'package:equatable/equatable.dart';

import '../../domain/models/sensor_reading.dart';

enum SensorsStatus { initial, loading, loaded, failure }

class SensorsState extends Equatable {
  final SensorsStatus status;
  final List<SensorReading> readings;
  final String? message;

  const SensorsState({
    this.status = SensorsStatus.initial,
    this.readings = const [],
    this.message,
  });

  SensorReading? get latestReading {
    if (readings.isEmpty) return null;

    return readings.reduce((a, b) {
      return DateTime.parse(a.timestamp).isAfter(DateTime.parse(b.timestamp))
          ? a
          : b;
    });
  }

  @override
  List<Object?> get props => [status, readings, message];
}
