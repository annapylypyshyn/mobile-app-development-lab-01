import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/network/network_cubit.dart';
import '../logic/network/network_state.dart';
import '../logic/mqtt/mqtt_cubit.dart';
import '../widgets/home_status_card.dart';
import '../theme/app_theme.dart';
import 'network_status_panel.dart';
import 'mqtt_status_panel.dart';
import 'sensor_section.dart';
import 'devices_section.dart';
import '../logic/devices/devices_cubit.dart';
import '../logic/devices/devices_state.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({super.key});

  static const mqttTopic = 'homeflow/lab01/test/messages';

  @override
  Widget build(BuildContext context) {
    return BlocListener<NetworkCubit, NetworkState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        final mqtt = context.read<MqttCubit>();

        if (state.status == NetworkStatus.online) {
          mqtt.connect(topic: mqttTopic);
        } else if (state.status == NetworkStatus.offline) {
          mqtt.disconnect();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'HomeFlow',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profile',
              onPressed: () => Navigator.pushNamed(context, '/profile'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => DevicesSection.openDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Add device'),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTablet = constraints.maxWidth >= 600;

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
                        const NetworkStatusPanel(),
                        const SizedBox(height: 24),
                        const HomeStatusOverview(),
                        const SizedBox(height: 16),
                        const MqttStatusPanel(),
                        const SizedBox(height: 28),
                        Text(
                          'Environment',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        SensorSection(
                          columns: isTablet ? 3 : 2,
                          isTablet: isTablet,
                        ),
                        const SizedBox(height: 28),
                        const DevicesSection(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class HomeStatusOverview extends StatelessWidget {
  const HomeStatusOverview({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DevicesCubit, DevicesState>(
      builder: (context, state) {
        return HomeStatusCard(connectedDevices: state.activeDevices);
      },
    );
  }
}
