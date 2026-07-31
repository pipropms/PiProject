import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../settings/presentation/manager/controllers/settings_controller.dart';
import '../../../settings/presentation/pages/settings_screen.dart';

class ProfileBodyWidget extends StatelessWidget {
  const ProfileBodyWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SettingsController>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.borderGrey),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ProfileImage(controller: controller),
                  const SizedBox(height: 14),
                  Text(
                    '${controller.user?.firstname ?? ''} ${controller.user?.lastname ?? ''}'
                        .trim(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.settingsStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.user?.function ?? '',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.settingsStyle.copyWith(
                      color: AppColors.grey700,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    onPressed: () async {
                      await controller.selectAndUploadProfileImage(context);
                    },
                    title: 'Modifier la photo',
                    color: AppColors.white,
                    hasBorder: true,
                    icon: Icons.photo_camera_rounded,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.borderGrey),
              ),
              child: Form(
                key: controller.formKeySettings,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informations personnelles',
                      style: AppTextStyles.settingsStyle.copyWith(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomInputField(
                      label: 'Nom',
                      controller: controller.nameController,
                      validator: (value) =>
                          Validators.validateNullOrEmpty(value),
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Prenom',
                      controller: controller.firstNameController,
                      validator: (value) =>
                          Validators.validateNullOrEmpty(value),
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Organisme',
                      controller: controller.organizationNameController,
                      validator: (value) =>
                          Validators.validateNullOrEmpty(value),
                    ),
                    const SizedBox(height: 14),
                    Obx(
                      () => CustomDropdown(
                        hint: controller.organismeType.value.isEmpty
                            ? 'Type d\'organisme'.obs
                            : controller.organismeType.value.obs,
                        label: 'Type d\'organisme',
                        options: const [
                          'Entreprise d\'Execution',
                          'Bureau de Controle',
                          'Bureau d\'Etude',
                        ],
                        onChanged: (val) {
                          if (val.toString().isEmpty) return;
                          controller.organismeType.value = val.toString();
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Email',
                      controller: controller.emailController,
                      enabled: false,
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Fonction',
                      controller: controller.roleController,
                      validator: (value) =>
                          Validators.validateNullOrEmpty(value),
                    ),
                    const SizedBox(height: 22),
                    CustomButton(
                      onPressed: () {
                        controller.updateUser(context: context);
                      },
                      title: 'Enregistrer',
                      isLoading: controller.isLoadingForm,
                      icon: Icons.check_rounded,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}
