import 'package:get/get.dart';

import '../../../controllers/gps_controller.dart';
import '../../../controllers/sos_controller.dart';
import '../../../controllers/ble_controller.dart';

/// Binding untuk module SOS — menginject semua controller yang dibutuhkan
class SosBinding extends Bindings {
  @override
  void dependencies() {
    // GPS controller sebagai permanent (dipakai di seluruh app)
    Get.lazyPut<GpsController>(() => GpsController(), fenix: true);
    // SOS controller tergantung GPS
    Get.lazyPut<SosController>(() => SosController());
    // BLE controller untuk Advertiser dan Scanner
    Get.lazyPut<BleController>(() => BleController());
  }
}
