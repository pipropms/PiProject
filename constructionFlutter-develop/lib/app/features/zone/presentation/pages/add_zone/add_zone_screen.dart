import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../config/config.dart';
import '../../../../../core/core.dart';
import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../../home/domain/services/permission_service.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../manager/controllers/zone_controller.dart';

class AddZoneScreen extends StatelessWidget {
  AddZoneScreen({super.key});

  final ZoneController controller = Get.isRegistered<ZoneController>()
      ? Get.find<ZoneController>()
      : Get.put(ZoneController());

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 16),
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

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] ?? false;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    final bool canAccess =
        PermissionService(Get.find<HomeController>().permissionModel)
            .hasPermission('zone_create');

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        backButtonCallback: () {
          controller.clearData();
          Get.back();
        },
        scaffoldKey: scaffoldKey,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double screenWidth = constraints.maxWidth;
          final double padding = screenWidth * 0.01;

          return canAccess
              ? CustomStepper(
                  isLoading: controller.isLoading,
                  steps: [
                    _step1(isUpdate, padding, context),
                  ],
                  onFinish: () =>
                      !isUpdate ? controller.addZone(context: context) : null,
                  isFinishEnabled: true,
                )
              : const AccessDeniedWidget(
                  message:
                      "Vous n'avez pas les droits nécessaires pour accéder à cette page.",
                );
        },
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
      formKey: controller.step1FormKey,
      title: !isUpdate
          ? LanguageGlobalVar.NEW_ZONE.tr
          : LanguageGlobalVar.UPDATE_ZONE.tr,
      subTitle: 'Détail de Plan',
      contentWidgets: [
        _buildSectionHeader(context, 'Informations de base'),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppBorderRadius.small),
            side: const BorderSide(color: AppColors.grey200, width: 1),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomInputField(
                  hintText: LanguageGlobalVar.INPUT_ZONE_NAME.tr,
                  label: LanguageGlobalVar.INPUT_ZONE_NAME.tr,
                  controller: controller.zoneNameController,
                  validator: (text) => Validators.validateNullOrEmpty(text!),
                ),
                SizedBox(height: padding * 0.5),
                CustomInputField(
                  isParagraph: true,
                  hintText: LanguageGlobalVar.INPUT_ZONE_DESCRIPTION.tr,
                  label: LanguageGlobalVar.INPUT_ZONE_DESCRIPTION.tr,
                  controller: controller.zoneDescriptionController,
                  validator: (text) => Validators.validateNullOrEmpty(text!),
                ),
              ],
            ),
          ),
        ),
        _buildSectionHeader(context, 'Plan'),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppBorderRadius.small),
            side: const BorderSide(color: AppColors.grey200, width: 1),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UploadContainer(
                  text: 'Ajouter un plan',
                  label: 'Sélection du plan',
                  context: context,
                  isFileUpload: true,
                  icon: const Icon(
                    Icons.upload_file,
                    size: 20,
                    color: AppColors.primaryColor,
                  ),
                  onPick: (xFile) async {
                    if (xFile != null) {
                      await controller.uploadFile(xFile, context);
                    }
                  },
                ),
                SizedBox(height: padding * 0.5),
                Obx(
                  () => controller.isFileUploaded.value
                      ? Container(
                          margin: const EdgeInsets.symmetric(vertical: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 5,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Plan téléchargé avec succès',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: AppColors.primaryColor,
                                      ),
                                    ),
                                    if (controller.files.isNotEmpty)
                                      Text(
                                        controller.files.first.name,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: controller.removeUploadedFile,
                              ),
                            ],
                          ),
                        )
                      : const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Aucun plan sélectionné',
                            style: TextStyle(color: AppColors.grey400),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}