import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../../../core/widgets/custom_loading_widget.dart';
import '../../../../../core/widgets/empty_data_widget.dart';
import '../../../../home/domain/services/permission_service.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../data/models/control_rapport_model.dart';
import '../../../data/models/event_model.dart';
import '../../manager/controllers/rapport_event_controller.dart';
import '../../widgets/event_rapport_widget.dart';

class EventRapportScreen extends StatelessWidget {
  final EventModel? eventModel;

  const EventRapportScreen({super.key, this.eventModel});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RapportEventController>();
    controller.usersList = eventModel?.eventUsers?.map((e) => e.user).toList();

    if (!PermissionService(Get.find<HomeController>().permissionModel)
        .hasPermission('cr_read')) {
      return const AccessDeniedWidget(
        message: 'Vous n\'avez pas la permission de lire les Rapports.',
      );
    }

    return controller.obx(
      (data) => _buildDataWidget(data ?? <EventRapportModel>[]),
      onLoading: const Center(child: LoadingWidget()),
      onEmpty: const Center(
        child: EmptyDataMessage(
          title: 'Veuillez créer un nouveau Rapport.',
        ),
      ),
      onError: (error) => Center(child: Text(error ?? 'Erreur')),
    );
  }

  Widget _buildDataWidget(List<EventRapportModel> data) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data.length,
          itemBuilder: (context, index) => EventRapportCard(pv: data[index]),
          separatorBuilder: (BuildContext context, int index) =>
              const SizedBox(height: 10),
        ),
      );
}
