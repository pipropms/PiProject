import 'package:flutter/material.dart';
import 'package:flutter_slider_drawer/flutter_slider_drawer.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../core/core.dart';
import '../../data/models/notification.dart';
import '../manager/controller/notification_controller.dart';
import '../widgets/notification_widget.dart';

class NotificationScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<SliderDrawerState> sliderDrawerKey =
      GlobalKey<SliderDrawerState>();

  NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final NotificationController controller =
        Get.find<NotificationController>();

    return SliderDrawer(
      key: sliderDrawerKey,
      sliderOpenSize: MediaQuery.of(context).size.width * 0.82,
      slideDirection: SlideDirection.leftToRight,
      appBar: CustomAppBar(
        isMainMenu: true,
        title: 'Notification',
        scaffoldKey: scaffoldKey,
        onMenuPressed: () => sliderDrawerKey.currentState?.toggle(),
      ),
      slider: CustomDrawer(
        onClose: () => sliderDrawerKey.currentState?.closeSlider(),
      ),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: AppColors.constructionGrey,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMenu(controller),
            Expanded(
              child: controller.obx(
                (data) => _buildDataWidget(data!, controller),
                onLoading: const Center(child: LoadingWidget()),
                onEmpty: const Center(
                  child: EmptyDataMessage(
                    title: "Vous n'avez pas de notifications.",
                    icon: Icons.notifications_none_rounded,
                  ),
                ),
                onError: (error) => Center(child: Text(error!)),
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
        ),
      ),
    );
  }

  Widget _buildMenu(NotificationController controller) => MenuScrollWidget(
        menuItems: const [
          'Tout',
          'Invitation',
        ],
        onItemSelected: (selectedIndex) {
          controller.selectedItem.value = selectedIndex;
          controller.filterNotificationsByType(selectedIndex);
        },
      );
}

Widget _buildDataWidget(
  List<NotificationModel> data,
  NotificationController controller,
) =>
    ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: data.length,
      itemBuilder: (context, index) {
        final notificationModel = data[index];
        return NotificationWidget(notificationModel: notificationModel);
      },
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: 12),
    );
