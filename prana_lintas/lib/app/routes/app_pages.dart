import 'package:get/get.dart';

import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/sos/bindings/sos_binding.dart';
import '../modules/sos/views/sos_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.HOME;

  static final routes = [
    GetPage(
      name: _Paths.HOME,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: _Paths.SOS,
      page: () => const SosView(),
      binding: SosBinding(),
      transition: Transition.rightToLeft,
    ),
  ];
}
