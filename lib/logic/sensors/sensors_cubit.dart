import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/sensor_repository.dart';
import 'sensors_state.dart';

class SensorsCubit extends Cubit<SensorsState> {
  final SensorRepository _repository;

  SensorsCubit(this._repository) : super(const SensorsState());

  Future<void> loadReadings() async {
    emit(SensorsState(status: SensorsStatus.loading, readings: state.readings));

    try {
      final readings = await _repository.getSensorReadings();

      emit(SensorsState(status: SensorsStatus.loaded, readings: readings));
    } catch (e) {
      emit(
        SensorsState(
          status: SensorsStatus.failure,
          readings: state.readings,
          message: 'Could not load sensor readings: $e',
        ),
      );
    }
  }
}
