import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../login/presentation/manager/controllers/login_controller.dart';

class DetailsController extends GetxController
    with StateMixin<DetailsController> {
  Future<void> logout() async {
    if (Get.isRegistered<LoginController>()) {
      await Get.find<LoginController>().logout();
      return;
    }

    await injector<HiveHelper>().logout();
    await Get.offAllNamed(AppRoutes.LOGIN);
  }
}
