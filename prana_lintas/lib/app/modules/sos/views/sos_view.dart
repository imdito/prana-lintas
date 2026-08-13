import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../controllers/sos_controller.dart';
import '../../../controllers/gps_controller.dart';
import '../../../controllers/ble_controller.dart';
import '../../../data/models/sos_payload_model.dart';
import '../../../data/models/relay_sos_item_model.dart';
import '../../../data/services/connectivity_service.dart';
import '../../../data/providers/api_provider.dart';

class SosView extends GetView<SosController> {
  const SosView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildModeSelector(),
                    const SizedBox(height: 24),
                    _buildBleCard(),
                    const SizedBox(height: 24),
                    _buildGpsCard(),
                    const SizedBox(height: 24),
                    Obx(() {
                      if (controller.isVictimMode) {
                        return Column(
                          children: [
                            _buildMessageTypeSelector(),
                            const SizedBox(height: 32),
                            _buildSosButton(context),
                            const SizedBox(height: 20),
                            _buildStatusCard(),
                          ],
                        );
                      } else {
                        return _buildRelayScanner();
                      }
                    }),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TOP BAR ─────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Logo + Nama App
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF3B3B), Color(0xFFFF6B35)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.sos_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prana Lintas',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  'Sistem Komunikasi Darurat',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Device ID badge
          Obx(() => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: Text(
                  controller.deviceId.value.isEmpty
                      ? '...'
                      : controller.deviceId.value,
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // ─── MODE SELECTOR ────────────────────────────────────────────────────────
  Widget _buildModeSelector() {
    return Semantics(
      label: 'Pilih mode perangkat',
      child: Obx(() {
        final mode = controller.deviceMode.value;
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              _buildModeTab(
                label: '🆘  Mode Korban',
                sublabel: 'Kirim SOS via BLE',
                isActive: mode == DeviceMode.victim,
                onTap: () => controller.toggleMode(DeviceMode.victim),
              ),
              _buildModeTab(
                label: '📡  Mode Relay',
                sublabel: 'Terima & Teruskan',
                isActive: mode == DeviceMode.relay,
                onTap: () => controller.toggleMode(DeviceMode.relay),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildModeTab({
    required String label,
    required String sublabel,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isActive
                ? const LinearGradient(
                    colors: [Color(0xFF2D1F6E), Color(0xFF1E3A6E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(12),
            border: isActive
                ? Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.5))
                : null,
          ),
          child: Column(
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  color: isActive ? Colors.white : Colors.white38,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: GoogleFonts.inter(
                  color: isActive
                      ? Colors.white60
                      : Colors.white.withValues(alpha: 0.2),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BLE CARD ─────────────────────────────────────────────────────────────
  Widget _buildBleCard() {
    return Obx(() {
      final ble = Get.find<BleController>();
      final isGranted = ble.hasBlePermission.value;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF16162A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isGranted
                ? const Color(0xFF00E676).withValues(alpha: 0.4)
                : Colors.orange.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isGranted
                        ? const Color(0xFF00E676).withValues(alpha: 0.15)
                        : Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isGranted ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                    color: isGranted ? const Color(0xFF00E676) : Colors.orange,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Perizinan Bluetooth',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isGranted
                        ? const Color(0xFF00E676).withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isGranted
                          ? const Color(0xFF00E676).withValues(alpha: 0.4)
                          : Colors.orange.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    isGranted ? 'Akses Diizinkan' : 'Belum Diizinkan',
                    style: GoogleFonts.inter(
                      color: isGranted ? const Color(0xFF00E676) : Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (!isGranted) ...[
              const SizedBox(height: 16),
              Text(
                'Aplikasi butuh izin Bluetooth dan Lokasi agar dapat mencari dan memancarkan sinyal darurat tanpa internet.',
                style: GoogleFonts.inter(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => ble.requestBlePermissions(),
                  icon: const Icon(Icons.security, color: Color(0xFF6C63FF), size: 16),
                  label: Text(
                    'Minta Izin',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF6C63FF),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  // ─── GPS CARD ─────────────────────────────────────────────────────────────
  Widget _buildGpsCard() {
    return Obx(() {
      final gps = Get.find<GpsController>();
      final status = gps.gpsStatus.value;
      final position = gps.currentPosition.value;

      return Semantics(
        label: 'Status GPS: ${status.label}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF16162A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: status.isOk
                  ? const Color(0xFF00E676).withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: status.isOk
                          ? const Color(0xFF00E676).withValues(alpha: 0.15)
                          : Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      status.isOk ? Icons.gps_fixed : Icons.gps_not_fixed,
                      color: status.isOk
                          ? const Color(0xFF00E676)
                          : Colors.orange,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Lokasi GPS',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Status chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: status.isOk
                          ? const Color(0xFF00E676).withValues(alpha: 0.1)
                          : Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: status.isOk
                            ? const Color(0xFF00E676).withValues(alpha: 0.4)
                            : Colors.orange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      status.label,
                      style: GoogleFonts.inter(
                        color:
                            status.isOk ? const Color(0xFF00E676) : Colors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (position != null) ...[
                _buildGpsRow(
                  icon: Icons.location_on,
                  label: 'Koordinat',
                  value:
                      '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}',
                  highlight: true,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildGpsRow(
                        icon: Icons.my_location,
                        label: 'Akurasi',
                        value: '±${position.accuracy.toStringAsFixed(0)}m',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildGpsRow(
                        icon: Icons.terrain,
                        label: 'Ketinggian',
                        value: '${position.altitude.toStringAsFixed(0)}m',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildGpsRow(
                  icon: Icons.access_time,
                  label: 'Diperbarui',
                  value: DateFormat('HH:mm:ss').format(DateTime.now()),
                ),
              ] else ...[
                Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      if (status == GpsStatus.initializing ||
                          status == GpsStatus.acquiring)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.orange),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        gps.errorMessage.value.isNotEmpty
                            ? gps.errorMessage.value
                            : 'Mencari sinyal GPS...',
                        style: GoogleFonts.inter(
                          color: Colors.white54,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (status == GpsStatus.permissionDeniedForever) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: gps.openAppSettings,
                          icon: const Icon(Icons.settings,
                              color: Color(0xFF6C63FF), size: 16),
                          label: Text(
                            'Buka Pengaturan',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF6C63FF),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (status != GpsStatus.initializing) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: gps.refreshPosition,
                    icon: const Icon(Icons.refresh,
                        color: Color(0xFF6C63FF), size: 16),
                    label: Text(
                      'Perbarui',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF6C63FF),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildGpsRow({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white30, size: 14),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: GoogleFonts.inter(color: Colors.white38, fontSize: 12),
        ),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              color: highlight ? const Color(0xFF00E676) : Colors.white70,
              fontSize: highlight ? 13 : 12,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ─── MESSAGE TYPE SELECTOR ────────────────────────────────────────────────
  Widget _buildMessageTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jenis Bantuan yang Dibutuhkan',
          style: GoogleFonts.inter(
            color: Colors.white70,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Obx(() {
          final selected = controller.selectedMessageCode.value;
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.8,
            children: SosMessageCode.values.map((code) {
              final isSelected = selected == code;
              return Semantics(
                button: true,
                selected: isSelected,
                label: code.label,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.selectMessageCode(code);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFF3B3B).withValues(alpha: 0.15)
                          : const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFFF3B3B).withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.08),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      code.label,
                      style: GoogleFonts.inter(
                        color: isSelected ? Colors.white : Colors.white54,
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  // ─── SOS BUTTON ──────────────────────────────────────────────────────────
  Widget _buildSosButton(BuildContext context) {
    return Obx(() {
      final isActive = controller.isSosActive;
      final gpsReady = Get.find<GpsController>().hasPosition;

      return Column(
        children: [
          // Tombol SOS Utama
          Semantics(
            button: true,
            label: isActive ? 'Hentikan SOS' : 'Kirim Sinyal SOS',
            hint: isActive
                ? 'Tekan untuk menghentikan siaran SOS'
                : 'Tekan untuk memancarkan sinyal darurat via Bluetooth',
            child: GestureDetector(
              onTap: () async {
                HapticFeedback.heavyImpact();
                if (isActive) {
                  controller.cancelSos();
                } else {
                  await controller.activateSos();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: isActive
                        ? [
                            const Color(0xFFFF3B3B),
                            const Color(0xFFAA0000),
                          ]
                        : gpsReady
                            ? [
                                const Color(0xFFFF5555),
                                const Color(0xFFCC2200),
                              ]
                            : [
                                const Color(0xFF555555),
                                const Color(0xFF333333),
                              ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isActive
                          ? const Color(0xFFFF3B3B).withValues(alpha: 0.6)
                          : const Color(0xFFFF3B3B).withValues(alpha: 0.3),
                      blurRadius: isActive ? 50 : 30,
                      spreadRadius: isActive ? 10 : 0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isActive)
                      _buildPulseIndicator()
                    else
                      const Icon(
                        Icons.sos_rounded,
                        color: Colors.white,
                        size: 64,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      isActive ? 'STOP' : 'SOS',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                    Text(
                      isActive ? 'Memancarkan...' : 'Tekan untuk Darurat',
                      style: GoogleFonts.inter(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Warning jika GPS tidak tersedia
          if (!gpsReady) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber, color: Colors.orange, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'GPS belum aktif. SOS akan menyertakan\nlokasi terakhir yang diketahui.',
                    style: GoogleFonts.inter(
                      color: Colors.orange,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    });
  }

  Widget _buildPulseIndicator() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1.0),
      duration: const Duration(milliseconds: 600),
      builder: (_, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: const Icon(Icons.wifi_tethering, color: Colors.white, size: 60),
    );
  }

  // ─── STATUS CARD ──────────────────────────────────────────────────────────
  Widget _buildStatusCard() {
    return Obx(() {
      final state = controller.sosState.value;
      final payload = controller.activeSosPayload.value;

      if (state == SosState.idle) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF16162A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: state == SosState.broadcasting
                ? const Color(0xFFFF3B3B).withValues(alpha: 0.4)
                : Colors.orange.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  state == SosState.broadcasting
                      ? Icons.cell_tower
                      : Icons.warning,
                  color: state == SosState.broadcasting
                      ? const Color(0xFFFF3B3B)
                      : Colors.orange,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Status Sinyal',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStatusRow('Status', state.label),
            if (payload != null) ...[
              const SizedBox(height: 6),
              _buildStatusRow('SOS ID', payload.sosId),
              const SizedBox(height: 6),
              _buildStatusRow('Tipe', payload.sos.messageCode.label),
              const SizedBox(height: 6),
              _buildStatusRow(
                'Koordinat',
                payload.gps.toDisplayString(),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildStatusRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: GoogleFonts.inter(color: Colors.white38, fontSize: 12),
          ),
        ),
        const Text(' : ', style: TextStyle(color: Colors.white24)),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ─── RELAY SCANNER UI ─────────────────────────────────────────────────────
  Widget _buildRelayScanner() {
    return Obx(() {
      final ble = Get.find<BleController>();
      final connectivity = Get.isRegistered<ConnectivityService>()
          ? Get.find<ConnectivityService>()
          : null;
      final isOnline = connectivity?.isOnline.value ?? false;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Status Koneksi Internet & Config Backend
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isOnline
                  ? const Color(0xFF00E676).withValues(alpha: 0.1)
                  : Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isOnline
                    ? const Color(0xFF00E676).withValues(alpha: 0.3)
                    : Colors.amber.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isOnline ? Icons.wifi : Icons.wifi_off,
                  color: isOnline ? const Color(0xFF00E676) : Colors.amber,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isOnline
                        ? 'Internet Aktif (Auto-POST Server)'
                        : 'Offline: Sinyal akan di-queue & dikirim saat terhubung',
                    style: GoogleFonts.inter(
                      color: isOnline ? const Color(0xFF00E676) : Colors.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white70, size: 20),
                  onPressed: () => _showBackendConfigDialog(Get.context!),
                  tooltip: 'Atur IP Backend Server',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Banner Scanner BLE
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ble.isScanning.value
                  ? const Color(0xFF00E676).withValues(alpha: 0.1)
                  : Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ble.isScanning.value
                    ? const Color(0xFF00E676).withValues(alpha: 0.3)
                    : Colors.orange.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  ble.isScanning.value ? Icons.bluetooth_searching : Icons.bluetooth_disabled,
                  color: ble.isScanning.value ? const Color(0xFF00E676) : Colors.orange,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scanner BLE Aktif',
                        style: GoogleFonts.inter(
                          color: ble.isScanning.value ? const Color(0xFF00E676) : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'ID Relay: ${ble.relayDeviceId.value.isNotEmpty ? ble.relayDeviceId.value : 'Generating...'}',
                        style: GoogleFonts.inter(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ble.isScanning.value)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E676)),
                    ),
                  )
              ],
            ),
          ),
          if (ble.bleError.value.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              ble.bleError.value,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sinyal Tertangkap (${ble.detectedRelayItems.length})',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (ble.detectedRelayItems.any((item) =>
                  item.status == RelaySendStatus.queued ||
                  item.status == RelaySendStatus.failed))
                TextButton.icon(
                  onPressed: () => ble.flushQueuedPayloads(),
                  icon: const Icon(Icons.refresh, size: 16, color: Color(0xFF00E676)),
                  label: Text(
                    'Kirim Antrean',
                    style: GoogleFonts.inter(color: const Color(0xFF00E676), fontSize: 12),
                  ),
                )
            ],
          ),
          const SizedBox(height: 12),
          if (ble.detectedRelayItems.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  'Belum ada sinyal terdeteksi.',
                  style: GoogleFonts.inter(color: Colors.white38),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ble.detectedRelayItems.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = ble.detectedRelayItems[index];
                final payload = item.payload;

                Color statusColor;
                IconData statusIcon;
                switch (item.status) {
                  case RelaySendStatus.sent:
                    statusColor = const Color(0xFF00E676);
                    statusIcon = Icons.check_circle_outline;
                    break;
                  case RelaySendStatus.sending:
                    statusColor = Colors.lightBlueAccent;
                    statusIcon = Icons.sync;
                    break;
                  case RelaySendStatus.queued:
                    statusColor = Colors.amber;
                    statusIcon = Icons.hourglass_top;
                    break;
                  case RelaySendStatus.failed:
                    statusColor = Colors.redAccent;
                    statusIcon = Icons.error_outline;
                    break;
                  case RelaySendStatus.detected:
                    statusColor = Colors.white54;
                    statusIcon = Icons.sensors;
                    break;
                }

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16162A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF3B3B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              payload.sos.messageCode.label,
                              style: GoogleFonts.inter(
                                color: const Color(0xFFFF3B3B),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              if (item.rssi != null) ...[
                                Text(
                                  '📶 ${item.rssi} dBm',
                                  style: GoogleFonts.jetBrainsMono(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                DateFormat('HH:mm:ss').format(item.receivedAt),
                                style: GoogleFonts.jetBrainsMono(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildStatusRow('Koordinat', payload.gps.toDisplayString()),
                      const SizedBox(height: 4),
                      _buildStatusRow('Sender ID', payload.senderDeviceId),
                      const SizedBox(height: 8),
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 4),

                      // Status Pengiriman ke Backend
                      Row(
                        children: [
                          Icon(statusIcon, color: statusColor, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.status.label,
                              style: GoogleFonts.inter(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (item.status == RelaySendStatus.queued ||
                              item.status == RelaySendStatus.failed)
                            GestureDetector(
                              onTap: () => ble.flushQueuedPayloads(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  'Coba lagi',
                                  style: GoogleFonts.inter(
                                    color: statusColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (item.errorMessage != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.errorMessage!,
                          style: GoogleFonts.inter(color: Colors.white38, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      );
    });
  }

  void _showBackendConfigDialog(BuildContext context) async {
    final currentUrl = await ApiProvider.getBaseUrl();
    final textController = TextEditingController(text: currentUrl);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16162A),
        title: Text(
          'Konfigurasi Backend API',
          style: GoogleFonts.inter(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan IP laptop/server tempat Express.js berjalan:',
              style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'http://192.168.1.X:3000/api/v1',
                hintStyle: const TextStyle(color: Colors.white24),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiProvider.setBaseUrl(textController.text);
              if (ctx.mounted) Navigator.pop(ctx);
              Get.snackbar(
                'Sukses',
                'URL Backend diperbarui ke ${textController.text}',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: const Color(0xFF00E676),
                colorText: Colors.black,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E676)),
            child: const Text('Simpan', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
