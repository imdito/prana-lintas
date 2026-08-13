import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  final Connectivity _connectivity = Connectivity();
  final isOnline = false.obs;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  // Callback saat koneksi internet kembali aktif
  Function()? onConnectionRestored;

  @override
  void onInit() {
    super.onInit();
    _checkInitialConnectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  Future<void> _checkInitialConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateConnectionStatus(results);
    } catch (_) {
      isOnline.value = false;
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final hasConnection = results.any((result) =>
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.ethernet);

    final wasOffline = !isOnline.value;
    isOnline.value = hasConnection;

    if (wasOffline && hasConnection) {
      // Panggil trigger auto-retry jika ada callback yang didaftarkan
      onConnectionRestored?.call();
    }
  }

  Future<bool> checkConnection() async {
    final results = await _connectivity.checkConnectivity();
    final hasConn = results.any((r) =>
        r == ConnectivityResult.mobile ||
        r == ConnectivityResult.wifi ||
        r == ConnectivityResult.ethernet);
    isOnline.value = hasConn;
    return hasConn;
  }
}
