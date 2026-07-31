import 'package:get/instance_manager.dart';

import '../../../../home/presentation/manager/controllers/user_controller.dart';
import '../../../../zone/presentation/manager/controllers/zone_controller.dart';
import '../controllers/reserve_controller.dart';

class ReserveBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ReserveController>()) {
      Get.put(ReserveController());
    }
    if (!Get.isRegistered<UserController>()) {
      Get.put(UserController());
    }
    if (!Get.isRegistered<ZoneController>()) {
      Get.lazyPut(() => ZoneController());
    }
  }
}
