import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/sensors/sensors_cubit.dart';
import '../logic/sensors/sensors_state.dart';
import 'sensor_card.dart';

class SensorSection extends StatelessWidget {
  final int columns;
  final bool isTablet;

  const SensorSection({
    super.key,
    required this.columns,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SensorsCubit, SensorsState>(
      builder: (context, state) {
        if (state.status == SensorsStatus.loading ||
            state.status == SensorsStatus.initial) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state.status == SensorsStatus.failure) {
          return Column(
            children: [
              const Text('Could not load sensor readings.'),
              TextButton(
                onPressed: () => context.read<SensorsCubit>().loadReadings(),
                child: const Text('Retry'),
              ),
            ],
          );
        }

        final latest = state.latestReading;

        if (latest == null) {
          return const Center(child: Text('No sensor readings available.'));
        }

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
}
