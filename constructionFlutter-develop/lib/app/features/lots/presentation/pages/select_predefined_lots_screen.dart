import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../data/models/predefined_lot_model.dart';
import '../manager/controllers/lot_controller.dart';

class SelectPredefinedLotsScreen extends StatefulWidget {
  const SelectPredefinedLotsScreen({super.key});

  @override
  State<SelectPredefinedLotsScreen> createState() =>
      _SelectPredefinedLotsScreenState();
}

class _SelectPredefinedLotsScreenState
    extends State<SelectPredefinedLotsScreen> {
  late final LotController controller;
  late final int projectId;

  @override
  void initState() {
    super.initState();
    controller = Get.find<LotController>();
    final args = Get.arguments ?? {};
    projectId = args['projectId'] ?? 0;
    _loadData();
  }

  Future<void> _loadData() async {
    await controller.loadPredefinedLots();
    if (projectId != 0) {
      await controller.loadProjectLots(projectId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.constructionGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Sélectionner les lots',
          style: AppTextStyles.appBarStyle,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.predefinedLots.isEmpty) {
          return const Center(child: LoadingWidget());
        }
        if (controller.predefinedLots.isEmpty) {
          return const Center(
            child: Text('Aucun lot prédéfini disponible'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: controller.predefinedLots.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final PredefinedLotModel lot = controller.predefinedLots[index];
            return Obx(() {
              final bool isSelected =
                  controller.selectedLotIds.contains(lot.id);
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryColor
                        : AppColors.borderGrey,
                  ),
                ),
                child: CheckboxListTile(
                  value: isSelected,
                  onChanged: (_) => controller.toggleLotSelection(lot.id!),
                  activeColor: AppColors.primaryColor,
                  title: Text(
                    lot.name ?? '',
                    style: AppTextStyles.cardStyle.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: lot.description != null && lot.description!.isNotEmpty
                      ? Text(
                          lot.description!,
                          style: AppTextStyles.lotCardStyle,
                        )
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            });
          },
        );
      }),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Obx(() {
            return ElevatedButton(
              onPressed: controller.isLoading.value
                  ? null
                  : () => controller.saveProjectLots(projectId),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: controller.isLoading.value
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Enregistrer'),
            );
          }),
        ),
      ),
    );
  }
}
