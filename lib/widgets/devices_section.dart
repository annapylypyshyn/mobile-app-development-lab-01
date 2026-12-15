import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/models/smart_device.dart';
import '../logic/devices/devices_cubit.dart';
import '../logic/devices/devices_state.dart';
import 'device_card.dart';
import 'device_dialog.dart';

class DevicesSection extends StatelessWidget {
  const DevicesSection({super.key});

  static Future<void> openDialog(
    BuildContext context, {
    SmartDevice? device,
  }) async {
    final result = await showDialog<SmartDevice>(
      context: context,
      builder: (_) => DeviceDialog(device: device),
    );

    if (result == null || !context.mounted) return;

    final cubit = context.read<DevicesCubit>();

    if (device == null) {
      await cubit.addDevice(result);
    } else {
      await cubit.updateDevice(result);
    }
  }

  Future<void> _deleteDevice(BuildContext context, SmartDevice device) async {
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

    if (confirmed == true && context.mounted) {
      await context.read<DevicesCubit>().deleteDevice(device.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DevicesCubit, DevicesState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.message!)));
        context.read<DevicesCubit>().clearMessage();
      },
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Connected Devices',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text('${state.devices.length} devices'),
              ],
            ),
            const SizedBox(height: 12),
            if (state.status == DevicesStatus.loading ||
                state.status == DevicesStatus.initial)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (state.devices.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No devices yet. Add your first device!'),
                ),
              )
            else
              ...state.devices.map(
                (device) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DeviceCard(
                    name: device.name,
                    room: device.room,
                    status: device.status,
                    icon: _getIcon(device.iconKey),
                    isActive: device.isActive,
                    onToggle: (value) => context
                        .read<DevicesCubit>()
                        .toggleDevice(device, value),
                    onEdit: () => openDialog(context, device: device),
                    onDelete: () => _deleteDevice(context, device),
                  ),
                ),
              ),
          ],
        );
      },
    );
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
}
