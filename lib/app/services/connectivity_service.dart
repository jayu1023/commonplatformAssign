import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService(this._connectivity);

  final Connectivity _connectivity;
  final _controller = StreamController<bool>.broadcast();

  bool _isConnected = true;
  bool get isConnected => _isConnected;
  Stream<bool> get changes => _controller.stream;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> init() async {
    final current = await _connectivity.checkConnectivity();
    _setConnected(_hasConnection(current));

    _subscription = _connectivity.onConnectivityChanged.listen((resultList) {
      _setConnected(_hasConnection(resultList));
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return !results.contains(ConnectivityResult.none);
  }

  void _setConnected(bool value) {
    if (_isConnected == value) {
      return;
    }
    _isConnected = value;
    _controller.add(value);
  }

  Future<void> dispose() async {
    _subscription?.cancel();
    await _controller.close();
  }
}
