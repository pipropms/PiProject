import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../manager/controllers/change_password_controller.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    final controller = Get.find<ChangePasswordController>();

    return Scaffold(
      backgroundColor: AppColors.constructionGrey,
      key: scaffoldKey,
      appBar: CustomAppBar(
        backButtonCallback: () {},
        scaffoldKey: scaffoldKey,
        title: 'Mot de passe',
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.borderGrey),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: AppColors.primaryColor,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Votre mot de passe doit comporter au moins 8 caracteres et inclure une combinaison de chiffres, de lettres et de caracteres speciaux.',
                      style: AppTextStyles.settingsStyle.copyWith(
                        fontSize: 13,
                        color: AppColors.grey700,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.borderGrey),
              ),
              child: Form(
                key: controller.formChangePasswordKey,
                child: Column(
                  children: [
                    CustomInputField(
                      label: 'Mot de passe',
                      controller: controller.currentPasswordController,
                      obscureText: true,
                      validator: (p) => Validators.validatePassword(p),
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Nouveau mot de passe',
                      controller: controller.newPasswordController,
                      obscureText: true,
                      validator: (p) => Validators.validatePassword(p),
                    ),
                    const SizedBox(height: 14),
                    CustomInputField(
                      label: 'Confirmer le nouveau mot de passe',
                      controller: controller.confirmPasswordController,
                      obscureText: true,
                      validator: (p) => Validators.validateConfirmPassword(
                        p,
                        controller.newPasswordController.text,
                      ),
                    ),
                    const SizedBox(height: 22),
                    CustomButton(
                      onPressed: () {
                        controller.changePassword(context);
                      },
                      title: 'Terminer',
                      isLoading: controller.isLoading,
                      icon: Icons.check_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
