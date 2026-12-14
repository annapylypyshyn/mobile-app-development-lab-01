import 'package:flutter/material.dart';

import '../core/dependencies.dart';
import '../domain/models/smart_device.dart';
import '../theme/app_theme.dart';
import '../widgets/home_status_card.dart';
import '../widgets/sensor_card.dart';
import '../widgets/device_card.dart';
import '../services/mqtt_service.dart';
import '../widgets/device_dialog.dart';
import '../domain/models/sensor_reading.dart';

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../services/network_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  List<SmartDevice> _devices = [];
  bool _isLoading = true;
  late Future<List<SensorReading>> _sensorReadingsFuture;

  // Network monitoring
  final NetworkService _networkService = NetworkService();

  bool _isOnline = false;
  String _networkType = 'Checking...';

  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  // MQTT monitoring
  final MqttService _mqttService = MqttService();

  bool _isMqttConnected = false;
  String _mqttStatus = 'Connecting...';
  String _lastMqttMessage = 'No messages yet';
  String _mqttSendStatus = 'No messages sent yet';
  bool _mqttConnecting = false;
  StreamSubscription<String>? _mqttMessageSubscription;

  @override
  void initState() {
    super.initState();
    _loadDevices();
    _sensorReadingsFuture = Dependencies.sensorRepository.getSensorReadings();

    // Слухаємо MQTT-повідомлення один раз
    _mqttMessageSubscription = _mqttService.messages.listen((message) {
      if (!mounted) return;

      setState(() {
        _lastMqttMessage = message;
        _mqttSendStatus = 'Message received from broker';
      });
    });

    _initNetworkMonitoring();
  }

  Future<void> _loadDevices() async {
    try {
      final devices = await Dependencies.deviceRepository.getDevices();

      if (!mounted) return;

      setState(() {
        _devices = devices;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage('Could not load devices: $e');
    }
  }

  Future<void> _initNetworkMonitoring() async {
    _networkSubscription = _networkService.connectivityStream.listen(
      _updateNetworkStatus,
    );

    final results = await _networkService.checkConnectivity();

    if (!mounted) return;

    _updateNetworkStatus(results);
  }

  void _updateNetworkStatus(List<ConnectivityResult> results) {
    if (!mounted) return;

    final online = _networkService.isConnected(results);
    final networkType = _networkService.getNetworkType(results);

    setState(() {
      _isOnline = online;
      _networkType = networkType;
    });

    if (!online) {
      // Втратили мережу — відключаємо MQTT
      _mqttService.disconnect();

      setState(() {
        _isMqttConnected = false;
        _mqttStatus = 'Disconnected: no network';
      });
    } else {
      // Мережа з'явилася — пробуємо підключитися знову
      _connectMqtt();
    }
  }

  Future<void> _connectMqtt() async {
    if (!_isOnline) {
      setState(() {
        _isMqttConnected = false;
        _mqttStatus = 'Waiting for network...';
      });
      return;
    }

    if (_mqttConnecting || _isMqttConnected) return;

    _mqttConnecting = true;

    setState(() {
      _mqttStatus = 'Connecting to broker...';
    });

    try {
      final connected = await _mqttService.connect();

      if (!mounted) {
        if (connected) _mqttService.disconnect();
        return;
      }

      // Перевіряємо, чи мережа не зникла під час підключення
      if (!_isOnline) {
        _mqttService.disconnect();

        setState(() {
          _isMqttConnected = false;
          _mqttStatus = 'Disconnected: no network';
        });
        return;
      }

      setState(() {
        _isMqttConnected = connected;
        _mqttStatus = connected ? 'Connected to broker' : 'Connection failed';
      });

      if (connected) {
        _mqttService.subscribe('homeflow/lab01/test/messages');
      }
    } catch (e) {
      debugPrint('MQTT connection error: $e');

      if (mounted) {
        setState(() {
          _isMqttConnected = false;
          _mqttStatus = 'Connection error';
        });
      }
    } finally {
      _mqttConnecting = false;
    }
  }

  void _sendMqttTestMessage() {
    if (!_isMqttConnected) {
      _showMessage('MQTT is not connected');
      return;
    }

    final message = 'HomeFlow test message ${DateTime.now().toIso8601String()}';

    _mqttService.publish('homeflow/lab01/test/messages', message);

    setState(() {
      _mqttSendStatus = 'Message published, waiting for broker response...';
    });
  }

  Widget _buildNetworkStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _isOnline
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            _isOnline ? Icons.wifi : Icons.wifi_off,
            color: _isOnline ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _isOnline ? Colors.green : Colors.red,
                  ),
                ),
                Text(
                  _networkType,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(
            _isOnline ? Icons.check_circle : Icons.warning_amber,
            color: _isOnline ? Colors.green : Colors.red,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _networkSubscription?.cancel();
    _mqttMessageSubscription?.cancel();
    _mqttService.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  IconData _getIcon(String iconKey) {
    switch (iconKey) {
      case 'thermostat':
        return Icons.device_thermostat;
      case 'security':
        return Icons.security;
      case 'power':
        return Icons.power;
      default:
        return Icons.lightbulb_outline;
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

  Future<void> _toggleDevice(SmartDevice device, bool isActive) async {
    final updatedDevice = device.copyWith(
      isActive: isActive,
      status: _getStatus(device, isActive),
    );

    try {
      await Dependencies.deviceRepository.updateDevice(updatedDevice);

      if (!mounted) return;

      setState(() {
        final index = _devices.indexWhere((item) => item.id == device.id);
        if (index != -1) {
          _devices[index] = updatedDevice;
        }
      });
    } catch (e) {
      _showMessage('Could not update device: $e');
    }
  }

  Future<void> _openDeviceDialog({SmartDevice? device}) async {
    final result = await showDialog<SmartDevice>(
      context: context,
      builder: (dialogContext) {
        return DeviceDialog(device: device);
      },
    );

    if (result == null || !mounted) return;

    try {
      if (device == null) {
        await Dependencies.deviceRepository.addDevice(result);
      } else {
        await Dependencies.deviceRepository.updateDevice(result);
      }

      if (!mounted) return;

      setState(() {
        if (device == null) {
          _devices.add(result);
        } else {
          final index = _devices.indexWhere((item) => item.id == result.id);

          if (index != -1) {
            _devices[index] = result;
          }
        }
      });

      _showMessage(
        device == null
            ? 'Device added successfully'
            : 'Device updated successfully',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Operation failed: $e');
      }
    }
  }

  Future<void> _deleteDevice(SmartDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete device?'),
        content: Text('Do you want to delete "${device.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await Dependencies.deviceRepository.deleteDevice(device.id);

      if (!mounted) return;

      setState(() {
        _devices.removeWhere((item) => item.id == device.id);
      });

      _showMessage('Device deleted successfully');
    } catch (e) {
      _showMessage('Could not delete device: $e');
    }
  }

  Widget _buildMqttStatus() {
    final color = _isMqttConnected ? Colors.green : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isMqttConnected
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MQTT Broker',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(_mqttStatus, style: TextStyle(color: color)),
                  ],
                ),
              ),
              Icon(
                _isMqttConnected
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const Text(
            'Message status:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(_mqttSendStatus, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          const Text(
            'Last received message:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(_lastMqttMessage, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isMqttConnected ? _sendMqttTestMessage : null,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Send test MQTT message'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorSection(int columns, bool isTablet) {
    return FutureBuilder<List<SensorReading>>(
      future: _sensorReadingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Column(
            children: [
              const Text('Could not load sensor readings.'),
              TextButton(
                onPressed: () {
                  setState(() {
                    _sensorReadingsFuture = Dependencies.sensorRepository
                        .getSensorReadings();
                  });
                },
                child: const Text('Retry'),
              ),
            ],
          );
        }

        final readings = snapshot.data ?? [];

        if (readings.isEmpty) {
          return const Center(child: Text('No sensor readings available.'));
        }

        final latest = readings.reduce((a, b) {
          return DateTime.parse(a.timestamp)
                  .isAfter(DateTime.parse(b.timestamp))
              ? a
              : b;
        });

        final sensors = [
          SensorCard(
            title: 'Temperature',
            value: latest.temperature.toStringAsFixed(1),
            unit: '°C',
            icon: Icons.thermostat,
          ),
          SensorCard(
            title: 'Humidity',
            value: latest.humidity.toStringAsFixed(0),
            unit: '%',
            icon: Icons.water_drop_outlined,
          ),
          SensorCard(
            title: 'Light Level',
            value: latest.light.toStringAsFixed(0),
            unit: 'lux',
            icon: Icons.light_mode_outlined,
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: isTablet ? 1.3 : 1.0,
              children: sensors,
            ),
            const SizedBox(height: 8),
            Text(
              'Last update: ${latest.timestamp.replaceFirst('T', ' ').replaceFirst('Z', ' UTC')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeDevices = _devices.where((device) => device.isActive).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HomeFlow',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDeviceDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add device'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 600;
            final columns = isTablet ? 3 : 2;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good morning!',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Here is your home overview.',
                        style: TextStyle(color: AppTheme.secondaryTextColor),
                      ),
                      const SizedBox(height: 16),

                      // Network connection status
                      _buildNetworkStatus(),
                      const SizedBox(height: 24),

                      const SizedBox(height: 24),
                      HomeStatusCard(connectedDevices: activeDevices),
                      const SizedBox(height: 16),

                      _buildMqttStatus(),

                      const SizedBox(height: 28),
                      Text(
                        'Environment',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      _buildSensorSection(columns, isTablet),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Connected Devices',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            '${_devices.length} devices',
                            style: const TextStyle(
                              color: AppTheme.secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (_devices.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No devices yet. Add your first device!',
                            ),
                          ),
                        )
                      else
                        ..._devices.map(
                          (device) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: DeviceCard(
                              name: device.name,
                              room: device.room,
                              status: device.status,
                              icon: _getIcon(device.iconKey),
                              isActive: device.isActive,
                              onToggle: (value) {
                                _toggleDevice(device, value);
                              },
                              onEdit: () {
                                _openDeviceDialog(device: device);
                              },
                              onDelete: () {
                                _deleteDevice(device);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
