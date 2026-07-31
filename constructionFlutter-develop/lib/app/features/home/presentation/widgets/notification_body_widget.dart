import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/core.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../../../../core/widgets/scroll_menu.dart';
import '../../../notification/presentation/manager/controller/notification_controller.dart';
import '../../../notification/presentation/widgets/notification_widget.dart';

class NotificationBodyWidget extends StatefulWidget {
  const NotificationBodyWidget({super.key});

  @override
  State<NotificationBodyWidget> createState() => _NotificationBodyWidgetState();
}

class _NotificationBodyWidgetState extends State<NotificationBodyWidget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().getAllNotificationByUserId();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MenuScrollWidget(
          menuItems: const [
            'Tout',
            'Invitation',
          ],
          onItemSelected: (selectedIndex) {
            controller.selectedItem.value = selectedIndex;
            controller.filterNotificationsByType(selectedIndex);
          },
        ),
        Expanded(
          child: controller.obx(
            (data) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: data!.length,
              itemBuilder: (context, index) {
                final notificationModel = data[index];
                return NotificationWidget(notificationModel: notificationModel);
              },
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: 12),
            ),
            onLoading: const Center(child: LoadingWidget()),
            onEmpty: const Center(
              child: EmptyDataMessage(
                title: "Vous n'avez pas de notifications.",
                icon: Icons.notifications_none_rounded,
              ),
            ),
            onError: (error) =>
                Center(child: Text(error ?? 'Une erreur est survenue')),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: SizedBox(
            width: double.infinity,
            child: CustomButton(
              title: 'Marquer tout comme lu',
              onPressed: () {
                controller.markNotificationsAsRead(context);
              },
              icon: Icons.check_circle_outline_rounded,
            ),
          ),
        ),
      ],
    );
  }
}
