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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                    _buildModeSelector(context),
                    const SizedBox(height: 24),
                    _buildBleCard(context),
                    const SizedBox(height: 24),
                    _buildGpsCard(context),
                    const SizedBox(height: 24),
                    Obx(() {
                      if (controller.isVictimMode) {
                        return Column(
                          children: [
                            _buildMessageTypeSelector(context),
                            const SizedBox(height: 32),
                            _buildSosButton(context),
                            const SizedBox(height: 20),
                            _buildStatusCard(context),
                          ],
                        );
                      } else {
                        return _buildRelayScanner(context);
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
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Logo (Flat Red Circle)
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.sos_rounded, color: Color(0xFFF3F4F6), size: 20),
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
                  style: GoogleFonts.atkinsonHyperlegible(
                    color: const Color(0xFFF3F4F6),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  'Sistem Komunikasi Darurat',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.atkinsonHyperlegible(
                    color: const Color(0xFF9CA3AF),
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
                    color: const Color(0xFF9CA3AF),
                    fontSize: 10,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // ─── MODE SELECTOR ────────────────────────────────────────────────────────
  Widget _buildModeSelector(BuildContext context) {
    return Semantics(
      label: 'Pilih mode perangkat',
      child: Obx(() {
        final mode = controller.deviceMode.value;
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              _buildModeTab(
                context,
                label: 'Mode Korban',
                sublabel: 'Kirim SOS via BLE',
                isActive: mode == DeviceMode.victim,
                onTap: () => controller.toggleMode(DeviceMode.victim),
              ),
              _buildModeTab(
                context,
                label: 'Mode Relay',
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

  Widget _buildModeTab(
    BuildContext context, {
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
            color: isActive
                ? const Color(0xFF2C2C2C)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isActive
                ? Border.all(color: Theme.of(context).colorScheme.primary)
                : Border.all(color: Colors.transparent),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: GoogleFonts.atkinsonHyperlegible(
                  color: isActive ? const Color(0xFFF3F4F6) : const Color(0xFF9CA3AF),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: GoogleFonts.atkinsonHyperlegible(
                  color: isActive
                      ? const Color(0xFF9CA3AF)
                      : const Color(0xFF9CA3AF).withValues(alpha: 0.4),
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
  Widget _buildBleCard(BuildContext context) {
    return Obx(() {
      final ble = Get.find<BleController>();
      final isGranted = ble.hasBlePermission.value;
      const successColor = Color(0xFF2E7D32);
      const warningColor = Color(0xFFFBC02D);

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isGranted
                ? successColor.withValues(alpha: 0.4)
                : warningColor.withValues(alpha: 0.4),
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
                        ? successColor.withValues(alpha: 0.15)
                        : warningColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isGranted ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                    color: isGranted ? successColor : warningColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Perizinan Bluetooth',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: GoogleFonts.atkinsonHyperlegible(
                      color: const Color(0xFFF3F4F6),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isGranted
                        ? successColor.withValues(alpha: 0.1)
                        : warningColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isGranted
                          ? successColor.withValues(alpha: 0.4)
                          : warningColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    isGranted ? 'Akses Diizinkan' : 'Belum Diizinkan',
                    style: GoogleFonts.atkinsonHyperlegible(
                      color: isGranted ? successColor : warningColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (!isGranted) ...[
              const SizedBox(height: 16),
              Text(
                'Aplikasi butuh izin Bluetooth dan Lokasi agar dapat mencari dan memancarkan sinyal darurat tanpa internet.',
                style: GoogleFonts.atkinsonHyperlegible(
                  color: const Color(0xFF9CA3AF),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => ble.requestBlePermissions(),
                  icon: Icon(Icons.security, color: Theme.of(context).colorScheme.primary, size: 16),
                  label: Text(
                    'Minta Izin',
                    style: GoogleFonts.atkinsonHyperlegible(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
  Widget _buildGpsCard(BuildContext context) {
    return Obx(() {
      final gps = Get.find<GpsController>();
      final status = gps.gpsStatus.value;
      final position = gps.currentPosition.value;
      const successColor = Color(0xFF2E7D32);
      const warningColor = Color(0xFFFBC02D);

      return Semantics(
        label: 'Status GPS: ${status.label}',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: status.isOk
                  ? successColor.withValues(alpha: 0.4)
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
                          ? successColor.withValues(alpha: 0.15)
                          : warningColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      status.isOk ? Icons.gps_fixed : Icons.gps_not_fixed,
                      color: status.isOk ? successColor : warningColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Lokasi GPS',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: const Color(0xFFF3F4F6),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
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
                          ? successColor.withValues(alpha: 0.1)
                          : warningColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: status.isOk
                            ? successColor.withValues(alpha: 0.4)
                            : warningColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      status.label,
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: status.isOk ? successColor : warningColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
                  highlightColor: successColor,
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
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(warningColor),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        gps.errorMessage.value.isNotEmpty
                            ? gps.errorMessage.value
                            : 'Mencari sinyal GPS...',
                        style: GoogleFonts.atkinsonHyperlegible(
                          color: const Color(0xFF9CA3AF),
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (status == GpsStatus.permissionDeniedForever) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: gps.openAppSettings,
                          icon: Icon(Icons.settings,
                              color: Theme.of(context).colorScheme.primary, size: 16),
                          label: Text(
                            'Buka Pengaturan',
                            style: GoogleFonts.atkinsonHyperlegible(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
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
                    icon: Icon(Icons.refresh,
                        color: Theme.of(context).colorScheme.primary, size: 16),
                    label: Text(
                      'Perbarui',
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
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
    Color highlightColor = const Color(0xFF2E7D32),
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white30, size: 14),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFF9CA3AF), fontSize: 12),
        ),
        Flexible(
          child: Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              color: highlight ? highlightColor : Colors.white70,
              fontSize: highlight ? 13 : 12,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ─── MESSAGE TYPE SELECTOR ────────────────────────────────────────────────
  Widget _buildMessageTypeSelector(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jenis Bantuan yang Dibutuhkan',
          style: GoogleFonts.atkinsonHyperlegible(
            color: const Color(0xFFF3F4F6),
            fontSize: 14,
            fontWeight: FontWeight.w700,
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
                          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Colors.white.withValues(alpha: 0.08),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      code.label,
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: isSelected ? const Color(0xFFF3F4F6) : const Color(0xFF9CA3AF),
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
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
      
      Color buttonColor;
      if (isActive) {
        buttonColor = Theme.of(context).colorScheme.primary;
      } else if (gpsReady) {
        buttonColor = Theme.of(context).colorScheme.secondary;
      } else {
        buttonColor = const Color(0xFF374151);
      }

      return Column(
        children: [
          // Tombol SOS Utama (Flat Solid Color, No Gradients/Shadows)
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
                  color: buttonColor,
                  border: Border.all(color: Colors.white24, width: 4),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isActive)
                      _buildPulseIndicator()
                    else
                      const Icon(
                        Icons.sos_rounded,
                        color: Color(0xFFF3F4F6),
                        size: 64,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      isActive ? 'STOP' : 'SOS',
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: const Color(0xFFF3F4F6),
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                      ),
                    ),
                    Text(
                      isActive ? 'Memancarkan...' : 'Tekan untuk Darurat',
                      style: GoogleFonts.atkinsonHyperlegible(
                        color: const Color(0xFF9CA3AF),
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
                color: const Color(0xFFFBC02D).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFBC02D).withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber, color: Color(0xFFFBC02D), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'GPS belum aktif. SOS akan menyertakan\nlokasi terakhir yang diketahui.',
                    style: GoogleFonts.atkinsonHyperlegible(
                      color: const Color(0xFFFBC02D),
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
  Widget _buildStatusCard(BuildContext context) {
    return Obx(() {
      final state = controller.sosState.value;
      final payload = controller.activeSosPayload.value;

      if (state == SosState.idle) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: state == SosState.broadcasting
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)
                : const Color(0xFFFBC02D).withValues(alpha: 0.4),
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
                      ? Theme.of(context).colorScheme.primary
                      : const Color(0xFFFBC02D),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Status Sinyal',
                  style: GoogleFonts.atkinsonHyperlegible(
                    color: const Color(0xFFF3F4F6),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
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
            style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFF9CA3AF), fontSize: 12),
          ),
        ),
        const Text(' : ', style: TextStyle(color: Colors.white24)),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.atkinsonHyperlegible(
              color: const Color(0xFFF3F4F6),
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ─── RELAY SCANNER UI ─────────────────────────────────────────────────────
  Widget _buildRelayScanner(BuildContext context) {
    return Obx(() {
      final ble = Get.find<BleController>();
      final connectivity = Get.isRegistered<ConnectivityService>()
          ? Get.find<ConnectivityService>()
          : null;
      final isOnline = connectivity?.isOnline.value ?? false;
      const successColor = Color(0xFF2E7D32);
      const warningColor = Color(0xFFFBC02D);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Status Koneksi Internet & Config Backend
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isOnline
                  ? successColor.withValues(alpha: 0.1)
                  : warningColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isOnline
                    ? successColor.withValues(alpha: 0.3)
                    : warningColor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isOnline ? Icons.wifi : Icons.wifi_off,
                  color: isOnline ? successColor : warningColor,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isOnline
                        ? 'Internet Aktif (Auto-POST Server)'
                        : 'Offline: Sinyal akan di-queue & dikirim saat terhubung',
                    style: GoogleFonts.atkinsonHyperlegible(
                      color: isOnline ? successColor : warningColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Color(0xFF9CA3AF), size: 20),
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
                  ? successColor.withValues(alpha: 0.1)
                  : warningColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ble.isScanning.value
                    ? successColor.withValues(alpha: 0.3)
                    : warningColor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  ble.isScanning.value ? Icons.bluetooth_searching : Icons.bluetooth_disabled,
                  color: ble.isScanning.value ? successColor : warningColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scanner BLE Aktif',
                        style: GoogleFonts.atkinsonHyperlegible(
                          color: ble.isScanning.value ? successColor : warningColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'ID Relay: ${ble.relayDeviceId.value.isNotEmpty ? ble.relayDeviceId.value : 'Generating...'}',
                        style: GoogleFonts.atkinsonHyperlegible(
                          color: const Color(0xFF9CA3AF),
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
                      valueColor: AlwaysStoppedAnimation<Color>(successColor),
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
                style: GoogleFonts.atkinsonHyperlegible(
                  color: const Color(0xFFF3F4F6),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (ble.detectedRelayItems.any((item) =>
                  item.status == RelaySendStatus.queued ||
                  item.status == RelaySendStatus.failed))
                TextButton.icon(
                  onPressed: () => ble.flushQueuedPayloads(),
                  icon: const Icon(Icons.refresh, size: 16, color: successColor),
                  label: Text(
                    'Kirim Antrean',
                    style: GoogleFonts.atkinsonHyperlegible(color: successColor, fontSize: 12, fontWeight: FontWeight.bold),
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
                  style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFF9CA3AF)),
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
                    statusColor = successColor;
                    statusIcon = Icons.check_circle_outline;
                    break;
                  case RelaySendStatus.sending:
                    statusColor = Colors.lightBlueAccent;
                    statusIcon = Icons.sync;
                    break;
                  case RelaySendStatus.queued:
                    statusColor = warningColor;
                    statusIcon = Icons.hourglass_top;
                    break;
                  case RelaySendStatus.failed:
                    statusColor = Theme.of(context).colorScheme.primary;
                    statusIcon = Icons.error_outline;
                    break;
                  case RelaySendStatus.detected:
                    statusColor = const Color(0xFF9CA3AF);
                    statusIcon = Icons.sensors;
                    break;
                }

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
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
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              payload.sos.messageCode.label,
                              style: GoogleFonts.atkinsonHyperlegible(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              if (item.rssi != null) ...[
                                const Icon(
                                  Icons.signal_cellular_alt_rounded,
                                  color: Color(0xFF9CA3AF),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${item.rssi} dBm',
                                  style: GoogleFonts.jetBrainsMono(
                                    color: const Color(0xFF9CA3AF),
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                DateFormat('HH:mm:ss').format(item.receivedAt),
                                style: GoogleFonts.jetBrainsMono(
                                  color: const Color(0xFF9CA3AF).withValues(alpha: 0.5),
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
                              style: GoogleFonts.atkinsonHyperlegible(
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
                                  style: GoogleFonts.atkinsonHyperlegible(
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
                          style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFF9CA3AF), fontSize: 11),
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
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Konfigurasi Backend API',
          style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFFF3F4F6), fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan IP laptop/server tempat Express.js berjalan:',
              style: GoogleFonts.atkinsonHyperlegible(color: const Color(0xFF9CA3AF), fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              style: GoogleFonts.jetBrainsMono(color: const Color(0xFFF3F4F6), fontSize: 13),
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
            child: const Text('Batal', style: TextStyle(color: Color(0xFF9CA3AF))),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiProvider.setBaseUrl(textController.text);
              if (ctx.mounted) Navigator.pop(ctx);
              Get.snackbar(
                'Sukses',
                'URL Backend diperbarui ke ${textController.text}',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: const Color(0xFF2E7D32),
                colorText: const Color(0xFFF3F4F6),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
            child: const Text('Simpan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
