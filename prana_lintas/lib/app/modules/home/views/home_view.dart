import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/home_controller.dart';
import '../../../routes/app_pages.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildHeroSection(context),
                      _buildInfoCards(context),
                      _buildActionButton(context),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HERO SECTION ─────────────────────────────────────────────────────────
  Widget _buildHeroSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 40),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
      ),
      child: Column(
        children: [
          // Logo Container (Flat, High Contrast, Solid Red)
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primary,
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: const Icon(
              Icons.sos_rounded,
              color: Color(0xFFF3F4F6),
              size: 52,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Prana Lintas',
            style: GoogleFonts.atkinsonHyperlegible(
              color: const Color(0xFFF3F4F6),
              fontSize: 36,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sistem Komunikasi Darurat\nTanpa Internet — Untuk Semua',
            style: GoogleFonts.atkinsonHyperlegible(
              color: const Color(0xFF9CA3AF),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          // Status indicator online/offline
          _buildNetworkStatus(),
        ],
      ),
    );
  }

  Widget _buildNetworkStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: const Color(0xFF2E7D32).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Sistem Siap Beroperasi',
            style: GoogleFonts.atkinsonHyperlegible(
              color: const Color(0xFF2E7D32),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ─── INFO CARDS ───────────────────────────────────────────────────────────
  Widget _buildInfoCards(BuildContext context) {
    final features = [
      {
        'icon': Icons.bluetooth_rounded,
        'color': const Color(0xFF4FC3F7),
        'title': 'BLE Mesh',
        'desc': 'Kirim sinyal SOS via Bluetooth tanpa internet',
      },
      {
        'icon': Icons.gps_fixed_rounded,
        'color': const Color(0xFF2E7D32),
        'title': 'GPS Offline',
        'desc': 'Lokasi akurat tanpa memerlukan koneksi data',
      },
      {
        'icon': Icons.people_alt_rounded,
        'color': const Color(0xFFFBC02D),
        'title': 'Relay Warga',
        'desc': 'Sinyal diteruskan lewat HP warga sekitar',
      },
      {
        'icon': Icons.accessibility_new_rounded,
        'color': Theme.of(context).colorScheme.secondary,
        'title': 'Ramah Difabel',
        'desc': 'UI besar, kontras tinggi, dukungan TalkBack',
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: features.length,
          separatorBuilder: (context, index) => Divider(
            color: Colors.white.withValues(alpha: 0.05),
            height: 1,
            indent: 56,
          ),
          itemBuilder: (context, index) {
            final f = features[index];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (f['color'] as Color).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      f['icon'] as IconData,
                      color: f['color'] as Color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f['title'] as String,
                          style: GoogleFonts.atkinsonHyperlegible(
                            color: const Color(0xFFF3F4F6),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          f['desc'] as String,
                          style: GoogleFonts.atkinsonHyperlegible(
                            color: const Color(0xFF9CA3AF),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── ACTION BUTTON ────────────────────────────────────────────────────────
  Widget _buildActionButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
      child: Column(
        children: [
          // Tombol Utama — Buka SOS
          Semantics(
            button: true,
            label: 'Buka halaman SOS darurat',
            child: SizedBox(
              width: double.infinity,
              height: 64,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Get.toNamed(Routes.SOS);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.sos_rounded, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      'BUKA PANEL SOS',
                      style: GoogleFonts.atkinsonHyperlegible(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Untuk digunakan saat kondisi darurat bencana',
            style: GoogleFonts.atkinsonHyperlegible(
              color: const Color(0xFF9CA3AF),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
