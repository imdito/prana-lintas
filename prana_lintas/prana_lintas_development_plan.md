# 📋 Dokumen Perencanaan Pengembangan — Prana Lintas
### MVP / Core Proof of Concept (Target: 50% Proyek)
**Versi:** 1.0 | **Tanggal:** 13 Agustus 2026 | **Tim:** Solo Dev / Small Team

---

## 🎯 Ringkasan Eksekutif

**Prana Lintas** adalah sistem komunikasi darurat berbasis Offline P2P Mesh Network untuk daerah rawan bencana Yogyakarta. Fase MVP ini membuktikan konsep inti: *sebuah HP tanpa internet dapat menyebarkan sinyal SOS via BLE, ditangkap oleh HP relay yang memiliki internet, lalu diteruskan ke server*.

| Atribut | Detail |
|---|---|
| **Tech Stack Mobile** | Flutter 3.x + GetX (CLI/Terminal-based) |
| **Tech Stack Backend** | Node.js 20 LTS + Express.js 4.x |
| **Database MVP** | SQLite (via better-sqlite3) — ringan, zero-config |
| **Protokol P2P** | Bluetooth Low Energy (BLE) — 1 Hop |
| **Durasi Total** | 3 Sprint × 2 Minggu = **6 Minggu** |
| **Target Selesai** | End of Sprint 3 |

---

## 🏗️ Arsitektur Sistem MVP (1-Hop)

```
┌─────────────────────────────────────────────────────────────────┐
│                     ARSITEKTUR PRANA LINTAS MVP                  │
│                                                                   │
│  ┌──────────────┐   BLE Advertise    ┌──────────────────────┐   │
│  │   HP A       │ ──────────────────▶│   HP B               │   │
│  │  (Korban)    │   SOSPayload JSON  │  (Relay/Gateway)     │   │
│  │  NO INTERNET │                    │  HAS INTERNET        │   │
│  │              │                    │                      │   │
│  │  • GPS Local │                    │  • BLE Scanner       │   │
│  │  • BLE Adv.  │                    │  • HTTP POST Client  │   │
│  └──────────────┘                    └──────────┬───────────┘   │
│                                                  │               │
│                                                  │ REST API POST │
│                                                  ▼               │
│                                     ┌────────────────────────┐  │
│                                     │   Prana Lintas Backend │  │
│                                     │   (Express.js + SQLite) │  │
│                                     │                         │  │
│                                     │   POST /api/sos         │  │
│                                     │   GET  /api/sos         │  │
│                                     └────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 📦 Arsitektur Data — Spesifikasi JSON Payload

### 1. BLE Payload (HP A → HP B via BLE Advertisement / GATT)

> [!IMPORTANT]
> BLE Advertisement packet terbatas **31 bytes**. Gunakan **GATT Characteristic** untuk payload penuh. Payload di bawah dikirim via GATT Read/Notify.

```json
{
  "sos_id": "PL-20260813-A7F3",
  "version": 1,
  "sender_device_id": "ANDROID-UUID-XXXX-XXXX",
  "timestamp_unix": 1755086400,
  "gps": {
    "latitude": -7.797068,
    "longitude": 110.370529,
    "accuracy_meters": 12.5,
    "altitude_meters": 114.0
  },
  "sos": {
    "status": "ACTIVE",
    "message_code": "SOS_GENERIC",
    "hop_count": 0,
    "battery_level": 42
  }
}
```

**Penjelasan Field:**

| Field | Tipe | Keterangan |
|---|---|---|
| `sos_id` | String | UUID unik per kejadian, format `PL-{date}-{random4}` |
| `version` | Int | Versi schema payload (untuk backward-compat) |
| `sender_device_id` | String | Identitas permanen HP pengirim |
| `timestamp_unix` | Int | Unix epoch saat SOS dibuat (GPS time atau device clock) |
| `gps.latitude` | Double | Koordinat lintang |
| `gps.longitude` | Double | Koordinat bujur |
| `gps.accuracy_meters` | Double | Akurasi GPS dalam meter |
| `sos.status` | Enum | `ACTIVE` \| `RESOLVED` \| `EXPIRED` |
| `sos.message_code` | Enum | `SOS_GENERIC`, `SOS_INJURED`, `SOS_TRAPPED`, `SOS_FLOOD` |
| `sos.hop_count` | Int | Jumlah relay yang dilalui (MVP: selalu 0) |
| `sos.battery_level` | Int | Level baterai HP A saat kirim (0–100) |

---

### 2. REST API Payload (HP B → Backend via HTTP POST)

**Endpoint:** `POST /api/v1/sos`

**Request Body:**
```json
{
  "relay_device_id": "ANDROID-UUID-YYYY-YYYY",
  "relay_timestamp_unix": 1755086415,
  "relay_gps": {
    "latitude": -7.801234,
    "longitude": 110.365432
  },
  "ble_signal_strength_dbm": -72,
  "original_payload": {
    "sos_id": "PL-20260813-A7F3",
    "version": 1,
    "sender_device_id": "ANDROID-UUID-XXXX-XXXX",
    "timestamp_unix": 1755086400,
    "gps": {
      "latitude": -7.797068,
      "longitude": 110.370529,
      "accuracy_meters": 12.5,
      "altitude_meters": 114.0
    },
    "sos": {
      "status": "ACTIVE",
      "message_code": "SOS_GENERIC",
      "hop_count": 0,
      "battery_level": 42
    }
  }
}
```

**Response Body (Success 201):**
```json
{
  "success": true,
  "message": "SOS payload received and stored.",
  "data": {
    "sos_id": "PL-20260813-A7F3",
    "db_record_id": 1,
    "received_at_server": "2026-08-13T12:40:15Z"
  }
}
```

**Response Body (Error 409 - Duplicate):**
```json
{
  "success": false,
  "error": "DUPLICATE_SOS_ID",
  "message": "SOS ID already exists in database."
}
```

---

## 🗂️ Struktur Folder Proyek

### Flutter (GetX CLI)
```
prana_lintas_mobile/
├── lib/
│   ├── app/
│   │   ├── bindings/
│   │   │   ├── home_binding.dart
│   │   │   └── sos_binding.dart
│   │   ├── controllers/
│   │   │   ├── sos_controller.dart       ← Orkestrasi utama
│   │   │   ├── gps_controller.dart       ← Modul GPS
│   │   │   └── ble_controller.dart       ← Modul BLE (Advertiser + Scanner)
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   └── sos_payload_model.dart
│   │   │   └── providers/
│   │   │       └── api_provider.dart      ← HTTP Client ke Backend
│   │   ├── modules/
│   │   │   ├── home/
│   │   │   │   └── home_view.dart
│   │   │   └── sos/
│   │   │       └── sos_view.dart          ← Halaman SOS utama
│   │   ├── routes/
│   │   │   ├── app_pages.dart
│   │   │   └── app_routes.dart
│   │   └── utils/
│   │       └── sos_id_generator.dart
│   └── main.dart
├── pubspec.yaml
└── android/
    └── app/src/main/AndroidManifest.xml   ← Permissions BLE + GPS
```

### Backend (Express.js)
```
prana_lintas_backend/
├── src/
│   ├── routes/
│   │   └── sos.routes.js
│   ├── controllers/
│   │   └── sos.controller.js
│   ├── services/
│   │   └── sos.service.js
│   ├── models/
│   │   └── db.js                          ← SQLite init & schema
│   ├── middleware/
│   │   ├── validator.js                   ← Joi/Zod validation
│   │   └── rateLimiter.js
│   └── app.js
├── database/
│   └── prana_lintas.db                    ← SQLite file (gitignored)
├── .env
├── package.json
└── server.js
```

---

## 🚀 SPRINT PLAN

---

## Sprint 1 — "Fondasi & GPS" (Minggu 1–2)

### 🎯 Sprint Goal
> *"Tim dapat menjalankan aplikasi Flutter berarsitektur GetX yang bersih, menampilkan halaman SOS dengan UI ramah lansia, dan berhasil membaca koordinat GPS real-time dari perangkat tanpa koneksi internet."*

### Sprint Duration
- **Start:** Day 1 | **End:** Day 14
- **Velocity Target:** ~18 Story Points

---

### 📌 Product Backlog — Sprint 1

#### 🟦 FRONTEND (Flutter / GetX)

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **F1.1** | Setup project & arsitektur GetX | • `get create project` via CLI<br>• Install dependencies: `get`, `geolocator`, `permission_handler`, `flutter_blue_plus`, `uuid`, `http`<br>• Buat struktur folder sesuai template di atas<br>• Setup `main.dart` dengan `GetMaterialApp` | 3 SP | 🔴 Critical |
| **F1.2** | Halaman Splash & Home | • Buat `HomeView` minimalis<br>• Logo Prana Lintas + tagline<br>• Tombol navigasi ke halaman SOS<br>• Animasi fade-in sederhana | 2 SP | 🔴 Critical |
| **F1.3** | Halaman SOS — UI Ramah Lansia | • Tombol SOS merah besar (min 120×120px, accessible touch target)<br>• Font size minimal 18sp untuk semua teks<br>• High-contrast mode (WCAG AA)<br>• Status indicator: "Siap" / "Mengirim..." / "Terkirim!"<br>• Tampilkan koordinat GPS secara real-time<br>• Haptic feedback saat tekan tombol SOS | 5 SP | 🔴 Critical |
| **F1.4** | Model Data `SosPayload` | • Buat `sos_payload_model.dart` dengan `fromJson`/`toJson`<br>• Buat `SosIdGenerator` utility<br>• Unit test model serialisasi | 2 SP | 🟡 High |
| **F1.5** | Modul GPS (`GpsController`) | • Request permission GPS dengan dialog penjelasan<br>• Stream koordinat real-time via `geolocator`<br>• Handle GPS unavailable / permission denied gracefully<br>• Cache koordinat terakhir di GetX reactive state<br>• Tampilkan akurasi & status GPS di UI | 5 SP | 🔴 Critical |
| **F1.6** | Routing & GetX Bindings | • Setup `AppRoutes` dan `AppPages`<br>• Buat `HomeBinding` dan `SosBinding`<br>• Pastikan dependency injection benar | 1 SP | 🟡 High |

**Total Sprint 1 Frontend: 18 SP**

#### 🟩 BACKEND (Express.js)

> [!NOTE]
> Backend Sprint 1 hanya setup fondasi. Implementasi API aktif di Sprint 2.

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **B1.1** | Setup project Node.js | • `npm init`, install `express`, `better-sqlite3`, `dotenv`, `cors`, `helmet`, `joi`<br>• Setup `nodemon` + `morgan` untuk dev<br>• Buat struktur folder<br>• Setup `.env` (`PORT`, `DB_PATH`) | 2 SP | 🔴 Critical |
| **B1.2** | Inisialisasi Database SQLite | • Buat `db.js` — koneksi SQLite<br>• Buat tabel `sos_events` dengan schema:<br>`id, sos_id (UNIQUE), sender_device_id, timestamp_unix, latitude, longitude, accuracy_meters, sos_status, message_code, hop_count, battery_level, relay_device_id, relay_timestamp_unix, relay_latitude, relay_longitude, ble_rssi, raw_payload_json, created_at`<br>• Jalankan migration otomatis saat startup | 3 SP | 🔴 Critical |
| **B1.3** | Health Check Endpoint | • `GET /health` — return `{ status: "ok", timestamp, db_status }` | 1 SP | 🟡 High |

**Total Sprint 1 Backend: 6 SP**

---

### ✅ Sprint 1 — Definition of Done

- [ ] `flutter run` berhasil tanpa error di emulator/device
- [ ] Halaman SOS dapat menerima touch input tombol merah besar
- [ ] Koordinat GPS (`lat`, `lon`) terbaca dan ditampilkan di UI dalam ≤ 10 detik
- [ ] GPS terus diperbarui saat device berpindah (live stream)
- [ ] Semua text di UI berukuran ≥ 18sp
- [ ] `GET /health` backend mengembalikan `200 OK` dengan `db_status: "connected"`
- [ ] Tabel `sos_events` berhasil dibuat di SQLite
- [ ] Code review + commit ke Git dengan pesan konvensional

---

## Sprint 2 — "BLE P2P & API Core" (Minggu 3–4)

### 🎯 Sprint Goal
> *"HP A dapat memancarkan BLE Advertisement berisi payload SOS. HP B dapat mendeteksi dan membaca payload tersebut. Backend menyediakan endpoint REST API yang menerima, memvalidasi, dan menyimpan payload ke database."*

### Sprint Duration
- **Start:** Day 15 | **End:** Day 28
- **Velocity Target:** ~22 Story Points

---

### 📌 Product Backlog — Sprint 2

#### 🟦 FRONTEND (Flutter / GetX)

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **F2.1** | Mode Selector: Korban vs Relay | • Toggle di UI atau auto-detect (jika ada internet = Relay Mode)<br>• `SosController` manage current mode<br>• UI indicator mode aktif | 3 SP | 🔴 Critical |
| **F2.2** | BLE Advertiser (`BleController` — Mode HP A) | • Request permission `BLUETOOTH_ADVERTISE`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`<br>• Saat tombol SOS ditekan: generate `SosPayload`, serialize ke JSON<br>• Mulai BLE GATT Server: advertise service UUID custom (`PRANA-SOS-UUID`)<br>• Set GATT Characteristic dengan value = payload JSON bytes<br>• Loop advertise setiap 5 detik (configurable)<br>• Indikator visual "📡 Sedang Memancarkan SOS..." | 8 SP | 🔴 Critical |
| **F2.3** | BLE Scanner (`BleController` — Mode HP B) | • Auto-scan perangkat BLE dengan filter Service UUID Prana Lintas<br>• Saat ditemukan: koneksi GATT, read Characteristic<br>• Parse JSON bytes → `SosPayload` model<br>• Simpan ke list `detectedSosPayloads` (GetX reactive)<br>• Tampilkan list sinyal SOS yang tertangkap di UI | 6 SP | 🔴 Critical |
| **F2.4** | Notifikasi Lokal saat SOS Terdeteksi | • Trigger `flutter_local_notifications` saat HP B mendeteksi SOS baru<br>• Notifikasi: "⚠️ Sinyal SOS terdeteksi dari sekitar Anda!" | 2 SP | 🟡 High |
| **F2.5** | Anti-duplikasi BLE | • Cache list `sos_id` yang sudah diterima di session<br>• Jangan proses ulang payload dengan `sos_id` yang sama | 2 SP | 🟡 High |

**Total Sprint 2 Frontend: 21 SP**

#### 🟩 BACKEND (Express.js)

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **B2.1** | Endpoint `POST /api/v1/sos` | • Validasi body request dengan Joi schema<br>• Cek duplikasi `sos_id` di database<br>• Insert ke tabel `sos_events`<br>• Return `201 Created` dengan `sos_id` dan `db_record_id`<br>• Return `409 Conflict` jika `sos_id` duplikat | 5 SP | 🔴 Critical |
| **B2.2** | Endpoint `GET /api/v1/sos` | • List semua SOS events (pagination: `?page=1&limit=20`)<br>• Filter by `status` dan `date`<br>• Return array sorted by `created_at DESC` | 3 SP | 🟡 High |
| **B2.3** | Endpoint `GET /api/v1/sos/:sos_id` | • Ambil detail satu SOS event berdasarkan `sos_id` | 1 SP | 🟢 Medium |
| **B2.4** | Middleware Validasi & Error Handler | • Joi validation middleware<br>• Global error handler (`404`, `500`, `400`)<br>• Request logging dengan Morgan | 2 SP | 🟡 High |
| **B2.5** | Rate Limiter | • `express-rate-limit`: max 10 request/menit per IP untuk endpoint POST<br>• Mencegah spam dari relay device | 1 SP | 🟢 Medium |

**Total Sprint 2 Backend: 12 SP**

---

### ✅ Sprint 2 — Definition of Done

- [ ] **Test BLE Advertiser:** Saat tombol SOS ditekan di HP A, BLE GATT Service aktif dan terlihat di BLE scanner tools (e.g., nRF Connect)
- [ ] **Test BLE Scanner:** HP B (mode relay) berhasil menemukan HP A, membaca payload JSON, dan parse menjadi model `SosPayload` yang valid
- [ ] **Test Anti-duplikasi BLE:** HP B tidak memproses ulang `sos_id` yang sama dalam 1 sesi
- [ ] **Test REST API:** `POST /api/v1/sos` dengan payload valid mengembalikan `201` dan data tersimpan di SQLite
- [ ] **Test Duplikasi API:** `POST` dengan `sos_id` yang sama dua kali mengembalikan `409`
- [ ] **Test GET:** `GET /api/v1/sos` mengembalikan list dengan data yang baru dimasukkan
- [ ] Notifikasi muncul di HP B saat SOS terdeteksi via BLE
- [ ] Semua endpoint backend tercover minimal dengan manual test (Postman/cURL)

---

## Sprint 3 — "Gateway Transisi & Integrasi End-to-End" (Minggu 5–6)

### 🎯 Sprint Goal
> *"Proof of Concept LENGKAP: HP A (tanpa internet) menekan SOS → BLE payload diterima HP B → HP B otomatis mengirim ke backend via HTTP → Data tersimpan di database dan terkonfirmasi. Seluruh alur berhasil diuji dengan 2 device fisik."*

### Sprint Duration
- **Start:** Day 29 | **End:** Day 42
- **Velocity Target:** ~20 Story Points

---

### 📌 Product Backlog — Sprint 3

#### 🟦 FRONTEND (Flutter / GetX)

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **F3.1** | Modul Gateway Transisi (`ApiProvider`) | • Implementasi `ApiProvider` dengan `http` package<br>• Method `postSosPayload(RelayPayload payload)` → `POST /api/v1/sos`<br>• Integrasi ke `SosController`: setelah BLE terima payload, auto-POST ke backend<br>• Handle error: no internet, server error, timeout (retry 3x dengan exponential backoff) | 6 SP | 🔴 Critical |
| **F3.2** | Cek Konektivitas Internet | • Gunakan `connectivity_plus` package<br>• Sebelum POST ke API, cek apakah ada koneksi internet<br>• Jika tidak ada: queue payload di memori, retry saat koneksi tersedia<br>• Tampilkan status koneksi di UI | 4 SP | 🔴 Critical |
| **F3.3** | Status Tracking UI (HP B) | • List "SOS Tertangkap" dengan status: `Mendeteksi` → `Mengirim ke Server` → `✅ Terkirim`<br>• Timestamp kapan sinyal diterima dan kapan terkirim ke server<br>• Tampilkan kekuatan sinyal BLE (RSSI) | 3 SP | 🟡 High |
| **F3.4** | Persistent Device ID | • Generate dan simpan `device_id` unik ke `SharedPreferences` saat pertama install<br>• Gunakan UUID v4, prefix `PL-` | 1 SP | 🟡 High |
| **F3.5** | Polish UI & Aksesibilitas | • Tambah `Semantics` widget untuk screen reader<br>• Test dengan TalkBack di Android<br>• Pastikan touch target semua elemen interaktif ≥ 48×48dp<br>• Loading state indicator saat mengirim ke server | 2 SP | 🟢 Medium |

**Total Sprint 3 Frontend: 16 SP**

#### 🟩 BACKEND (Express.js)

| ID | User Story | Tasks Teknis | Story Points | Priority |
|---|---|---|---|---|
| **B3.1** | Deploy Backend ke Localhost/Ngrok untuk Field Test | • Setup `ngrok` atau jalankan di laptop dengan IP lokal<br>• Update `BACKEND_URL` di `.env` Flutter untuk field test<br>• Pastikan backend accessible dari perangkat mobile di jaringan yang sama | 2 SP | 🔴 Critical |
| **B3.2** | Logging & Monitoring Sederhana | • Log setiap request masuk dengan detail: timestamp, IP relay, `sos_id`, processing time<br>• Log error ke file (`winston` atau `console` dengan timestamp) | 2 SP | 🟡 High |
| **B3.3** | Endpoint Stats (untuk monitoring Field Test) | • `GET /api/v1/stats` → return: `{ total_sos, active_sos, last_received_at, uptime_seconds }` | 1 SP | 🟢 Medium |

**Total Sprint 3 Backend: 5 SP**

---

### ✅ Sprint 3 — Definition of Done

- [ ] **E2E Test 1 (Happy Path):** HP A (Airplane Mode ON) tekan SOS → HP B (internet ON) mendeteksi BLE → HP B auto-POST ke backend → Database SQLite berisi record baru dengan data GPS HP A yang akurat
- [ ] **E2E Test 2 (Duplikasi):** HP A tekan SOS 2x → Backend hanya menyimpan 1 record per `sos_id`
- [ ] **E2E Test 3 (No Internet Retry):** HP B tidak ada internet → payload di-queue → internet tersambung → payload terkirim otomatis
- [ ] **E2E Test 4 (RSSI):** Nilai kekuatan sinyal BLE (`rssi`) tercatat di database dan ditampilkan di UI HP B
- [ ] Status UI di HP B update real-time: `Mendeteksi` → `Mengirim` → `✅ Berhasil Dikirim`
- [ ] Semua field payload JSON di database terisi dengan benar (tidak ada `null` yang tidak diharapkan)
- [ ] Backend dapat diakses dari HP via IP lokal atau ngrok
- [ ] `GET /api/v1/stats` menunjukkan jumlah SOS yang diterima
- [ ] **Test Aksesibilitas:** TalkBack dapat membaca tombol SOS dan statusnya

---

## 📊 Ringkasan Timeline & Kapasitas

```
TIMELINE 6 MINGGU
═══════════════════════════════════════════════════════════════
Week 1-2  │ SPRINT 1: Fondasi + GPS
          │ ████████████████████████ (24 SP total)
          │ Flutter: Setup + UI SOS + GPS Module
          │ Backend: Setup + SQLite Init
───────────────────────────────────────────────────────────────
Week 3-4  │ SPRINT 2: BLE P2P + API Core
          │ ████████████████████████████████ (33 SP total)
          │ Flutter: BLE Advertiser + Scanner + Notifikasi
          │ Backend: POST/GET Endpoints + Validation
───────────────────────────────────────────────────────────────
Week 5-6  │ SPRINT 3: Gateway + E2E Integration
          │ ████████████████████████ (21 SP total)
          │ Flutter: HTTP Gateway + Connectivity + Polish
          │ Backend: Deploy + Logging + Stats
═══════════════════════════════════════════════════════════════
TOTAL MVP │ 78 Story Points | 3 Sprint | 6 Minggu
          │ 50% Proyek Selesai ✅
```

---

## 🔑 Dependensi & Library

### Flutter `pubspec.yaml`
```yaml
dependencies:
  flutter:
    sdk: flutter
  get: ^4.6.6                    # State management & routing
  geolocator: ^11.0.0           # GPS location
  permission_handler: ^11.3.0   # Runtime permissions
  flutter_blue_plus: ^1.31.0    # BLE Advertiser + Scanner
  http: ^1.2.0                  # REST API client
  connectivity_plus: ^6.0.3     # Cek status internet
  uuid: ^4.4.0                  # Generate UUID
  shared_preferences: ^2.2.3    # Simpan device_id
  flutter_local_notifications: ^17.0.0  # Notif saat SOS terdeteksi
  intl: ^0.19.0                 # Format tanggal/waktu

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

### Backend `package.json`
```json
{
  "dependencies": {
    "express": "^4.19.2",
    "better-sqlite3": "^9.6.0",
    "dotenv": "^16.4.5",
    "cors": "^2.8.5",
    "helmet": "^7.1.0",
    "joi": "^17.13.0",
    "express-rate-limit": "^7.3.0",
    "morgan": "^1.10.0",
    "uuid": "^10.0.0"
  },
  "devDependencies": {
    "nodemon": "^3.1.0"
  }
}
```

---

## ⚠️ Risiko & Mitigasi

| Risiko | Probabilitas | Dampak | Mitigasi |
|---|---|---|---|
| BLE Advertiser tidak bisa berjalan di background Android | 🟡 Medium | 🔴 High | Gunakan Foreground Service + `flutter_foreground_task`; mulai implementasi di Sprint 2 |
| Izin BLE Android 12+ sangat ketat | 🟡 Medium | 🔴 High | Test di Android 12+ sejak Sprint 1; handle `BLUETOOTH_ADVERTISE` permission |
| GPS tidak akurat di dalam gedung | 🟡 Medium | 🟡 Medium | Tampilkan akurasi GPS, terima hingga 50m; cache koordinat terakhir |
| BLE range terbatas (10-30m indoor) | 🟡 Medium | 🟡 Medium | In scope MVP; Multi-hop akan solve ini di fase 50-100% |
| SQLite concurrent write di scale tinggi | 🟢 Low | 🟢 Low | MVP: single writer; migrasi ke PostgreSQL di fase selanjutnya |

---

## 🏁 Master Definition of Done — MVP 50% Selesai

> [!IMPORTANT]
> **Semua kriteria berikut HARUS terpenuhi** sebelum MVP dinyatakan selesai dan siap Field Test 2-device.

### Kriteria Fungsional
- [ ] **[MVP-F1]** Aplikasi berjalan di Android fisik (min. Android 10, API 29)
- [ ] **[MVP-F2]** GPS membaca koordinat real dalam ≤ 10 detik, tanpa internet
- [ ] **[MVP-F3]** HP A memancarkan BLE GATT dengan payload SOS valid
- [ ] **[MVP-F4]** HP B mendeteksi HP A dalam jarak 0-15 meter outdoor
- [ ] **[MVP-F5]** HP B membaca payload BLE dan mem-parse ke model `SosPayload`
- [ ] **[MVP-F6]** HP B (ada internet) otomatis POST payload ke backend
- [ ] **[MVP-F7]** Backend menyimpan record dengan semua field GPS HP A yang akurat
- [ ] **[MVP-F8]** Duplikasi SOS (sos_id sama) hanya disimpan sekali di database

### Kriteria Non-Fungsional
- [ ] **[MVP-NF1]** UI lolos basic aksesibilitas: font ≥ 18sp, touch target ≥ 48dp, high contrast
- [ ] **[MVP-NF2]** Tombol SOS memberi haptic feedback
- [ ] **[MVP-NF3]** Aplikasi tidak crash dalam skenario GPS denied / Bluetooth off
- [ ] **[MVP-NF4]** Backend response time untuk `POST /api/v1/sos` < 500ms
- [ ] **[MVP-NF5]** BLE Advertiser berjalan sebagai Foreground Service (tidak di-kill Android)

### Kriteria Pengujian Lapangan (Field Test 2 Device)
- [ ] **[MVP-T1]** Skenario dijalankan dengan 2 device fisik berbeda (bukan emulator)
- [ ] **[MVP-T2]** E2E test berhasil 3x berturut-turut tanpa error
- [ ] **[MVP-T3]** Data di database `sos_events` sesuai dengan koordinat GPS yang dikirim
- [ ] **[MVP-T4]** Waktu end-to-end (tekan SOS → data masuk DB) < 30 detik
- [ ] **[MVP-T5]** Skenario retry berhasil: HP B queue payload lalu kirim saat internet tersedia

---

## 📝 Catatan Teknis Penting

### Tentang BLE Advertising di Android
```
Android 8+: BLE Advertising memerlukan Foreground Service untuk tetap aktif.
Solusi: Buat ForegroundService di Android native (via MethodChannel) atau
gunakan package flutter_foreground_task.

Android 12+ (API 31): Permissions baru yang wajib:
• BLUETOOTH_SCAN
• BLUETOOTH_ADVERTISE  
• BLUETOOTH_CONNECT
Semua harus di-request di runtime.
```

### Tentang BLE GATT vs Advertisement Data
```
Option A — BLE Advertisement Data (max 31 bytes):
  ✗ Terlalu kecil untuk full JSON payload
  ✓ Tidak perlu koneksi (broadcast)
  Gunakan untuk: beacon sinyal awal saja

Option B — GATT Server + Characteristic (RECOMMENDED untuk MVP):
  ✓ Payload besar (20 bytes per MTU, bisa chunk)
  ✓ Reliable transfer
  ✗ Perlu koneksi GATT (2-5 detik)
  Gunakan untuk: transfer full JSON payload

STRATEGI MVP: HP A advertise dengan Service UUID khusus (tanpa data).
HP B scan, filter by UUID, lalu koneksi GATT dan baca Characteristic.
```

### Tentang SQLite Schema
```sql
CREATE TABLE IF NOT EXISTS sos_events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sos_id TEXT UNIQUE NOT NULL,
  sender_device_id TEXT NOT NULL,
  timestamp_unix INTEGER NOT NULL,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  accuracy_meters REAL,
  altitude_meters REAL,
  sos_status TEXT DEFAULT 'ACTIVE',
  message_code TEXT DEFAULT 'SOS_GENERIC',
  hop_count INTEGER DEFAULT 0,
  battery_level INTEGER,
  relay_device_id TEXT,
  relay_timestamp_unix INTEGER,
  relay_latitude REAL,
  relay_longitude REAL,
  ble_rssi INTEGER,
  raw_payload_json TEXT,
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_sos_id ON sos_events(sos_id);
CREATE INDEX IF NOT EXISTS idx_created_at ON sos_events(created_at);
```

---

*Dokumen ini adalah living document. Update setelah setiap Sprint Review.*
*Dibuat: 13 Agustus 2026 | Proyek: Prana Lintas | Versi MVP 1.0*
