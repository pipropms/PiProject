import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/core.dart';
import '../../../../core/widgets/access_denied_widget.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../lots/presentation/manager/controllers/lot_controller.dart';
import '../../data/models/activity.dart';
import '../manager/controllers/activity_controller.dart';
import '../widgets/activity_card_widget.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ActivityController>();

    return controller.obx(
      (data) => _buildDataWidget(data!, controller),
      onLoading: const Expanded(child: Center(child: LoadingWidget())),
      onEmpty: Expanded(
        child: Center(
          child: EmptyDataMessage(
            title: 'Aucune activité ajoutée',
            subtitle:
                'Ajoutez les activités de contrôle du lot ${Get.find<LotController>().lot.value.name ?? ""}.',
            icon: Icons.assignment_outlined,
            action: PermissionService(Get.find<HomeController>().permissionModel)
                    .hasPermission('activity_create')
                ? CustomButton(
                    title: 'Ajouter une activité',
                    onPressed: () => Get.toNamed(AppRoutes.ADD_ACTIVITY),
                    width: 220,
                    height: 44,
                    borderRadius: BorderRadius.circular(12),
                  )
                : null,
          ),
        ),
      ),
      onError: (error) => Expanded(child: Center(child: Text(error!))),
    );
  }

  Widget _buildDataWidget(
    List<ActivityModel> data,
    ActivityController controller,
  ) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: PermissionService(Get.find<HomeController>().permissionModel)
                  .hasPermission('read_activity')
              ? Obx(() {
                  final filteredData = controller.filterActivitiesByLot(data);
                  print('LOT activities count = ${filteredData.length}');
                  for (final activity in filteredData) {
                    print('CONTROL activities count = ${activity.taskControls?.length ?? 0} | Activity: ${activity.name}');
                  }

                  return filteredData.isEmpty
                      ? Center(
                          child: EmptyDataMessage(
                            title: 'Aucune activité ajoutée',
                            subtitle:
                                'Ajoutez les activités de contrôle du lot ${Get.find<LotController>().lot.value.name ?? ""}.',
                            icon: Icons.assignment_outlined,
                            action: PermissionService(Get.find<HomeController>().permissionModel)
                                    .hasPermission('activity_create')
                                ? CustomButton(
                                    title: 'Ajouter une activité',
                                    onPressed: () => Get.toNamed(AppRoutes.ADD_ACTIVITY),
                                    width: 220,
                                    height: 44,
                                    borderRadius: BorderRadius.circular(12),
                                  )
                                : null,
                          ),
                        )
                      : ListView.separated(
                          itemCount: filteredData.length,
                          itemBuilder: (context, index) {
                            final activity = filteredData[index];
                            return ActivityCardWidget(
                              activityModel: activity,
                            );
                          },
                          separatorBuilder:
                              (BuildContext context, int index) =>
                                  const SizedBox(height: 8),
                        );
                })
              : const AccessDeniedWidget(
                  message:
                      "Vous n'avez pas la permission d'accéder à cette fonctionnalité.",
                ),
        ),
      );
}
