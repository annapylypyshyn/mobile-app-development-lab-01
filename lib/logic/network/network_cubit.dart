import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../services/network_service.dart';
import 'network_state.dart';

class NetworkCubit extends Cubit<NetworkState> {
  final NetworkService _networkService;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  NetworkCubit(this._networkService) : super(const NetworkState());

  Future<void> startMonitoring() async {
    emit(const NetworkState(status: NetworkStatus.loading));

    await _subscription?.cancel();

    _subscription = _networkService.connectivityStream.listen(
      _updateNetwork,
      onError: (error) {
        emit(
          NetworkState(
            status: NetworkStatus.failure,
            message: 'Network monitoring failed: $error',
          ),
        );
      },
    );

    try {
      final results = await _networkService.checkConnectivity();
      _updateNetwork(results);
    } catch (e) {
      emit(
        NetworkState(
          status: NetworkStatus.failure,
          message: 'Could not check network: $e',
        ),
      );
    }
  }

  void _updateNetwork(List<ConnectivityResult> results) {
    final connected = _networkService.isConnected(results);

    emit(
      NetworkState(
        status: connected ? NetworkStatus.online : NetworkStatus.offline,
        networkType: connected
            ? _networkService.getNetworkType(results)
            : 'No connection',
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
