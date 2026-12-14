import 'package:get_it/get_it.dart';

import '../data/datasources/local_storage.dart';
import '../data/datasources/database_helper.dart';
import '../data/datasources/remote_api.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../data/repositories/device_repository_impl.dart';
import '../data/repositories/sensor_repository_impl.dart';
import '../domain/repositories/auth_repository.dart';
import '../services/mqtt_service.dart';
import '../services/network_service.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  getIt.registerLazySingleton<LocalStorage>(() => LocalStorage());
  getIt.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper());
  getIt.registerLazySingleton<RemoteApi>(() => RemoteApi());

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt<LocalStorage>()),
  );

  getIt.registerLazySingleton<DeviceRepositoryImpl>(
    () => DeviceRepositoryImpl(
      getIt<LocalStorage>(),
      getIt<AuthRepository>(),
      getIt<RemoteApi>(),
      getIt<DatabaseHelper>(),
    ),
  );

  getIt.registerLazySingleton<SensorRepositoryImpl>(
    () => SensorRepositoryImpl(
      getIt<AuthRepository>(),
      getIt<DatabaseHelper>(),
      getIt<RemoteApi>(),
    ),
  );

  getIt.registerLazySingleton<NetworkService>(() => NetworkService());
  getIt.registerLazySingleton<MqttService>(() => MqttService());
}

class Dependencies {
  Dependencies._();

  static LocalStorage get storage => getIt<LocalStorage>();
  static DatabaseHelper get database => getIt<DatabaseHelper>();
  static RemoteApi get remoteApi => getIt<RemoteApi>();

  static AuthRepository get authRepository => getIt<AuthRepository>();
  static DeviceRepositoryImpl get deviceRepository =>
      getIt<DeviceRepositoryImpl>();
  static SensorRepositoryImpl get sensorRepository =>
      getIt<SensorRepositoryImpl>();

  static NetworkService get networkService => getIt<NetworkService>();
  static MqttService get mqttService => getIt<MqttService>();
}
