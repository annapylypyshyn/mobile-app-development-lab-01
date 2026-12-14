import '../data/datasources/local_storage.dart';
import '../data/datasources/database_helper.dart';
import '../data/datasources/remote_api.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../data/repositories/device_repository_impl.dart';
import '../data/repositories/sensor_repository_impl.dart';

class Dependencies {
  Dependencies._();

  static final LocalStorage storage = LocalStorage();
  static final DatabaseHelper database = DatabaseHelper();
  static final RemoteApi remoteApi = RemoteApi();

  static final AuthRepositoryImpl authRepository = AuthRepositoryImpl(storage);

  static final DeviceRepositoryImpl deviceRepository = DeviceRepositoryImpl(
    storage,
    authRepository,
    remoteApi,
    database,
  );

  static final SensorRepositoryImpl sensorRepository = SensorRepositoryImpl(
    authRepository,
    database,
    remoteApi,
  );
}
