import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../core/core.dart';
import '../../../../core/widgets/access_denied_widget.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/event_model.dart';
import '../manager/controllers/event_controller.dart';
import '../widgets/event_card_widget.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EventController>();

    return PermissionService(Get.find<HomeController>().permissionModel)
            .hasPermission('event_read')
        ? controller.obx(
            (data) => _buildDataWidget(data!, controller),
            onLoading: const Expanded(child: Center(child: LoadingWidget())),
            onEmpty: Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: const Center(
                        child: EmptyDataMessage(
                          title: 'Aucun evénement trouvé',
                          imagePath: 'assets/images/event-cover.jpeg',
                          subtitle: 'Veuillez créer un nouvel événement.',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            onError: (error) => Expanded(child: Center(child: Text(error!))),
          )
        : const Expanded(
            child: AccessDeniedWidget(
              message:
                  "Vous n'avez pas la permission d'accéder à cette fonctionnalité.",
            ),
          );
  }

  Widget _buildDataWidget(List<EventModel> data, EventController controller) =>
      Expanded(
        child: ColoredBox(
          color: AppColors.constructionGrey,
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final event = data[index];
              return EventCardWidget(
                eventModel: event,
              );
            },
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(
              height: 8,
            ),
          ),
        ),
      );
}
