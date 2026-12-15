import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  // MQTT broker для тестування
  static const String broker = 'broker.hivemq.com';
  static const int port = 8883;

  late MqttServerClient _client;
  bool _clientInitialized = false;

  // Потік отриманих MQTT-повідомлень
  final StreamController<String> _messageController =
      StreamController<String>.broadcast();

  Stream<String> get messages => _messageController.stream;

  bool get isConnected =>
      _clientInitialized &&
      _client.connectionStatus?.state == MqttConnectionState.connected;
  // Підключення до MQTT broker

  Future<bool> connect() async {
    final clientId = 'hf_${DateTime.now().millisecondsSinceEpoch}';

    _client = MqttServerClient.withPort(broker, clientId, port);
    _clientInitialized = true;

    // Використовуємо MQTT 3.1.1
    _client.secure = true;
    _client.setProtocolV311();

    _client.logging(on: true);
    _client.keepAlivePeriod = 20;
    _client.connectTimeoutPeriod = 30000;
    _client.autoReconnect = false;

    _client.onConnected = () {
      debugPrint('MQTT: Connected successfully');
    };

    _client.onDisconnected = () {
      debugPrint('MQTT: Disconnected');
      debugPrint('MQTT disconnect status: ${_client.connectionStatus}');
    };

    _client.onSubscribed = (topic) {
      debugPrint('MQTT: Subscribed to $topic');
    };

    _client.connectionMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean();

    try {
      debugPrint('MQTT: Connecting to $broker:$port');

      await _client.connect();

      debugPrint('MQTT connection state: ${_client.connectionStatus?.state}');

      if (!isConnected) {
        debugPrint(
          'MQTT connection failed: ${_client.connectionStatus?.returnCode}',
        );
        _client.disconnect();
        return false;
      }

      _client.updates?.listen((events) {
        if (events.isEmpty) return;

        final event = events.first;
        final message = event.payload as MqttPublishMessage;

        final payload = MqttPublishPayload.bytesToStringAsString(
          message.payload.message,
        );

        debugPrint('MQTT received: ${event.topic} -> $payload');
        _messageController.add(payload);
      });

      return true;
    } catch (e) {
      debugPrint('MQTT connection exception: $e');
      debugPrint('MQTT connection status: ${_client.connectionStatus}');

      _client.disconnect();
      return false;
    }
  }

  // Підписка на Topic
  void subscribe(String topic) {
    if (!isConnected) {
      debugPrint('MQTT is not connected');
      return;
    }

    _client.subscribe(topic, MqttQos.atLeastOnce);
  }

  // Відправлення повідомлення
  void publish(String topic, String message) {
    if (!isConnected) {
      debugPrint('Cannot publish: MQTT is disconnected');
      return;
    }

    final builder = MqttClientPayloadBuilder();
    builder.addString(message);

    _client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);

    debugPrint('Published: $topic -> $message');
  }

  // Відключення
  void disconnect() {
    if (isConnected) {
      _client.disconnect();
    }
  }

  // Закриття сервісу
  void dispose() {
    disconnect();
    _messageController.close();
  }
}
