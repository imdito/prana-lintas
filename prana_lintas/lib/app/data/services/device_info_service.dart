import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class DeviceInfoService {
  static const String _deviceIdKey = 'prana_lintas_device_id';

  /// Mengambil device_id unik. Jika belum ada, buat baru dan simpan ke SharedPreferences.
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString(_deviceIdKey);

    if (deviceId == null || deviceId.isEmpty) {
      final shortUuid = const Uuid().v4().substring(0, 8).toUpperCase();
      deviceId = 'PL-$shortUuid';
      await prefs.setString(_deviceIdKey, deviceId);
    }

    return deviceId;
  }
}
