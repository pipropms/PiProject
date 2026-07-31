import 'package:get/instance_manager.dart';

import '../controllers/zone_controller.dart';

class ZoneBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ZoneController>()) {
      Get.put(ZoneController());
    }
  }
}