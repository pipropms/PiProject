import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../manager/controllers/login_controller.dart';
import '../widgets/or_widget.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LoginController>();
    final height = MediaQuery.of(context).size.height;

    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            height: height - MediaQuery.of(context).padding.top,
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _logoWidget(context),
                        const SizedBox(height: 48),
                        _formWidget(controller, context),
                        const SizedBox(height: 24),
                        const DividerWithOr(),
                        const SizedBox(height: 24),
                        _GoogleSignInButton(controller: controller),
                        const SizedBox(height: 32),
                        _dontHaveAccountWidget(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoWidget(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return SvgPicture.asset(AppImages.logo, width: width * 0.4);
  }

  Widget _formWidget(LoginController controller, BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomInputField(
            label: LanguageGlobalVar.EMAIL.tr,
            controller: controller.emailController,
            validator: (m) => Validators.validateEmail(m),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          CustomInputField(
            label: LanguageGlobalVar.PASSWORD.tr,
            controller: controller.passwordController,
            validator: (m) => Validators.validatePassword(m),
            obscureText: true,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Get.to(
                  () => ForgotPasswordScreen(
                    initialEmail: controller.emailController.text.trim(),
                  ),
                ),
                child: Text(
                  'Mot de passe oublié ?',
                  style: AppTextStyles.connectWithStyle.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          CustomButton(
            title: LanguageGlobalVar.BTN_LOGIN.tr,
            onPressed: () => controller.login(context: context),
            isLoading: controller.isLoading,
          ),
        ],
      ),
    );
  }

  Widget _dontHaveAccountWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Vous n'avez pas de compte ? ",
              style: AppTextStyles.connectWithStyle.copyWith(
                fontSize: 12,
                color: Colors.black,
              ),
            ),
            GestureDetector(
              onTap: () => Get.offNamed(AppRoutes.REGISTER),
              child: Text(
                "S'inscrire",
                style: AppTextStyles.connectWithStyle.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _GoogleSignInButton extends StatefulWidget {
  final LoginController controller;

  const _GoogleSignInButton({required this.controller});

  @override
  State<_GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<_GoogleSignInButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLoading = widget.controller.isLoading.value;

      return GestureDetector(
        onTapDown: isLoading ? null : (_) => setState(() => _isPressed = true),
        onTapUp: isLoading
            ? null
            : (_) {
                setState(() => _isPressed = false);
                widget.controller.showGoogleCustomPopup(
                  context: context,
                  isLogin: true,
                );
              },
        onTapCancel:
            isLoading ? null : () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primaryColor,
                    ),
                  )
                else
                  SvgPicture.asset(AppImages.googleIcon, width: 22, height: 22),
                const SizedBox(width: 12),
                const Text(
                  'Continuer avec Google',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
