import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/mqtt_service.dart';
import 'mqtt_state.dart';

class MqttCubit extends Cubit<MqttState> {
  final MqttService _mqttService;
  StreamSubscription<String>? _messageSubscription;

  bool _connecting = false;

  MqttCubit(this._mqttService) : super(const MqttState()) {
    _messageSubscription = _mqttService.messages.listen(
      (message) {
        emit(state.copyWith(lastReceivedMessage: message));
      },
      onError: (error) {
        emit(state.copyWith(feedback: 'MQTT message error: $error'));
      },
    );
  }

  Future<void> connect({required String topic}) async {
    if (_connecting || _mqttService.isConnected) return;

    _connecting = true;
    emit(state.copyWith(status: MqttStatus.connecting, clearFeedback: true));

    try {
      final connected = await _mqttService.connect();

      if (!connected) {
        emit(
          state.copyWith(
            status: MqttStatus.failure,
            feedback: 'Could not connect to MQTT broker.',
          ),
        );
        return;
      }

      _mqttService.subscribe(topic);

      emit(
        state.copyWith(
          status: MqttStatus.connected,
          feedback: 'Connected to MQTT broker.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MqttStatus.failure,
          feedback: 'MQTT connection error: $e',
        ),
      );
    } finally {
      _connecting = false;
    }
  }

  void publish({required String topic, required String message}) {
    if (!_mqttService.isConnected) {
      emit(
        state.copyWith(feedback: 'Cannot send message: MQTT is disconnected.'),
      );
      return;
    }

    _mqttService.publish(topic, message);

    emit(state.copyWith(feedback: 'Message sent.'));
  }

  void disconnect() {
    _mqttService.disconnect();

    emit(
      state.copyWith(
        status: MqttStatus.disconnected,
        feedback: 'Disconnected from MQTT broker.',
      ),
    );
  }

  void clearFeedback() {
    emit(state.copyWith(clearFeedback: true));
  }

  @override
  Future<void> close() async {
    await _messageSubscription?.cancel();
    return super.close();
  }
}
