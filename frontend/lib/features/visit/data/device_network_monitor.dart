import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:context_app/features/visit/domain/services/network_monitor.dart';

class DeviceNetworkMonitor implements NetworkMonitor {
  DeviceNetworkMonitor([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<bool> get onWifi async* {
    yield _isWifi(await _connectivity.checkConnectivity());
    yield* _connectivity.onConnectivityChanged.map(_isWifi);
  }

  static bool _isWifi(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi) ||
      results.contains(ConnectivityResult.ethernet);
}
