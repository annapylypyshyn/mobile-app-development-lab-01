import 'package:equatable/equatable.dart';

import '../../domain/models/smart_device.dart';

enum DevicesStatus { initial, loading, loaded, failure }

class DevicesState extends Equatable {
  final DevicesStatus status;
  final List<SmartDevice> devices;
  final String? message;

  const DevicesState({
    this.status = DevicesStatus.initial,
    this.devices = const [],
    this.message,
  });

  int get activeDevices => devices.where((device) => device.isActive).length;

  @override
  List<Object?> get props => [status, devices, message];
}
