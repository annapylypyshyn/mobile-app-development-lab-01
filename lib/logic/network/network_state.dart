import 'package:equatable/equatable.dart';

enum NetworkStatus { initial, loading, online, offline, failure }

class NetworkState extends Equatable {
  final NetworkStatus status;
  final String networkType;
  final String? message;

  const NetworkState({
    this.status = NetworkStatus.initial,
    this.networkType = 'Unknown',
    this.message,
  });

  bool get isConnected => status == NetworkStatus.online;

  @override
  List<Object?> get props => [status, networkType, message];
}
