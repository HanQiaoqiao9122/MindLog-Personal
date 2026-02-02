import 'package:connectivity_plus/connectivity_plus.dart';

abstract class INetworkService {
  Future<bool> get isConnected;
  Stream<bool> get connectivityStream;
}

class NetworkService implements INetworkService {
  final Connectivity _connectivity = Connectivity();

  @override
  Future<bool> get isConnected async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }

  @override
  Stream<bool> get connectivityStream => _connectivity.onConnectivityChanged
      .map((result) => result != ConnectivityResult.none);
}
