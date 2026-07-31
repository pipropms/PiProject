import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../manager/controllers/forget_password_controller.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final ForgetPasswordController _controller;
  late final TextEditingController _verificationCodeController;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(ForgetPasswordController());
    _controller.emailController.text = widget.initialEmail?.trim() ?? '';
    _verificationCodeController = TextEditingController(
      text: _controller.verificationCode.value,
    );
  }

  @override
  void dispose() {
    _verificationCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
          title: const Text(
            'Mot de passe oublié',
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Obx(() {
            if (controller.step.value == 1) {
              return Form(
                key: controller.formKeyCode,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    const Text(
                      'Entrez le code reçu par email',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 24),
                    CustomInputField(
                      label: 'Code de réinitialisation',
                      controller: _verificationCodeController,
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        controller.verificationCode.value = value;
                      },
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      title: 'Vérifier le code',
                      isLoading: controller.isLoading,
                      onPressed: () => controller.verifyCode(context),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => controller.resendCode(context),
                      child: Text(
                        controller.countdown.value > 0
                            ? 'Renvoyer le code dans ${controller.countdown.value}s'
                            : 'Renvoyer le code',
                      ),
                    ),
                  ],
                ),
              );
            }

            if (controller.step.value == 2) {
              return Form(
                key: controller.formKeyNewPassword,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    const Text(
                      'Créer un nouveau mot de passe',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 24),
                    CustomInputField(
                      label: 'Nouveau mot de passe',
                      controller: controller.newPasswordController,
                      obscureText: true,
                    ),
                    const SizedBox(height: 16),
                    CustomInputField(
                      label: 'Confirmer le mot de passe',
                      controller: controller.confirmPasswordController,
                      obscureText: true,
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      title: 'Modifier le mot de passe',
                      isLoading: controller.isLoading,
                      onPressed: () => controller.resetPassword(context),
                    ),
                  ],
                ),
              );
            }

            if (controller.step.value == 3) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 80),
                  const Icon(Icons.check_circle, size: 80, color: Colors.green),
                  const SizedBox(height: 24),
                  const Text(
                    'Mot de passe modifié avec succès',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    title: 'Retour à la connexion',
                    isLoading: false.obs,
                    onPressed: () => Get.offAllNamed(AppRoutes.LOGIN),
                  ),
                ],
              );
            }

            return Form(
              key: controller.formKeyEmail,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),
                  Center(
                    child: SvgPicture.asset(
                      AppImages.logo,
                      width: MediaQuery.of(context).size.width * 0.35,
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'Entrez votre adresse email pour recevoir un code de réinitialisation.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 32),
                  CustomInputField(
                    label: LanguageGlobalVar.EMAIL.tr,
                    controller: controller.emailController,
                    validator: (m) => Validators.validateEmail(m),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    title: 'Envoyer',
                    isLoading: controller.isLoading,
                    onPressed: () => controller.sendResetCode(context),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
