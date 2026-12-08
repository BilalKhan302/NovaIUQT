import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final connectivityProvider = NotifierProvider<ConnectivityController, bool>(
  ConnectivityController.new,
);

class ConnectivityController extends Notifier<bool> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  bool build() {
    ref.onDispose(() => _subscription?.cancel());
    try {
      final connectivity = Connectivity();
      _subscription = connectivity.onConnectivityChanged.listen((results) {
        if (ref.mounted) state = _online(results);
      }, onError: (_, _) {});
      connectivity.checkConnectivity().then((results) {
        if (ref.mounted) state = _online(results);
      }, onError: (_, _) {});
    } catch (_) {}
    return true;
  }

  bool _online(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }
}
