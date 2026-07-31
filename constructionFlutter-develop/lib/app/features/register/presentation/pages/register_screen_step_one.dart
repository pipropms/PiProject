import 'package:constructionflutter/app/features/register/presentation/pages/validation_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../login/login.dart';
import '../../../login/presentation/widgets/or_widget.dart';
import '../manager/controllers/register_controller.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RegisterController>();
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return SafeArea(
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.05),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    SizedBox(height: height * 0.15),
                    SvgPicture.asset(
                      AppImages.logo,
                      height: width * 0.25,
                    ),
                    SizedBox(height: height * 0.07),
                    _buildStepForm(context, controller, width),
                    const SizedBox(height: 24),
                    connectWithWidgets(context),
                    SizedBox(height: height * 0.01),
                    _buildFooter(controller, width, height),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget connectWithWidgets(BuildContext context) => SizedBox(
        width: MediaQuery.of(context).size.width * 0.85,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DividerWithOr(),
            const SizedBox(height: 24),
            _GoogleRegisterButton(controller: Get.find<LoginController>()),
          ],
        ),
      );

  Widget _buildStepForm(BuildContext context, RegisterController controller, double width) => Form(
        key: controller.formKeyStep1,
        child: SizedBox(
          width: width * 0.85,
          child: Column(
            children: [
              CustomInputField(
                label: LanguageGlobalVar.EMAIL.tr,
                controller: controller.emailController,
                validator: (m) => Validators.validateEmail(m),
                hintText: '',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              SizedBox(height: width * 0.02),
              CustomInputField(
                label: LanguageGlobalVar.PASSWORD.tr,
                controller: controller.passwordController,
                validator: (m) => Validators.validatePassword(m),
                hintText: '',
                obscureText: true,
                textInputAction: TextInputAction.done,
              ),
              Text(
                'votre mot de passe doit comporter au moins 8 caractères et doit inclure une combinaison de chiffres, de lettres et de caractères spéciaux (!@%)',
                style: AppTextStyles.termsTextStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xff71717A),
                ),
              ),
              SizedBox(height: width * 0.03),
              _buildTermsAndConditions(controller, width),
              SizedBox(height: width * 0.03),
              CustomButton(
                title: LanguageGlobalVar.REGISTER.tr,
                onPressed: () {
                  if (controller.formKeyStep1.currentState!.validate()) {
                    if (controller.isAccepted.value) {
                      controller.sendValidationCode(context: context);
                    } else {
                      controller.showError.value = true;
                    }
                  }
                },
                isLoading: controller.isLoading,
              ),
            ],
          ),
        ),
      );

  Widget _buildTermsAndConditions(RegisterController controller, double width) => SizedBox(
        width: width * 0.90,
        child: Row(
          children: [
            Obx(() => CustomCheckBox(
                  value: controller.isAccepted.value,
                  onChanged: (isChecked) {
                    controller.isAccepted.value = isChecked!;
                    if (isChecked) {
                      controller.showError.value = false;
                    }
                  },
                )),
            Obx(() => Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: "J'ai lu et j'accepte les ",
                      style: AppTextStyles.termsTextStyle.copyWith(
                        fontSize: 12,
                        color: controller.showError.value ? Colors.red : Colors.black,
                      ),
                      children: [
                        TextSpan(
                          text: "conditions d'utilisation",
                          style: TextStyle(color: controller.showError.value ? Colors.red : AppColors.primaryColor),
                        ),
                        const TextSpan(text: ' et la '),
                        TextSpan(
                          text: 'politique de confidentialité',
                          style: TextStyle(color: controller.showError.value ? Colors.red : AppColors.primaryColor),
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ),
      );

  Widget _buildFooter(RegisterController controller, double width, double height) => Padding(
        padding: EdgeInsets.symmetric(vertical: height * 0.02),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Vous avez déjà un compte ? ",
              style: AppTextStyles.connectWithStyle.copyWith(
                fontSize: width * 0.03,
                color: Colors.black,
              ),
            ),
            GestureDetector(
              onTap: () => Get.offNamed(AppRoutes.LOGIN),
              child: Text(
                'Se Connecter',
                style: AppTextStyles.connectWithStyle.copyWith(
                  fontSize: width * 0.03,
                ),
              ),
            ),
          ],
        ),
      );
}

class _GoogleRegisterButton extends StatefulWidget {
  final LoginController controller;

  const _GoogleRegisterButton({required this.controller});

  @override
  State<_GoogleRegisterButton> createState() => _GoogleRegisterButtonState();
}

class _GoogleRegisterButtonState extends State<_GoogleRegisterButton> {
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
                  isLogin: false,
                );
              },
        onTapCancel: isLoading
            ? null
            : () => setState(() => _isPressed = false),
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
