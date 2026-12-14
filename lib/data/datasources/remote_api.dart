import 'package:dio/dio.dart';

class RemoteApi {
  final Dio _dio = Dio();

  static const String devicesUrl =
      'https://6b15c2f74dc1db2e1e16f389.mockapi.io/homeflow/devices';
  static const String readingsUrl =
      'https://10.tools/api/mock-api/m/yNABMytd2z/sensor-readings';

  List<dynamic> _extractList(dynamic data) {
    if (data is List) {
      return data;
    }

    if (data is Map && data['value'] is List) {
      return data['value'] as List<dynamic>;
    }

    throw Exception('Invalid API response format');
  }

  Future<List<dynamic>> getDevices() async {
    try {
      final response = await _dio.get(devicesUrl);

      if (response.statusCode != 200) {
        throw Exception('Failed to load devices');
      }

      return _extractList(response.data);
    } on DioException catch (e) {
      throw Exception('Devices API error: ${e.message}');
    }
  }

  Future<List<dynamic>> getSensorReadings() async {
    try {
      final response = await _dio.get(readingsUrl);

      if (response.statusCode != 200) {
        throw Exception('Failed to load sensor readings');
      }

      return _extractList(response.data);
    } on DioException catch (e) {
      throw Exception('Sensor API error: ${e.message}');
    }
  }
}
