import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/widgets/access_denied_widget.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/reserve_model.dart';
import '../manager/controllers/reserve_controller.dart';
import '../widgets/reserve_card_widget.dart';

class ReservesScreen extends StatelessWidget {
  const ReservesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ReserveController>()
        ? Get.find<ReserveController>()
        : Get.put(ReserveController());

    return PermissionService(Get.find<HomeController>().permissionModel)
            .hasPermission('reserve_read')
        ? controller.obx(
            (data) => _buildDataWidget(data ?? <ReserveModel>[], controller),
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
                          title: 'Aucune réserve trouvée',
                          subtitle: 'Veuillez ajouter une nouvelle réserve.',
                          imagePath: 'assets/images/event-cover.jpeg',
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            onError: (error) => Expanded(
              child: _ReserveLoadError(
                message: error ?? 'Impossible de charger les réserves.',
                onRetry: controller.getAllReserves,
              ),
            ),
          )
        : const Expanded(
            child: AccessDeniedWidget(
              message: 'Vous n\'avez pas la permission de lire les réserves.',
            ),
          );
  }

  Widget _buildDataWidget(
          List<ReserveModel> data, ReserveController controller) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
          child: ListView.separated(
            itemCount: data.length,
            itemBuilder: (context, index) {
              final reserve = data[index];
              return ReserveCardWidget(
                reserveModel: reserve,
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

class _ReserveLoadError extends StatelessWidget {
  const _ReserveLoadError({required this.message, required this.onRetry});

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
