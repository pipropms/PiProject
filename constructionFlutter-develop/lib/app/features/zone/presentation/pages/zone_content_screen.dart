import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/core.dart';
import '../../../../core/widgets/access_denied_widget.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/zone_model.dart';
import '../manager/controllers/zone_controller.dart';
import '../widgets/zone_card_widget.dart';

class ZoneContentScreen extends StatelessWidget {
  const ZoneContentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ZoneController controller = Get.isRegistered<ZoneController>()
        ? Get.find<ZoneController>()
        : Get.put(ZoneController());
    return PermissionService(Get.find<HomeController>().permissionModel)
            .hasPermission('zone_read')
        ? controller.obx(
            (data) => _buildDataWidget(data ?? <ZoneModel>[], controller),
            onLoading: const Expanded(child: Center(child: LoadingWidget())),
            onEmpty: const Expanded(
                child: Center(
                    child: EmptyDataMessage(
              title: 'Aucune Plan disponible. Veuillez ajouter un plan.',
            ))),
            onError: (error) => Expanded(
              child: _LoadErrorState(
                message: error ?? 'Impossible de charger les plans.',
                onRetry: controller.getAllZones,
              ),
            ),
          )
        : const Expanded(
            child: AccessDeniedWidget(
              message: "Vous n'avez pas la permission de lire les plans.",
            ),
          );
  }

  Widget _buildDataWidget(List<ZoneModel> data, ZoneController controller) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: ListView.separated(
            itemCount: data.length,
            itemBuilder: (context, index) {
              final zone = data[index];
              return ZoneCardWidget(
                zoneModel: zone,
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

class _LoadErrorState extends StatelessWidget {
  const _LoadErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 42),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
}
