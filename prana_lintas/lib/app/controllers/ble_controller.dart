import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:ble_peripheral/ble_peripheral.dart' as bp;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../data/models/sos_payload_model.dart';
import '../data/models/relay_sos_item_model.dart';
import '../data/providers/api_provider.dart';
import '../data/services/connectivity_service.dart';
import '../data/services/device_info_service.dart';
import 'sos_controller.dart';

class BleController extends GetxController {
  final SosController _sosController = Get.find<SosController>();
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  final ApiProvider _apiProvider = ApiProvider();
  late final ConnectivityService _connectivityService;

  static const String _serviceUuid = "88c6cfa9-a0a4-4cc4-850d-d04b6bdf69a2";
  static const String _characteristicUuid = "f33dbbd2-55be-4357-9d7a-cfb3d8f8a149";

  final RxBool isAdvertising = false.obs;
  final RxBool isScanning = false.obs;
  final RxString bleError = ''.obs;
  final RxBool hasBlePermission = false.obs;
  final RxString relayDeviceId = ''.obs;

  // Anti-duplikasi cache & daftar RelaySosItem untuk UI & Auto-POST
  final RxList<SosPayload> detectedSosPayloads = <SosPayload>[].obs;
  final RxList<RelaySosItem> detectedRelayItems = <RelaySosItem>[].obs;
  final Set<String> _processedSosIds = {};

  StreamSubscription? _scanSubscription;
  Worker? _sosStateWorker;
  Worker? _modeWorker;

  @override
  void onInit() {
    super.onInit();
    _initServices();
    _initNotifications();
    _checkPermissionsProactively();
    _listenToSosState();
  }

  Future<void> _initServices() async {
    if (Get.isRegistered<ConnectivityService>()) {
      _connectivityService = Get.find<ConnectivityService>();
    } else {
      _connectivityService = Get.put(ConnectivityService());
    }

    // Daftarkan callback saat koneksi internet kembali aktif untuk flush queue
    _connectivityService.onConnectionRestored = () {
      flushQueuedPayloads();
    };

    relayDeviceId.value = await DeviceInfoService.getDeviceId();
  }

  Future<void> _checkPermissionsProactively() async {
    bool granted = await requestBlePermissions();
    if (granted && _sosController.isRelayMode) {
      _startScanning();
    }
  }

  @override
  void onClose() {
    _stopAdvertising();
    _stopScanning();
    _sosStateWorker?.dispose();
    _modeWorker?.dispose();
    super.onClose();
  }

  Future<void> _initNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);
  }

  void _listenToSosState() {
    // Dengarkan perubahan state SOS untuk menyalakan/mematikan Advertiser
    _sosStateWorker = ever(_sosController.sosState, (SosState state) {
      if (_sosController.isVictimMode) {
        if (state == SosState.broadcasting) {
          _startAdvertising();
        } else {
          _stopAdvertising();
        }
      }
    });

    // Dengarkan mode perangkat untuk menyalakan/mematikan Scanner
    _modeWorker = ever(_sosController.deviceMode, (DeviceMode mode) {
      if (mode == DeviceMode.relay) {
        _stopAdvertising();
        _startScanning();
      } else {
        _stopScanning();
        if (_sosController.isSosActive) {
          _startAdvertising();
        }
      }
    });

    // Inisialisasi awal scanner — tidak menggunakan ever() agar tidak trigger scan ganda
    // ever() sudah dipanggil di atas, mode awal ditangani oleh _checkPermissionsProactively
  }

  Future<bool> requestBlePermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ].request();

    bool allGranted = statuses.values.every((status) => status.isGranted);
    if (!allGranted) {
      bleError.value = "Izin Bluetooth atau Lokasi tidak diberikan.";
    } else {
      bleError.value = "";
    }
    hasBlePermission.value = allGranted;
    return allGranted;
  }

  // ==========================================
  // BLE ADVERTISER (KORBAN / HP A)
  // ==========================================

  // Simpan payload aktif agar bisa direspons oleh ReadRequestCallback
  Uint8List? _cachedPayloadBytes;

  Future<void> _startAdvertising() async {
    if (!await requestBlePermissions()) return;

    try {
      isAdvertising.value = true;
      bleError.value = '';

      final payload = _sosController.activeSosPayload.value;
      if (payload == null) return;

      _cachedPayloadBytes = Uint8List.fromList(utf8.encode(payload.toJsonString()));

      await bp.BlePeripheral.initialize();

      // Daftarkan callback untuk merespons ketika HP Scanner membaca characteristic
      // Tanpa ini, GATT server TIDAK pernah membalas → Scanner timeout
      bp.BlePeripheral.setReadRequestCallback(
        (String deviceId, String characteristicId, int offset, Uint8List? value) {
          if (characteristicId.toLowerCase() == _characteristicUuid.toLowerCase()) {
            return bp.ReadRequestResult(
              value: _cachedPayloadBytes ?? Uint8List(0),
              status: 0, // GATT_SUCCESS
            );
          }
          return null;
        },
      );

      await bp.BlePeripheral.addService(
        bp.BleService(
          uuid: _serviceUuid,
          primary: true,
          characteristics: [
            bp.BleCharacteristic(
              uuid: _characteristicUuid,
              properties: [
                bp.CharacteristicProperties.read.index,
                bp.CharacteristicProperties.notify.index,
              ],
              permissions: [
                bp.AttributePermissions.readable.index,
              ],
              value: _cachedPayloadBytes!,
            ),
          ],
        ),
      );

      await bp.BlePeripheral.startAdvertising(
        services: [_serviceUuid],
        localName: "PranaSOS",
      );
    } catch (e) {
      bleError.value = "Gagal memancarkan SOS: $e";
      isAdvertising.value = false;
    }
  }

  Future<void> _stopAdvertising() async {
    try {
      await bp.BlePeripheral.stopAdvertising();
      await bp.BlePeripheral.clearServices();
    } catch (_) {}
    isAdvertising.value = false;
  }

  // ==========================================
  // BLE SCANNER (RELAY / HP B)
  // ==========================================

  Future<void> _startScanning() async {
    if (isScanning.value) return; // Cegah scan ganda
    if (!await requestBlePermissions()) return;

    try {
      isScanning.value = true;
      bleError.value = '';

      // Tunggu Bluetooth adapter dalam keadaan ON
      await FlutterBluePlus.adapterState
          .where((val) => val == BluetoothAdapterState.on)
          .first
          .timeout(const Duration(seconds: 5));

      await _scanSubscription?.cancel();
      _scanSubscription = FlutterBluePlus.onScanResults.listen((results) {
        for (ScanResult r in results) {
          final advName = r.advertisementData.advName;
          final platformName = r.device.platformName;
          final serviceUuids = r.advertisementData.serviceUuids
              .map((e) => e.toString().toLowerCase())
              .toList();

          final isOurs = serviceUuids.contains(_serviceUuid.toLowerCase()) ||
              advName == "PranaSOS" ||
              platformName == "PranaSOS";

          if (isOurs) {
            _connectAndReadPayload(r.device, rssi: r.rssi);
          }
        }
      });

      // Scan tanpa hardware filter — lebih kompatibel antar chipset Android
      await FlutterBluePlus.startScan(
        continuousUpdates: true,
        androidUsesFineLocation: true,
      );
    } catch (e) {
      bleError.value = "Gagal memindai BLE: $e";
      isScanning.value = false;
    }
  }

  Future<void> _stopScanning() async {
    await FlutterBluePlus.stopScan();
    await _scanSubscription?.cancel();
    isScanning.value = false;
  }

  // Set untuk mencegah koneksi simultan ke device yang sama
  final Set<String> _connectingDevices = {};

  Future<void> _connectAndReadPayload(BluetoothDevice device, {int? rssi}) async {
    final deviceId = device.remoteId.str;
    // Cegah multi-koneksi ke device yang sama secara bersamaan
    if (_connectingDevices.contains(deviceId)) return;
    if (device.isConnected) return;
    _connectingDevices.add(deviceId);

    try {
      await device.connect(
        timeout: const Duration(seconds: 8),
        autoConnect: false,
      );
      List<BluetoothService> services = await device.discoverServices();

      for (BluetoothService service in services) {
        if (service.uuid.toString().toLowerCase() == _serviceUuid.toLowerCase()) {
          for (BluetoothCharacteristic characteristic in service.characteristics) {
            if (characteristic.uuid.toString().toLowerCase() == _characteristicUuid.toLowerCase()) {
              List<int> value = await characteristic.read();
              if (value.isNotEmpty) {
                String jsonString = utf8.decode(value);
                _processReceivedPayload(jsonString, rssi: rssi);
              }
            }
          }
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print("Gagal membaca payload dari perangkat $deviceId: $e");
    } finally {
      _connectingDevices.remove(deviceId);
      try { await device.disconnect(); } catch (_) {}
    }
  }

  void _processReceivedPayload(String jsonString, {int? rssi}) {
    try {
      SosPayload payload = SosPayload.fromJsonString(jsonString);

      // 1. Anti-duplikasi: Cek apakah sos_id sudah pernah diproses di session ini
      if (_processedSosIds.contains(payload.sosId)) {
        return;
      }
      _processedSosIds.add(payload.sosId);

      // 2. Simpan ke daftar reaktif
      detectedSosPayloads.insert(0, payload);

      final relayItem = RelaySosItem(
        payload: payload,
        rssi: rssi,
        status: RelaySendStatus.detected,
      );
      detectedRelayItems.insert(0, relayItem);

      // 3. Tampilkan Notifikasi Lokal
      _showNotification(payload);

      // 4. (Sprint 3) Auto-POST ke REST API backend atau Antre jika offline
      _forwardPayloadToBackend(relayItem);

    } catch (e) {
      // ignore: avoid_print
      print("Invalid SOS payload format: $e");
    }
  }

  /// Meneruskan payload SOS dari Relay ke Express.js Backend via ApiProvider
  Future<void> _forwardPayloadToBackend(RelaySosItem item) async {
    final isOnline = await _connectivityService.checkConnection();

    if (!isOnline) {
      item.status = RelaySendStatus.queued;
      item.errorMessage = 'Offline: Menunggu koneksi internet...';
      detectedRelayItems.refresh();
      return;
    }

    try {
      item.status = RelaySendStatus.sending;
      item.errorMessage = null;
      detectedRelayItems.refresh();

      final success = await _apiProvider.postSosPayload(
        item.payload,
        rssi: item.rssi,
        relayDeviceId: relayDeviceId.value,
        relayGps: _sosController.gps.currentGpsData,
      );

      if (success) {
        item.status = RelaySendStatus.sent;
        item.errorMessage = null;
      } else {
        item.status = RelaySendStatus.queued;
        item.errorMessage = 'Server tidak merespons. Mengantre...';
      }
    } catch (e) {
      item.status = RelaySendStatus.queued;
      item.errorMessage = 'Gagal terhubung ke server: $e';
    } finally {
      detectedRelayItems.refresh();
    }
  }

  /// Memproses ulang pengiriman semua item yang masih dalam status queued/failed (dipanggil saat online kembali)
  Future<void> flushQueuedPayloads() async {
    final queuedItems = detectedRelayItems
        .where((item) =>
            item.status == RelaySendStatus.queued ||
            item.status == RelaySendStatus.failed)
        .toList();

    for (final item in queuedItems) {
      await _forwardPayloadToBackend(item);
    }
  }

  Future<void> _showNotification(SosPayload payload) async {
    const androidDetails = AndroidNotificationDetails(
      'sos_channel',
      'Peringatan SOS',
      channelDescription: 'Notifikasi saat menerima sinyal SOS dari korban',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      color: Color(0xFFFF0000), // Red
    );
    const notifDetails = NotificationDetails(android: androidDetails);
    
    await _localNotifications.show(
      payload.sosId.hashCode, // Unique ID per SOS
      '⚠️ Sinyal SOS Terdeteksi!',
      'Lokasi korban: ${payload.gps.toDisplayString()}',
      notifDetails,
    );
  }
}
