import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/mqtt/mqtt_cubit.dart';
import '../logic/mqtt/mqtt_state.dart';
import 'home_dashboard.dart';

class MqttStatusPanel extends StatelessWidget {
  const MqttStatusPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MqttCubit, MqttState>(
      builder: (context, state) {
        final connected = state.status == MqttStatus.connected;
        final color = connected ? Colors.green : Colors.orange;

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
                    connected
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
                        Text(
                          _statusText(state.status),
                          style: TextStyle(color: color),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    connected
                        ? Icons.check_circle
                        : Icons.warning_amber_rounded,
                    color: color,
                  ),
                ],
              ),
              const Divider(height: 24),
              const Text(
                'Message status:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                state.feedback ?? 'No messages sent yet',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              const Text(
                'Last received message:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                state.lastReceivedMessage ?? 'No messages yet',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: connected
                      ? () => context.read<MqttCubit>().publish(
                          topic: HomeDashboard.mqttTopic,
                          message:
                              'HomeFlow test message ${DateTime.now().toIso8601String()}',
                        )
                      : null,
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('Send test MQTT message'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _statusText(MqttStatus status) {
    switch (status) {
      case MqttStatus.initial:
        return 'Waiting for network...';
      case MqttStatus.connecting:
        return 'Connecting to broker...';
      case MqttStatus.connected:
        return 'Connected to broker';
      case MqttStatus.disconnected:
        return 'Disconnected';
      case MqttStatus.failure:
        return 'Connection failed';
    }
  }
}
