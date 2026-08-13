import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import '../data/models/sos_payload_model.dart';

/// Controller untuk mengelola GPS: request permission, stream posisi real-time,
/// dan menyediakan koordinat terkini sebagai reactive state.
class GpsController extends GetxController {
  // === Reactive State ===

  /// Posisi GPS terakhir yang berhasil dibaca
  final Rx<Position?> currentPosition = Rx<Position?>(null);

  /// Status GPS
  final Rx<GpsStatus> gpsStatus = Rx<GpsStatus>(GpsStatus.initializing);

  /// Pesan error jika ada
  final RxString errorMessage = ''.obs;

  // === Internal ===
  Stream<Position>? _positionStream;

  // === Getters Convenience ===

  double? get latitude => currentPosition.value?.latitude;
  double? get longitude => currentPosition.value?.longitude;
  double? get accuracy => currentPosition.value?.accuracy;
  double? get altitude => currentPosition.value?.altitude;
  bool get hasPosition => currentPosition.value != null;
  bool get isReady => gpsStatus.value == GpsStatus.streaming;

  GpsData? get currentGpsData {
    final pos = currentPosition.value;
    if (pos == null) return null;
    return GpsData(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy,
      altitudeMeters: pos.altitude,
    );
  }

  @override
  void onInit() {
    super.onInit();
    _initializeGps();
  }

  @override
  void onClose() {
    super.onClose();
    // Stream akan otomatis dibersihkan oleh GC saat controller di-dispose
  }

  /// Inisialisasi GPS: cek service → minta permission → mulai stream
  Future<void> _initializeGps() async {
    gpsStatus.value = GpsStatus.initializing;

    // 1. Cek apakah GPS service aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      gpsStatus.value = GpsStatus.serviceDisabled;
      errorMessage.value =
          'Layanan GPS tidak aktif. Aktifkan GPS di pengaturan perangkat.';
      return;
    }

    // 2. Cek dan minta permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        gpsStatus.value = GpsStatus.permissionDenied;
        errorMessage.value =
            'Izin lokasi ditolak. Mohon izinkan akses lokasi untuk fitur SOS.';
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      gpsStatus.value = GpsStatus.permissionDeniedForever;
      errorMessage.value =
          'Izin lokasi diblokir permanen. Buka Pengaturan → Aplikasi → Prana Lintas → Izin Lokasi.';
      return;
    }

    // 3. Coba dapatkan posisi awal (sekali) sebelum stream
    try {
      gpsStatus.value = GpsStatus.acquiring;
      final initialPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      currentPosition.value = initialPosition;
    } catch (e) {
      // Tidak fatal — lanjut ke streaming
    }

    // 4. Mulai stream posisi real-time
    _startPositionStream();
  }

  void _startPositionStream() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Update setiap bergerak >5 meter
    );

    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    );

    _positionStream!.listen(
      (Position position) {
        currentPosition.value = position;
        gpsStatus.value = GpsStatus.streaming;
        errorMessage.value = '';
      },
      onError: (Object error) {
        gpsStatus.value = GpsStatus.error;
        errorMessage.value = 'Error GPS: ${error.toString()}';
      },
    );

    gpsStatus.value = GpsStatus.streaming;
  }

  /// Paksa refresh posisi secara manual (dipanggil saat user tap tombol refresh)
  Future<void> refreshPosition() async {
    if (gpsStatus.value == GpsStatus.serviceDisabled ||
        gpsStatus.value == GpsStatus.permissionDenied ||
        gpsStatus.value == GpsStatus.permissionDeniedForever) {
      await _initializeGps();
      return;
    }

    gpsStatus.value = GpsStatus.acquiring;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      currentPosition.value = position;
      gpsStatus.value = GpsStatus.streaming;
    } catch (e) {
      gpsStatus.value = GpsStatus.error;
      errorMessage.value = 'Gagal memperbarui lokasi: ${e.toString()}';
    }
  }

  /// Buka pengaturan aplikasi (untuk kasus permission denied forever)
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}

/// Status GPS
enum GpsStatus {
  initializing,
  acquiring,
  streaming,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

extension GpsStatusExtension on GpsStatus {
  String get label {
    switch (this) {
      case GpsStatus.initializing:
        return 'Menginisialisasi GPS...';
      case GpsStatus.acquiring:
        return 'Mencari sinyal GPS...';
      case GpsStatus.streaming:
        return 'GPS Aktif ✓';
      case GpsStatus.serviceDisabled:
        return 'GPS Mati';
      case GpsStatus.permissionDenied:
        return 'Izin GPS Ditolak';
      case GpsStatus.permissionDeniedForever:
        return 'Izin GPS Diblokir';
      case GpsStatus.error:
        return 'Error GPS';
    }
  }

  bool get isOk => this == GpsStatus.streaming;
}
