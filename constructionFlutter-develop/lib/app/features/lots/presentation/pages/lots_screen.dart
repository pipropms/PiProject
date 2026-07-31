import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../config/app_colors.dart';
import '../widgets/select_predefined_lots_bottom_sheet.dart';
import '../../../../core/widgets/access_denied_widget.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/lot_model.dart';
import '../manager/controllers/lot_controller.dart';
import '../widgets/lot_card_widget.dart';

class LotsScreen extends StatelessWidget {
  const LotsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LotController>();

    return PermissionService(Get.find<HomeController>().permissionModel)
            .hasPermission('lot_read')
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
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EmptyDataMessage(
                              title: 'Aucun lot trouvé',
                              subtitle:
                                  'Veuillez ajouter un lot pour commencer votre travail.',
                              imagePath: 'assets/images/lot-cover.jpeg',
                            ),
                            const SizedBox(height: 16),
                            _buildSelectPredefinedButton(controller),
                          ],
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
              message: 'Vous n\'avez pas la permission de lire les lots.',
            ),
          );
  }

  Widget _buildDataWidget(List<LotModel> data, LotController controller) =>
      Expanded(
        child: ColoredBox(
          color: AppColors.constructionGrey,
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: data.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildSelectPredefinedButton(controller);
              }
              final lot = data[index - 1];
              return LotCardWidget(
                lot: lot,
              );
            },
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(
              height: 8,
            ),
          ),
        ),
      );

  Widget _buildSelectPredefinedButton(LotController controller) {
    final hasPermission = PermissionService(Get.find<HomeController>().permissionModel)
        .hasPermission('lot_update');
    if (!hasPermission) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () async {
          final result = await SelectPredefinedLotsBottomSheet.show(
            Get.context!,
            projectId: controller.idProject,
          );
          if (result == true) {
            await controller.getAllLot();
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.checklist_rounded,
                color: AppColors.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Sélectionner les lots prédéfinis',
                style: TextStyle(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
