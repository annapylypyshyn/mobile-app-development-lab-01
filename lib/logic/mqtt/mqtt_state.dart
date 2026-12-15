import 'package:equatable/equatable.dart';

enum MqttStatus { initial, connecting, connected, disconnected, failure }

class MqttState extends Equatable {
  final MqttStatus status;
  final String? lastReceivedMessage;
  final String? feedback;

  const MqttState({
    this.status = MqttStatus.initial,
    this.lastReceivedMessage,
    this.feedback,
  });

  MqttState copyWith({
    MqttStatus? status,
    String? lastReceivedMessage,
    String? feedback,
    bool clearFeedback = false,
  }) {
    return MqttState(
      status: status ?? this.status,
      lastReceivedMessage: lastReceivedMessage ?? this.lastReceivedMessage,
      feedback: clearFeedback ? null : feedback ?? this.feedback,
    );
  }

  @override
  List<Object?> get props => [status, lastReceivedMessage, feedback];
}
