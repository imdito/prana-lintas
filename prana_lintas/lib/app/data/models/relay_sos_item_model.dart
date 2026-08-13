import 'sos_payload_model.dart';

enum RelaySendStatus {
  detected, // Sinyal BLE baru tertangkap
  sending,  // sedang proses POST ke HTTP backend
  sent,     // Berhasil dikirim ke backend (201 Created atau 409 Duplicate)
  queued,   // Offline/Gagal, menunggu koneksi internet untuk dikirim ulang
  failed,   // Gagal permanen setelah max retries
}

extension RelaySendStatusExtension on RelaySendStatus {
  String get label {
    switch (this) {
      case RelaySendStatus.detected:
        return 'Mendeteksi';
      case RelaySendStatus.sending:
        return 'Mengirim...';
      case RelaySendStatus.sent:
        return 'Terkirim ke Server';
      case RelaySendStatus.queued:
        return 'Mengantre (Offline)';
      case RelaySendStatus.failed:
        return 'Gagal';
    }
  }
}

class RelaySosItem {
  final SosPayload payload;
  final int? rssi;
  final DateTime receivedAt;
  RelaySendStatus status;
  String? errorMessage;
  int retryCount;

  RelaySosItem({
    required this.payload,
    this.rssi,
    DateTime? receivedAt,
    this.status = RelaySendStatus.detected,
    this.errorMessage,
    this.retryCount = 0,
  }) : receivedAt = receivedAt ?? DateTime.now();
}
