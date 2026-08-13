import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/models/sos_payload_model.dart';
import '../utils/sos_id_generator.dart';
import 'gps_controller.dart';

/// Device mode: Korban (HP A) atau Relay/Gateway (HP B)
enum DeviceMode { victim, relay }

/// Controller utama yang mengatur logika SOS:
/// - Mengelola mode perangkat (Korban vs Relay)
/// - Membuat payload SOS
/// - Mengkoordinasikan GPS controller
/// - Menyimpan device ID permanen
class SosController extends GetxController {
  // === Lazy injected dependencies ===
  final GpsController _gpsController = Get.find<GpsController>();

  // === Reactive State ===

  /// Mode perangkat saat ini
  final Rx<DeviceMode> deviceMode = Rx<DeviceMode>(DeviceMode.victim);

  /// Status pengiriman SOS
  final Rx<SosState> sosState = Rx<SosState>(SosState.idle);

  /// Payload SOS yang aktif / sedang dipancarkan
  final Rx<SosPayload?> activeSosPayload = Rx<SosPayload?>(null);

  /// Kode tipe SOS yang dipilih user
  final Rx<SosMessageCode> selectedMessageCode =
      Rx<SosMessageCode>(SosMessageCode.generic);

  /// Device ID permanen (disimpan di SharedPreferences)
  final RxString deviceId = ''.obs;

  // === Getters ===

  bool get isVictimMode => deviceMode.value == DeviceMode.victim;
  bool get isRelayMode => deviceMode.value == DeviceMode.relay;
  bool get isSosActive => sosState.value == SosState.broadcasting;
  GpsController get gps => _gpsController;

  @override
  void onInit() {
    super.onInit();
    _loadOrCreateDeviceId();
  }

  /// Load device ID dari SharedPreferences, atau buat baru jika belum ada
  Future<void> _loadOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? storedId = prefs.getString('device_id');
    if (storedId == null) {
      storedId = 'PL-${const Uuid().v4().substring(0, 8).toUpperCase()}';
      await prefs.setString('device_id', storedId);
    }
    deviceId.value = storedId;
  }

  /// Toggle antara mode Korban dan Relay
  void toggleMode(DeviceMode mode) {
    if (isSosActive) return; // Jangan ganti mode saat SOS aktif
    deviceMode.value = mode;
  }

  /// Pilih tipe SOS (Generic, Injured, Trapped, Flood)
  void selectMessageCode(SosMessageCode code) {
    selectedMessageCode.value = code;
  }

  /// Buat dan aktifkan SOS — dipanggil saat user tekan tombol SOS
  Future<void> activateSos() async {
    if (isSosActive) return;
    if (!_gpsController.hasPosition) {
      // Coba refresh GPS dulu
      await _gpsController.refreshPosition();
      if (!_gpsController.hasPosition) {
        sosState.value = SosState.gpsUnavailable;
        return;
      }
    }

    // Buat payload SOS
    final now = DateTime.now();
    final position = _gpsController.currentPosition.value!;

    activeSosPayload.value = SosPayload(
      sosId: SosIdGenerator.generate(),
      version: 1,
      senderDeviceId: deviceId.value,
      timestampUnix: now.millisecondsSinceEpoch ~/ 1000,
      gps: GpsData(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        altitudeMeters: position.altitude,
      ),
      sos: SosData(
        status: SosStatus.active,
        messageCode: selectedMessageCode.value,
        hopCount: 0,
        batteryLevel: null, // Battery level akan diimplementasi di Sprint 2
      ),
    );

    sosState.value = SosState.broadcasting;
    // BLE broadcasting akan diinisiasi oleh BleController (Sprint 2)
    // yang akan listen perubahan state ini
  }

  /// Hentikan SOS aktif
  void cancelSos() {
    if (!isSosActive) return;
    sosState.value = SosState.idle;
    // BleController akan stop advertising saat state berubah ke idle
  }

  @override
  void onClose() {
    cancelSos();
    super.onClose();
  }
}

/// State pengiriman SOS
enum SosState {
  idle,
  broadcasting,
  gpsUnavailable,
  error,
}

extension SosStateExtension on SosState {
  String get label {
    switch (this) {
      case SosState.idle:
        return 'Siap';
      case SosState.broadcasting:
        return 'Memancarkan SOS...';
      case SosState.gpsUnavailable:
        return 'GPS Tidak Tersedia';
      case SosState.error:
        return 'Error';
    }
  }
}
