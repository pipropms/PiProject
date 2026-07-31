import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_advanced_avatar/flutter_advanced_avatar.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../manager/controllers/settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    final controller = Get.find<SettingsController>();

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.constructionGrey,
      appBar: CustomAppBar(
        backButtonCallback: () {},
        scaffoldKey: scaffoldKey,
        title: 'Profil',
      ),
      body: SafeArea(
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
    options: SettingsController.organismTypes,
    onChanged: controller.changeOrganismeType,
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
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileImage extends StatelessWidget {
  final SettingsController controller;

  const ProfileImage({required this.controller, super.key});

  @override
  Widget build(BuildContext context) => Obx(
        () => Container(
          height: 112,
          width: 112,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryColor.withOpacity(0.18)),
          ),
          child: controller.isLoading.value
              ? const CircleAvatar(
                  backgroundColor: AppColors.primaryColor,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : controller.imagePath.value.isNotEmpty
                  ? CachedNetworkImage(
                      imageBuilder: (context, imageProvider) => CircleAvatar(
                        backgroundImage: imageProvider,
                      ),
                      fit: BoxFit.cover,
                      imageUrl:
                          '${BaseUrlConfig.getBaseUrl}/${controller.imagePath.value}',
                      placeholder: (context, url) =>
                          const CircularProgressIndicator(strokeWidth: 1),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error),
                    )
                  : AdvancedAvatar(
                      statusSize: 4,
                      style: AppTextStyles.settingsStyle.copyWith(
                        fontSize: 17,
                        color: Colors.white,
                      ),
                      name:
                          '${controller.user?.firstname} ${controller.user?.lastname}',
                      decoration: const BoxDecoration(
                        color: AppColors.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
        ),
      );
}
