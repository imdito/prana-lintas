import 'dart:convert';

/// Model untuk payload SOS yang dikirim via BLE dan REST API.
/// Schema v1 — Prana Lintas MVP
class SosPayload {
  final String sosId;
  final int version;
  final String senderDeviceId;
  final int timestampUnix;
  final GpsData gps;
  final SosData sos;

  const SosPayload({
    required this.sosId,
    required this.version,
    required this.senderDeviceId,
    required this.timestampUnix,
    required this.gps,
    required this.sos,
  });

  factory SosPayload.fromJson(Map<String, dynamic> json) {
    return SosPayload(
      sosId: json['sos_id'] as String,
      version: json['version'] as int? ?? 1,
      senderDeviceId: json['sender_device_id'] as String,
      timestampUnix: json['timestamp_unix'] as int,
      gps: GpsData.fromJson(json['gps'] as Map<String, dynamic>),
      sos: SosData.fromJson(json['sos'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sos_id': sosId,
      'version': version,
      'sender_device_id': senderDeviceId,
      'timestamp_unix': timestampUnix,
      'gps': gps.toJson(),
      'sos': sos.toJson(),
    };
  }

  /// Serialisasi ke string JSON (untuk dikirim via BLE GATT)
  String toJsonString() => jsonEncode(toJson());

  /// Deserialisasi dari string JSON (saat diterima via BLE GATT)
  static SosPayload fromJsonString(String jsonString) {
    return SosPayload.fromJson(
      jsonDecode(jsonString) as Map<String, dynamic>,
    );
  }

  @override
  String toString() =>
      'SosPayload(sosId: $sosId, gps: ${gps.latitude}, ${gps.longitude})';
}

/// Data koordinat GPS
class GpsData {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? altitudeMeters;

  const GpsData({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.altitudeMeters,
  });

  factory GpsData.fromJson(Map<String, dynamic> json) {
    return GpsData(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyMeters: (json['accuracy_meters'] as num?)?.toDouble(),
      altitudeMeters: (json['altitude_meters'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      if (accuracyMeters != null) 'accuracy_meters': accuracyMeters,
      if (altitudeMeters != null) 'altitude_meters': altitudeMeters,
    };
  }

  String toDisplayString() {
    return '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
  }
}

/// Status dan kode pesan SOS
class SosData {
  final SosStatus status;
  final SosMessageCode messageCode;
  final int hopCount;
  final int? batteryLevel;

  const SosData({
    required this.status,
    required this.messageCode,
    required this.hopCount,
    this.batteryLevel,
  });

  factory SosData.fromJson(Map<String, dynamic> json) {
    return SosData(
      status: SosStatus.fromString(json['status'] as String? ?? 'ACTIVE'),
      messageCode: SosMessageCode.fromString(
        json['message_code'] as String? ?? 'SOS_GENERIC',
      ),
      hopCount: json['hop_count'] as int? ?? 0,
      batteryLevel: json['battery_level'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.value,
      'message_code': messageCode.value,
      'hop_count': hopCount,
      if (batteryLevel != null) 'battery_level': batteryLevel,
    };
  }
}

/// Enum status SOS
enum SosStatus {
  active('ACTIVE'),
  resolved('RESOLVED'),
  expired('EXPIRED');

  final String value;
  const SosStatus(this.value);

  static SosStatus fromString(String s) {
    return SosStatus.values.firstWhere(
      (e) => e.value == s,
      orElse: () => SosStatus.active,
    );
  }
}

/// Enum kode pesan / tipe bencana
enum SosMessageCode {
  generic('SOS_GENERIC', '🆘 Butuh Bantuan'),
  injured('SOS_INJURED', '🩹 Terluka / Sakit'),
  trapped('SOS_TRAPPED', '🚧 Terjebak / Tertimpa'),
  flood('SOS_FLOOD', '🌊 Banjir');

  final String value;
  final String label;
  const SosMessageCode(this.value, this.label);

  static SosMessageCode fromString(String s) {
    return SosMessageCode.values.firstWhere(
      (e) => e.value == s,
      orElse: () => SosMessageCode.generic,
    );
  }
}
