import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/dependencies.dart';
import '../logic/devices/devices_cubit.dart';
import '../logic/sensors/sensors_cubit.dart';
import '../logic/network/network_cubit.dart';
import '../logic/mqtt/mqtt_cubit.dart';
import '../widgets/home_dashboard.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<DevicesCubit>()..loadDevices()),
        BlocProvider(create: (_) => getIt<SensorsCubit>()..loadReadings()),
        BlocProvider(create: (_) => getIt<NetworkCubit>()..startMonitoring()),
        BlocProvider(create: (_) => getIt<MqttCubit>()),
      ],
      child: const HomeDashboard(),
    );
  }
}
