# UI/UX Design Specification: P2P Mesh SOS App

## 1. Filosofi Desain
Aplikasi ini adalah alat penyelamat (lifeline). Desain harus mengomunikasikan **keandalan, urgensi, dan kejelasan**. 
- **Anti-AI Slop:** Tidak ada gradasi, elemen *glassmorphism*, atau warna-warna neon pastel.
- **Form Follows Function:** Setiap tombol dan teks memiliki tujuan jelas.
- **Low Cognitive Load:** Pengguna yang sedang panik, lansia, atau orang dengan gangguan penglihatan tidak boleh kebingungan mencari tombol utama.

---

## 2. Sistem Warna (Color Palette)
Dirancang dengan pendekatan *Dark Mode First* untuk kondisi minim cahaya (malam hari, pemadaman listrik, atau di bawah reruntuhan) agar tidak menyilaukan mata dan menghemat baterai. Kontras warna mematuhi standar WCAG AAA.

*   **Background (Latar Belakang):** `#121212` (Bukan hitam pekat `#000000` untuk mengurangi efek *halation* / mata silau bagi penderita astigmatisme).
*   **Surface (Kartu/Panel):** `#1E1E1E` (Memberikan batas elemen tanpa garis keras).
*   **Primary Action (Tombol SOS):** `#D32F2F` (Matte Red) atau `#E65100` (Safety Orange). Warna solid, tanpa gradasi. Cukup kontras namun tidak "neon".
*   **Success (Status Terkirim/Terkoneksi):** `#2E7D32` (Forest Green). Menenangkan dan jelas.
*   **Warning (Mencari Sinyal/Peer):** `#FBC02D` (Muted Yellow).
*   **Teks Utama (High Emphasis):** `#F3F4F6` (Off-white, sangat terbaca di latar gelap).
*   **Teks Sekunder (Medium Emphasis):** `#9CA3AF` (Abu-abu terang untuk informasi tambahan).

---

## 3. Tipografi (Typography)
Pemilihan font sangat krusial untuk inklusivitas lansia dan penderita disleksia.

*   **Font Family:** **Atkinson Hyperlegible** (Direkomendasikan oleh Braille Institute karena membedakan karakter mirip seperti 'l', 'I', dan '1') atau **Inter** (Sangat bersih untuk antarmuka).
*   **Hierarki Ukuran (Skalabel):**
    *   **Headline/Status:** 24pt - 32pt (Sangat besar, langsung terbaca sekilas).
    *   **Body/Instruksi:** 16pt - 18pt (Ukuran minimum yang disarankan untuk lansia).
    *   **Meta/Waktu:** 14pt (Ukuran terkecil, jangan gunakan di bawah ini).
*   **Weight (Ketebalan):** Hindari font *Light* atau *Thin*. Gunakan *Medium* (500) untuk teks biasa dan *Bold* (700) untuk aksi/status.

---

## 4. Aksesibilitas & Inklusivitas (A11y)
*   **Touch Targets (Area Sentuh):** Minimum **48x48 dp** untuk tombol biasa. Untuk tombol SOS utama, gunakan ukuran masif (minimal **120x120 dp** atau selebar layar).
*   **Feedback Multi-Sensori:** Karena layar mungkin sulit dilihat dalam kondisi tertentu, setiap aksi kritis harus disertai:
    *   *Visual:* Perubahan warna tombol saat ditekan.
    *   *Haptic/Vibrasi:* Getaran kuat (heavy impact) saat SOS berhasil aktif.
    *   *Audio:* Bunyi "beep" pendek jika memungkinkan dan tidak membahayakan pengguna.
*   **Color-Blind Friendly:** Jangan pernah mengandalkan warna saja untuk menyampaikan status.
    *   *Buruk:* Teks berubah dari merah ke hijau.
    *   *Baik:* Teks berubah dari "Status: Terputus" (dengan ikon ❌) menjadi "Status: Terhubung" (dengan ikon ✔️).

---

## 5. Struktur Antarmuka (Layout & Komponen)

### A. Layar Utama (Home / SOS Screen)
Layar ini harus sangat minimalis. Tidak ada menu burger, tidak ada tab bar yang membingungkan.

1.  **Header:**
    *   Kiri atas: Indikator Baterai & Kekuatan Sinyal Mesh Network (Ikon jumlah node/peer di sekitar).
    *   Kanan atas: Ikon roda gigi (Settings) dengan ukuran besar.
2.  **Center Stage (Tombol SOS):**
    *   Bentuk bundar masif atau persegi membulat di tengah layar.
    *   Teks tebal: **"KIRIM SOS"** atau **"MINTA BANTUAN"**.
    *   *Mekanisme:* "Hold to Send" (Tahan 3 detik) untuk mencegah sentuhan tidak sengaja saat HP dimasukkan ke kantong secara terburu-buru. Tampilkan *progress bar* melingkar saat ditahan.
3.  **Status Bar (Bawah tombol):**
    *   Teks dinamis yang besar: "Terhubung dengan 3 perangkat di sekitar" atau "Mencari perangkat...".

### B. Layar Pesan / Paket P2P
Jika pengguna perlu mengirim informasi spesifik selain sinyal darurat (misal: "Butuh Medis", "Terjebak").

1.  **Quick Taps (Opsi Cepat):**
    *   Gunakan grid tombol besar (2x2) dengan ikon solid dan teks jelas.
    *   Contoh tombol: 🩸 **MEDIS**, 🏚️ **TERJEBAK**, 🍞 **LOGISTIK**, ⚠️ **BAHAYA LAIN**.
    *   *(Ikonografi menggunakan material/sf symbols standar yang flat, bukan emoji berwarna agar kontras tetap terjaga).*
2.  **Custom Message:**
    *   Area teks input besar dengan kontras tinggi. Keyboard harus otomatis muncul dengan tema gelap.

### C. Layar Status Jaringan (Mesh Radar)
*   Hindari animasi radar berputar (gaya sci-fi) yang memakan resource dan mengalihkan fokus.
*   Gunakan daftar (List View) sederhana:
    *   "Perangkat A - 10 meter (Sinyal Kuat)"
    *   "Perangkat B - Melalui Relay (Sinyal Lemah)"

---

## 6. Penanganan Kondisi Khusus (Edge Cases)
*   **Layar Terkunci / Lock Screen:** Jika memungkinkan secara arsitektur OS, buat integrasi agar SOS p2p bisa dipicu dari notifikasi layar kunci tanpa harus memasukkan PIN.
*   **Baterai Kritis (<15%):** UI secara otomatis mematikan semua elemen grafis tersisa, meredupkan bagian yang tidak penting, dan hanya menyisakan teks status murni hitam-putih untuk memperpanjang daya (Ultra Power Saving Mode UI).