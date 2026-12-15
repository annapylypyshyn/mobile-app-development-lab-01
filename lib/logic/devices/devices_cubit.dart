import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/smart_device.dart';
import '../../domain/repositories/device_repository.dart';
import 'devices_state.dart';

class DevicesCubit extends Cubit<DevicesState> {
  final DeviceRepository _repository;

  DevicesCubit(this._repository) : super(const DevicesState());

  Future<void> loadDevices() async {
    emit(DevicesState(status: DevicesStatus.loading, devices: state.devices));

    try {
      final devices = await _repository.getDevices();

      emit(DevicesState(status: DevicesStatus.loaded, devices: devices));
    } catch (e) {
      emit(
        DevicesState(
          status: DevicesStatus.failure,
          devices: state.devices,
          message: 'Could not load devices: $e',
        ),
      );
    }
  }

  String _getStatus(SmartDevice device, bool isActive) {
    if (!isActive) return 'OFF';

    switch (device.iconKey) {
      case 'thermostat':
        return '22°C';
      case 'security':
        return 'Active';
      default:
        return 'ON';
    }
  }

  Future<void> toggleDevice(SmartDevice device, bool isActive) async {
    final updated = device.copyWith(
      isActive: isActive,
      status: _getStatus(device, isActive),
    );

    await updateDevice(updated);
  }

  Future<void> addDevice(SmartDevice device) async {
    try {
      await _repository.addDevice(device);

      emit(
        DevicesState(
          status: DevicesStatus.loaded,
          devices: [...state.devices, device],
          message: 'Device added successfully',
        ),
      );
    } catch (e) {
      _emitError('Operation failed: $e');
    }
  }

  Future<void> updateDevice(SmartDevice device) async {
    try {
      await _repository.updateDevice(device);

      final devices = state.devices.map((item) {
        return item.id == device.id ? device : item;
      }).toList();

      emit(
        DevicesState(
          status: DevicesStatus.loaded,
          devices: devices,
          message: 'Device updated successfully',
        ),
      );
    } catch (e) {
      _emitError('Could not update device: $e');
    }
  }

  Future<void> deleteDevice(String id) async {
    try {
      await _repository.deleteDevice(id);

      final devices = state.devices.where((device) => device.id != id).toList();

      emit(
        DevicesState(
          status: DevicesStatus.loaded,
          devices: devices,
          message: 'Device deleted successfully',
        ),
      );
    } catch (e) {
      _emitError('Could not delete device: $e');
    }
  }

  void _emitError(String message) {
    emit(
      DevicesState(
        status: DevicesStatus.loaded,
        devices: state.devices,
        message: message,
      ),
    );
  }

  void clearMessage() {
    emit(DevicesState(status: state.status, devices: state.devices));
  }
}
