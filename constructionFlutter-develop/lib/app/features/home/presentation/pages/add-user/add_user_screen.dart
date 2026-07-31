import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../events/data/models/event_model.dart';
import '../../../../login/data/models/user.dart';
import '../../../home.dart';
import '../../widgets/user_information_widget.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  bool _didRequestUsers = false;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<UserController>();
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] ?? false;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    _hydrateControllerFromArguments(controller, args);

    void goBack() {
      controller.clearData();

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        Get.offNamed(AppRoutes.HOME);
      }
    }

    if (!_didRequestUsers) {
      _didRequestUsers = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        controller.getAllUsers();
      });
    }

    return WillPopScope(
      onWillPop: () async {
        goBack();
        return false;
      },
      child: Scaffold(
        key: scaffoldKey,
        appBar: CustomAppBar(
          backButtonCallback: goBack,
          scaffoldKey: scaffoldKey,
          title:
              isUpdate ? 'Modifier l\'utilisateur' : 'Ajouter un utilisateur',
        ),
        body: GetBuilder<UserController>(
          builder: (_) => CustomStepper(
            isLoading: controller.isLoading,
            steps: [_buildUserForm(isUpdate, controller)],
            onFinish: () async {
              if (_validateForm(controller)) {
                if (isUpdate) {
                  await controller.updateUser(context);
                } else {
                  await controller.addUserProjectRole(context);
                }
              }
            },
          ),
        ),
      ),
    );
  }

  CustomStepWidget _buildUserForm(
    bool isUpdate,
    UserController controller,
  ) =>
      CustomStepWidget(
        key: UniqueKey(),
        formKey: controller.step1FormKey,
        title: isUpdate ? 'Modifier l\'utilisateur' : 'Ajouter un utilisateur',
        contentWidgets: [
          _buildCompanyUsersList(controller),
          const SizedBox(height: 24),
          GetBuilder<UserController>(
            builder: (_) => controller.user != null
                ? _buildUserInfoDisplay(controller.user!)
                : const SizedBox(),
          ),
          const SizedBox(height: 24),
          InkWell(
            onTap: () => Get.to(() => UserInformationWidget()),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.greyCard,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Droit d'utilisation",
                    style: AppTextStyles.stepWidgetStyle.copyWith(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.primaryColor,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "Les droits d'utilisation au sein d'un projet sont attribués selon le rôle assigné à l'utilisateur.",
              style: AppTextStyles.stepWidgetStyle.copyWith(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w400,
                fontSize: 12,
              ),
            ),
          ),
        ],
      );

  Widget _buildCompanyUsersList(UserController controller) {
    return GetBuilder<UserController>(
      builder: (_) {
        if (controller.allUserList.isEmpty) {
          return const Center(child: Text('Aucun utilisateur trouvé'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Utilisateurs de la même entreprise',
              style: AppTextStyles.stepWidgetStyle.copyWith(
                color: Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.allUserList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final user = controller.allUserList[index];
                final isSelected = controller.user?.id == user.id;

                return InkWell(
                  onTap: () {
                    controller.user = user;
                    controller.emailController.text = user.email ?? '';
                    controller.functionController.text = user.function ?? '';
                    controller.update();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryColor.withOpacity(0.12)
                          : AppColors.greyCard.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryColor
                            : Colors.grey.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.primaryColor.withOpacity(
                            0.15,
                          ),
                          child: Text(
                            (user.firstname?.isNotEmpty ?? false)
                                ? user.firstname![0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${user.firstname ?? ''} ${user.lastname ?? ''}',
                                style: AppTextStyles.stepWidgetStyle.copyWith(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.email ?? '',
                                style: AppTextStyles.stepWidgetStyle.copyWith(
                                  color: Colors.grey.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.primaryColor,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  bool _validateForm(UserController controller) {
    if (controller.user == null) {
      Helper.showSnackBar(
        'Veuillez sélectionner un utilisateur',
        Get.context!,
        SnackBarType.error,
      );
      return false;
    }

    bool hasAnyPermission = false;
    controller.optionsMap.forEach((key, permissions) {
      if (permissions.values.any((selected) => selected)) {
        hasAnyPermission = true;
      }
    });

    if (!hasAnyPermission) {
      Helper.showSnackBar(
        "Veuillez sélectionner au moins un droit d'accès",
        Get.context!,
        SnackBarType.error,
      );
      return false;
    }

    return true;
  }

  Widget _buildUserInfoDisplay(User user) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.greyCard.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primaryColor.withOpacity(0.2)),
        ),
        child: Text(
          '${user.firstname ?? ''} ${user.lastname ?? ''}\n${user.email ?? ''}',
          style: AppTextStyles.stepWidgetStyle.copyWith(
            color: Colors.black,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  void _hydrateControllerFromArguments(
    UserController controller,
    Map<String, dynamic> args,
  ) {
    final projectArg = args['project'];
    if (projectArg is EventModel) {
      controller.project = projectArg.project;
    } else if (projectArg is ProjectModel) {
      controller.project = projectArg;
    }

    final listUsers = args['listUsers'];
    if (listUsers is List) {
      controller.selectedUsers.value = listUsers.whereType<User?>().toList();
    }
  }
}
