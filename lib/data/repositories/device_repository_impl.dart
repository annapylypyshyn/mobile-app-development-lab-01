import '../../domain/models/smart_device.dart';
import '../../domain/repositories/device_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local_storage.dart';
import '../datasources/database_helper.dart';
import '../datasources/remote_api.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  final LocalStorage _storage;
  final AuthRepository _authRepository;
  final RemoteApi _remoteApi;
  final DatabaseHelper _database;

  static const String _legacyDevicesKey = 'smart_devices';

  DeviceRepositoryImpl(
    this._storage,
    this._authRepository,
    this._remoteApi,
    this._database,
  );

  Future<String> _getUserId() async {
    final user = await _authRepository.getCurrentUser();

    if (user == null) {
      throw StateError('User is not authenticated.');
    }

    return user.id;
  }

  Future<List<SmartDevice>> _getCachedDevices(String userId) async {
    final rows = await _database.getDevices(userId);

    if (rows.isNotEmpty) {
      return rows.map((row) {
        final data = Map<String, dynamic>.from(row);
        data['isActive'] = data['isActive'] == 1;
        return SmartDevice.fromJson(data);
      }).toList();
    }

    // Migrate existing SharedPreferences data if available.
    final userKey = 'smart_devices_$userId';
    var saved = await _storage.readJson(userKey);

    saved ??= await _storage.readJson(_legacyDevicesKey);

    final devices = saved != null
        ? (saved as List)
              .map(
                (item) => SmartDevice.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
        : _getDefaultDevices();

    await _saveDevices(userId, devices);
    return devices;
  }

  Future<void> _saveDevices(String userId, List<SmartDevice> devices) async {
    await _database.saveDevices(
      userId,
      devices.map((device) => device.toJson()).toList(),
    );
  }

  @override
  Future<List<SmartDevice>> getDevices() async {
    final userId = await _getUserId();

    try {
      final data = await _remoteApi.getDevices();

      final devices = data.map((item) {
        return SmartDevice.fromApiJson(Map<String, dynamic>.from(item as Map));
      }).toList();

      await _saveDevices(userId, devices);
      return devices;
    } catch (_) {
      return _getCachedDevices(userId);
    }
  }

  @override
  Future<void> addDevice(SmartDevice device) async {
    final userId = await _getUserId();
    final devices = await _getCachedDevices(userId);

    if (devices.any((item) => item.id == device.id)) {
      throw Exception('Device with this ID already exists.');
    }

    devices.add(device);
    await _saveDevices(userId, devices);
  }

  @override
  Future<void> updateDevice(SmartDevice device) async {
    final userId = await _getUserId();
    final devices = await _getCachedDevices(userId);

    final index = devices.indexWhere((item) => item.id == device.id);

    if (index == -1) {
      throw Exception('Device not found.');
    }

    devices[index] = device;
    await _saveDevices(userId, devices);
  }

  @override
  Future<void> deleteDevice(String id) async {
    final userId = await _getUserId();
    final devices = await _getCachedDevices(userId);

    devices.removeWhere((device) => device.id == id);
    await _saveDevices(userId, devices);
  }

  List<SmartDevice> _getDefaultDevices() {
    return [
      const SmartDevice(
        id: '1',
        name: 'Living Room Light',
        room: 'Living Room',
        status: 'ON',
        iconKey: 'lightbulb',
        isActive: true,
      ),
      const SmartDevice(
        id: '2',
        name: 'Bedroom Light',
        room: 'Bedroom',
        status: 'OFF',
        iconKey: 'lightbulb',
        isActive: false,
      ),
      const SmartDevice(
        id: '3',
        name: 'Smart Thermostat',
        room: 'Living Room',
        status: '22°C',
        iconKey: 'thermostat',
        isActive: true,
      ),
      const SmartDevice(
        id: '4',
        name: 'Security Sensor',
        room: 'Entrance',
        status: 'Active',
        iconKey: 'security',
        isActive: true,
      ),
    ];
  }
}
