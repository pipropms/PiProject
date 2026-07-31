import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../features/home/domain/services/permission_service.dart';
import '../../features/home/home.dart';
import '../helpers/helpers.dart';
import 'app_floating_action_button.dart';

class CustomFloatButton extends StatelessWidget {
  final String path;
  final Function(dynamic)? onNavigateBack;
  final VoidCallback? onPressed;
  final String slug;
  final String name;

  const CustomFloatButton({
    required this.path,
    required this.slug,
    required this.name,
    this.onNavigateBack,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
        minimum: const EdgeInsets.only(right: 4, bottom: 4),
        child: SizedBox(
          height: 58,
          width: 58,
          child: AppFloatingActionButton(
            icon: Icons.add_rounded,
            tooltip: 'Ajouter $name',
            onPressed: () async {
              if (!PermissionService(Get.find<HomeController>().permissionModel)
                      .hasPermission('${slug}_create') &&
                  slug != 'project') {
                Helper.showPermissionAlert(
                  "Vous n'avez pas la permission de creer un $name",
                );
                return;
              }

              if (onPressed != null) {
                onPressed!();
                return;
              }

              final result = await Get.toNamed(path);

              if (onNavigateBack != null) {
                onNavigateBack!(result);
              }
            },
          ),
        ),
      );
}
