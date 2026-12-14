class SensorReading {
  final String id;
  final String deviceId;
  final double temperature;
  final double humidity;
  final double light;
  final String timestamp;

  const SensorReading({
    required this.id,
    required this.deviceId,
    required this.temperature,
    required this.humidity,
    required this.light,
    required this.timestamp,
  });

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      id: json['id'].toString(),
      deviceId: json['deviceId'].toString(),
      temperature: (json['temperature'] as num).toDouble(),
      humidity: (json['humidity'] as num).toDouble(),
      light: (json['light'] as num).toDouble(),
      timestamp: json['timestamp'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'temperature': temperature,
      'humidity': humidity,
      'light': light,
      'timestamp': timestamp,
    };
  }
}
