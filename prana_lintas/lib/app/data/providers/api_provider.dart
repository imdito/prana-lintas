import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sos_payload_model.dart';

class ApiProvider {
  static const String _baseUrlKey = 'prana_lintas_backend_url';
  // Default URL untuk testing di jaringan lokal / ngrok
  static const String defaultBaseUrl = 'http://192.168.1.5:3000/api/v1';

  /// Mendapatkan Base URL dari SharedPreferences atau default
  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
  }

  /// Menyimpan Base URL kustom untuk kemudahan field test
  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url.trim());
  }

  /// Mengirim SOS Payload dari HP Relay ke Express.js Backend
  ///
  /// Returning true jika sukses (201 Created) atau duplikat (409 Conflict)
  Future<bool> postSosPayload(
    SosPayload payload, {
    int? rssi,
    String? relayDeviceId,
    GpsData? relayGps,
    int maxRetries = 3,
  }) async {
    final baseUrl = await getBaseUrl();
    final endpoint = Uri.parse('$baseUrl/sos');

    final body = jsonEncode({
      'original_payload': payload.toJson(),
      'relay_device_id': relayDeviceId,
      'relay_timestamp_unix': (DateTime.now().millisecondsSinceEpoch / 1000).floor(),
      'relay_gps': relayGps != null
          ? {
              'latitude': relayGps.latitude,
              'longitude': relayGps.longitude,
            }
          : null,
      'ble_signal_strength_dbm': rssi,
    });

    int attempts = 0;
    while (attempts < maxRetries) {
      attempts++;
      try {
        final response = await http
            .post(
              endpoint,
              headers: {'Content-Type': 'application/json'},
              body: body,
            )
            .timeout(const Duration(seconds: 8));

        if (response.statusCode == 201 || response.statusCode == 409) {
          // 201 = Successfully created
          // 409 = Duplicate SOS ID (already present on server, which counts as successfully received!)
          return true;
        } else {
          // Server error / validation error
          // ignore: avoid_print
          print('[ApiProvider] Response Error (${response.statusCode}): ${response.body}');
        }
      } catch (e) {
        // ignore: avoid_print
        print('[ApiProvider] Attempt $attempts/$maxRetries failed: $e');
        if (attempts >= maxRetries) {
          rethrow;
        }
        await Future.delayed(Duration(seconds: attempts * 2));
      }
    }
    return false;
  }

  /// Cek koneksi backend (/health)
  Future<bool> checkHealth() async {
    try {
      final baseUrl = await getBaseUrl();
      // base url misal http://192.168.1.5:3000/api/v1 -> health di http://192.168.1.5:3000/health
      final rootUrl = baseUrl.replaceAll('/api/v1', '');
      final healthUri = Uri.parse('$rootUrl/health');
      final res = await http.get(healthUri).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
