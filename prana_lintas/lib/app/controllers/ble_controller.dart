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
import 'sos_controller.dart';

class BleController extends GetxController {
  final SosController _sosController = Get.find<SosController>();
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static const String _serviceUuid = "88c6cfa9-a0a4-4cc4-850d-d04b6bdf69a2";
  static const String _characteristicUuid = "f33dbbd2-55be-4357-9d7a-cfb3d8f8a149";

  final RxBool isAdvertising = false.obs;
  final RxBool isScanning = false.obs;
  final RxString bleError = ''.obs;
  final RxBool hasBlePermission = false.obs;

  // Anti-duplikasi cache
  final RxList<SosPayload> detectedSosPayloads = <SosPayload>[].obs;
  final Set<String> _processedSosIds = {};

  StreamSubscription? _scanSubscription;
  Worker? _sosStateWorker;
  Worker? _modeWorker;

  @override
  void onInit() {
    super.onInit();
    _initNotifications();
    _checkPermissionsProactively();
    _listenToSosState();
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
        // Matikan advertiser jika ada
        _stopAdvertising();
        _startScanning();
      } else {
        _stopScanning();
        if (_sosController.isSosActive) {
          _startAdvertising();
        }
      }
    });

    // Inisialisasi awal scanner jika mode default = relay
    if (_sosController.isRelayMode) {
      _startScanning();
    }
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

  Future<void> _startAdvertising() async {
    if (!await requestBlePermissions()) return;
    
    try {
      isAdvertising.value = true;
      bleError.value = '';

      final payload = _sosController.activeSosPayload.value;
      if (payload == null) return;

      final payloadBytes = utf8.encode(payload.toJsonString());

      await bp.BlePeripheral.initialize();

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
              value: Uint8List.fromList(payloadBytes),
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
    if (!await requestBlePermissions()) return;

    try {
      isScanning.value = true;
      bleError.value = '';

      // Set options for Android
      await FlutterBluePlus.adapterState.where((val) => val == BluetoothAdapterState.on).first;

      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult r in results) {
          final advName = r.advertisementData.advName;
          final platformName = r.device.platformName;
          final serviceUuids = r.advertisementData.serviceUuids.map((e) => e.toString().toLowerCase()).toList();

          // Deteksi via Service UUID atau Local Name PranaSOS
          if (serviceUuids.contains(_serviceUuid.toLowerCase()) ||
              advName == "PranaSOS" ||
              platformName == "PranaSOS") {
            _connectAndReadPayload(r.device);
          }
        }
      });

      // Mulai scan (tanpa hardware filter agar compatible dengan semua chipset HP Android)
      await FlutterBluePlus.startScan(
        continuousUpdates: true,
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

  Future<void> _connectAndReadPayload(BluetoothDevice device) async {
    try {
      // Cegah multi-koneksi jika sudah connected
      if (device.isConnected) return;
      
      await device.connect(timeout: const Duration(seconds: 5));
      List<BluetoothService> services = await device.discoverServices();
      
      for (BluetoothService service in services) {
        if (service.uuid.toString() == _serviceUuid) {
          for (BluetoothCharacteristic characteristic in service.characteristics) {
            if (characteristic.uuid.toString() == _characteristicUuid) {
              // Baca payload
              List<int> value = await characteristic.read();
              if (value.isNotEmpty) {
                String jsonString = utf8.decode(value);
                _processReceivedPayload(jsonString);
              }
            }
          }
        }
      }
    } catch (e) {
      // ignore: avoid_print
      print("Gagal membaca payload dari perangkat: $e");
    } finally {
      // Putus koneksi agar device bisa di-scan lagi jika perlu, atau hemat baterai
      await device.disconnect();
    }
  }

  void _processReceivedPayload(String jsonString) {
    try {
      SosPayload payload = SosPayload.fromJsonString(jsonString);
      
      // 1. Anti-duplikasi: Cek apakah sos_id sudah pernah diproses di session ini
      if (_processedSosIds.contains(payload.sosId)) {
        return;
      }
      _processedSosIds.add(payload.sosId);
      
      // 2. Simpan ke daftar reaktif untuk ditampilkan di UI
      detectedSosPayloads.insert(0, payload);

      // 3. Tampilkan Notifikasi Lokal
      _showNotification(payload);

      // 4. (Sprint 3) Auto-POST ke REST API akan di-handle di sini nanti via ApiProvider

    } catch (e) {
      // ignore: avoid_print
      print("Invalid SOS payload format: $e");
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
