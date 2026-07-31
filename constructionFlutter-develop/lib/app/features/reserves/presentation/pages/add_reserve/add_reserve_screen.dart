import 'dart:io';

import 'package:constructionflutter/app/features/reserves/presentation/widgets/web_pdf_viewer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../select_location_screen.dart';
import '../../../../../config/config.dart';
import '../../../../../core/core.dart';
import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../../home/domain/services/permission_service.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../zone/data/models/zone_model.dart';
import '../../../../zone/presentation/pages/zone_screen.dart';
import '../../manager/controllers/reserve_controller.dart';

class AddReserveScreen extends StatelessWidget {
  AddReserveScreen({super.key});

  final controller = Get.find<ReserveController>();

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] ?? false;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        isMainMenu: false,
        premiumButtons: true,
        backButtonCallback: () {},
        scaffoldKey: scaffoldKey,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double screenWidth = constraints.maxWidth;
          final double padding = screenWidth * 0.01;

          return PermissionService(
            Get.find<HomeController>().permissionModel,
          ).hasPermission('reserve_update')
              ? CustomStepper(
                  isLoading: controller.isLoading,
                  steps: [
                    _step1(
                      isUpdate,
                      padding,
                      context,
                    ),
                  ],
                  onFinish: () => controller.addReserve(context: context),
                )
              : const AccessDeniedWidget(
                  message:
                      "Vous n'avez pas les droits nécessaires pour accéder à cette page.",
                );
        },
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 8,
        top: 8,
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  CustomStepWidget _step1(
    bool isUpdate,
    double padding,
    BuildContext context,
  ) {
    return CustomStepWidget(
      key: UniqueKey(),
      subTitle: 'Détail de la réserve.',
      formKey: controller.reserveStep1FormKey,
      title: !isUpdate
          ? LanguageGlobalVar.NEW_RESERVE.tr
          : LanguageGlobalVar.UPDATE_RESERVE.tr,
      contentWidgets: [
        _buildSectionHeader(
          context,
          'Informations de base',
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppBorderRadius.small),
            side: const BorderSide(
              color: AppColors.grey200,
              width: 1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                CustomInputField(
                  hintText: LanguageGlobalVar.INPUT_RESERVE_NAME.tr,
                  label: LanguageGlobalVar.INPUT_RESERVE_NAME.tr,
                  controller: controller.nameController,
                  validator: (text) => Validators.validateNullOrEmpty(text!),
                ),
                SizedBox(height: padding * 0.5),
                Obx(
                  () => InkWell(
                    onTap: () async {
                      final result = await Get.to(
                        () => const SelectLocationScreen(),
                      );

                      if (result != null && result is Map) {
                        controller.setMapLocation(
                          result['latitude'],
                          result['longitude'],
                        );
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.grey300),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primaryColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.hasSelectedLocation.value
                                  ? controller.locationController.text
                                  : 'Sélectionner une localisation sur la carte',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: padding * 0.5),
                CustomInputField(
                  isParagraph: true,
                  hintText: LanguageGlobalVar.INPUT_RESERVE_DECLARATION.tr,
                  label: LanguageGlobalVar.INPUT_RESERVE_DECLARATION.tr,
                  controller: controller.descriptionController,
                  validator: (text) => Validators.validateNullOrEmpty(text!),
                ),
                SizedBox(height: padding * 0.5),
                CustomDropdown(
                  hint: LanguageGlobalVar.HINT_RESERVE_PRIORITY.tr.obs,
                  label: LanguageGlobalVar.INPUT_RESERVE_PRIORITY.tr,
                  options: controller.priorityOptions,
                  onChanged: (value) {
                    if (value != null) {
                      controller.setPriority(value);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        _buildSectionHeader(
          context,
          'Preuves',
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppBorderRadius.small),
            side: const BorderSide(
              color: AppColors.grey200,
              width: 1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UploadContainer(
                  text: 'Attacher une image',
                  label: 'Attacher des images',
                  context: context,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 20,
                    color: AppColors.primaryColor,
                  ),

                  // IMPORTANT
                  onPick: (file) async {
                    await controller.addImage(file);
                  },
                ),

                SizedBox(height: padding * 0.5),

                Obx(
                  () => controller.images.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            child: Text(
                              'Aucune image sélectionnée',
                              style: TextStyle(
                                color: AppColors.grey400,
                              ),
                            ),
                          ),
                        )
                      : Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (int i = 0; i < controller.images.length; i++)
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(
                                        0,
                                        2,
                                      ),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Stack(
                                    children: [
                                      _buildReserveImage(
                                        controller.images[i].path,
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.black.withOpacity(0.5),
                                            borderRadius:
                                                const BorderRadius.only(
                                              bottomLeft: Radius.circular(8),
                                            ),
                                          ),
                                          child: IconButton(
                                            iconSize: 18,
                                            icon: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                            ),
                                            onPressed: () =>
                                                controller.removeImage(i),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),

                // IA RESULT
                Obx(() {
                  if (controller.isAnalyzingImage.value) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Analyse IA en cours...',
                          ),
                        ],
                      ),
                    );
                  }

                  if (controller.aiDefectLabel.value.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFFFFF3E0,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryColor,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.psychology_alt_outlined,
                          color: AppColors.primaryColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Défaut détecté : ${controller.aiDefectLabel.value}\n'
                            'Confiance : ${controller.aiConfidence.value.toStringAsFixed(2)}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.grey800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        _buildSectionHeader(
          context,
          'Plans et zones',
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppBorderRadius.small),
            side: const BorderSide(
              color: AppColors.grey200,
              width: 1,
            ),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                UploadContainer(
                  label: 'Marquer sur un plan',
                  text: 'Marquer sur un plan',
                  context: context,
                  icon: const Icon(
                    Icons.map_outlined,
                    size: 20,
                    color: AppColors.primaryColor,
                  ),
                  onPick: (file) {},
                  onTap: () async {
                    try {
                      final selectedPlan = await Get.to(
                        () => const ZoneScreen(),
                        arguments: {
                          'fileSelectionMode': true,
                        },
                      );

                      if (selectedPlan is ZoneModel) {
                        _setSelectedPlan(selectedPlan);
                      }

                      if ((controller.pdfPath.value ?? '').isEmpty) {
                        return;
                      }

                      final markers = await Get.to(
                        () => WebPDFViewer(
                          initialMarkers: controller.markers,
                          pdfUrl: controller.pdfPath.value ?? '',
                        ),
                      );

                      if (markers != null) {
                        controller.clearMarkers();

                        controller.markers.value.addAll(markers);

                        controller.update();

                        Get.snackbar(
                          'Succès',
                          'Zones ajoutées avec succès',
                          backgroundColor: Colors.green.withOpacity(0.7),
                          colorText: Colors.white,
                        );
                      }
                    } catch (e) {
                      Get.snackbar(
                        'Erreur',
                        'Erreur sélection plan',
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _setSelectedPlan(ZoneModel plan) {
    final filePath = plan.fileZone?.path;
    if (filePath == null || filePath.isEmpty) return;

    controller.pdfPath.value = filePath.startsWith('http')
        ? filePath
        : '${BaseUrlConfig.getBaseUrl}/$filePath';
    controller.selectedFileId = plan.fileId ?? plan.fileZone?.id;
  }

  Widget _buildReserveImage(String path) {
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return Container(
          width: 110,
          height: 110,
          color: AppColors.grey200,
          child: const Icon(
            Icons.broken_image_rounded,
            color: AppColors.grey400,
          ),
        );
      }
      return Image.file(
        file,
        width: 110,
        height: 110,
        cacheWidth: 220,
        cacheHeight: 220,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 110,
          height: 110,
          color: AppColors.grey200,
          child: const Icon(
            Icons.broken_image_rounded,
            color: AppColors.grey400,
          ),
        ),
      );
    } catch (e) {
      return Container(
        width: 110,
        height: 110,
        color: AppColors.grey200,
        child: const Icon(
          Icons.broken_image_rounded,
          color: AppColors.grey400,
        ),
      );
    }
  }
}
