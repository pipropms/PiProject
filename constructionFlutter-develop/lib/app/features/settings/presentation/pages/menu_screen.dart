import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../manager/controllers/change_password_controller.dart';
import 'change_password_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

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
        title: 'Securite',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _buildMenuItem(Icons.password_rounded, 'Changer le mot de passe', () {
            Get.to(const ChangePasswordScreen());
          }),
          const SizedBox(height: 12),
          _buildMenuItem(
            Icons.person_remove_rounded,
            'Supprimer le compte',
            () {
              controller.showDeleteProfileDialog(context);
            },
          ),
        ],
      ),
    );
  }
}

Widget _buildMenuItem(
  IconData icon,
  String itemName,
  VoidCallback onPressed,
) {
  final bool isDanger = icon == Icons.person_remove_rounded;
  final colorText = isDanger ? AppColors.danger : AppColors.ink;
  final colorIcon = isDanger ? AppColors.danger : AppColors.primaryColor;

  return InkWell(
    borderRadius: BorderRadius.circular(22),
    onTap: onPressed,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: colorIcon.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colorIcon, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              itemName,
              style: AppTextStyles.settingsStyle.copyWith(
                fontSize: 14,
                color: colorText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: isDanger ? AppColors.danger : AppColors.grey600,
          ),
        ],
      ),
    ),
  );
}
