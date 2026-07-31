import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_advanced_avatar/flutter_advanced_avatar.dart';
import 'package:get/get.dart';

import '../../config/config.dart';
import '../../features/home/home.dart';
import '../../features/login/data/models/user.dart';
import '../../features/login/presentation/manager/controllers/login_controller.dart';
import '../../features/subscription/presentation/manager/controllers/subscription_controller.dart';
import '../core.dart';
import '../helpers/helpers.dart';

class CustomDrawer extends StatelessWidget {
  final bool isMainDrawer;
  final String? title;
  final int? idProject;
  final VoidCallback? onClose;

  CustomDrawer({
    super.key,
    this.isMainDrawer = true,
    this.title,
    this.idProject,
    this.onClose,
  });

  final List<Map<String, dynamic>> drawerItemsMain = [
    {'name': 'Abonnement', 'icon': Icons.credit_card_rounded},
    {'name': 'Securite et gestion de compte', 'icon': Icons.lock_rounded},
    {'name': 'Modifier profil', 'icon': Icons.person_rounded},
    {'name': 'Archives', 'icon': Icons.inventory_2_rounded},
  ];

  final List<Map<String, dynamic>> drawerItemsProject = [
    {'name': 'Parties prenantes', 'icon': Icons.groups_rounded},
    {'name': 'Plans de references', 'icon': Icons.map_rounded},
    {'name': 'Journal de Chantier', 'icon': Icons.menu_book_rounded},
    {'name': 'Rapport evenement', 'icon': Icons.assignment_rounded},
    {'name': 'Document Contractuels', 'icon': Icons.folder_copy_rounded},
    {'name': 'Document de reference', 'icon': Icons.snippet_folder_rounded},
    {'name': 'Galeries', 'icon': Icons.photo_library_rounded},
    {'name': 'Abonnement', 'icon': Icons.credit_card_rounded},
    {'name': 'Securite et gestion de compte', 'icon': Icons.lock_rounded},
    {'name': 'Modifier profil', 'icon': Icons.person_rounded},
  ];

  List<Map<String, dynamic>> get drawerItems {
    if (isMainDrawer) return drawerItemsMain;
    return List<Map<String, dynamic>>.from(drawerItemsProject);
  }

  @override
  Widget build(BuildContext context) {
    final User? user = injector<HiveHelper>().getUser();

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      shape: const RoundedRectangleBorder(),
      elevation: 0,
      backgroundColor: AppColors.ink,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopBar(context),
              const SizedBox(height: 18),
              if (isMainDrawer) ...[_buildUserHeader(user)],
              if (!isMainDrawer) ...[
                const SizedBox(height: 14),
                _buildProjectBadge(),
              ],
              const SizedBox(height: 18),
              Expanded(child: _buildDrawerList()),
              const SizedBox(height: 12),
              _buildLogoutSection(user),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) => Row(
    children: [
      Container(
        height: 38,
        width: 38,
        decoration: BoxDecoration(
          color: AppColors.primaryColor,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.construction_rounded,
          color: Colors.white,
          size: 21,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          'PI Project',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.settingsStyle.copyWith(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      IconButton(
        onPressed: () => _closeDrawer(context),
        icon: const Icon(Icons.close_rounded, color: Colors.white),
      ),
    ],
  );

  Widget _buildUserHeader(User? user) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.08),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    ),
    child: Row(
      children: [
        _buildUserAvatar(user, size: 54),
        const SizedBox(width: 12),
        Expanded(child: _buildUserInfoText(user, light: true)),
      ],
    ),
  );

  Widget _buildProjectBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.apartment_rounded,
          color: AppColors.primaryColor,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.settingsStyle.copyWith(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildDrawerList() => ListView.separated(
    padding: EdgeInsets.zero,
    itemCount: drawerItems.length,
    itemBuilder: (BuildContext context, int index) => _buildMenuItem(
      drawerItems[index]['icon'],
      drawerItems[index]['name'],
      () async => _handleMenuItemTap(index, context),
    ),
    separatorBuilder: (_, __) => const SizedBox(height: 6),
  );

  Widget _buildMenuItem(
    IconData icon,
    String itemName,
    VoidCallback onPressed,
  ) {
    final bool isDanger =
        icon == Icons.archive_rounded || icon == Icons.logout_rounded;
    final Color iconColor = isDanger
        ? AppColors.lightRed
        : AppColors.primaryLight;
    final Color textColor = isDanger ? AppColors.lightRed : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                itemName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.settingsStyle.copyWith(
                  fontSize: 13,
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.42),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleMenuItemTap(int index, BuildContext context) async {
    _closeDrawer(context);

    Future<void> openSubscription() async {
      if (!Get.isRegistered<SubscriptionController>()) {
        Get.lazyPut(() => SubscriptionController());
      }

      await Get.find<SubscriptionController>().reloadCompanySubscriptions();
      await Get.toNamed(AppRoutes.SUBSCRIPTION);
    }

    if (isMainDrawer) {
      switch (index) {
        case 0:
          await openSubscription();
          break;
        case 1:
          await Get.toNamed(AppRoutes.MENU_SELECT);
          break;
        case 2:
          await Get.toNamed(AppRoutes.SETTINGS);
          break;
        case 3:
          final homeController = Get.find<HomeController>();
          homeController.showArchivedList();
          homeController.currentNavIndex.value = 0;
          homeController.selectedItemHome.value = 0;
          await homeController.getAllProjects();
          await Get.offNamed(AppRoutes.HOME);
          break;
      }
    } else {
      switch (index) {
        case 0:
          await Get.toNamed(AppRoutes.STAKEHOLDERS);
          break;
        case 1:
          await Get.toNamed(AppRoutes.ZONE);
          break;
        case 2:
          await Get.toNamed(
            AppRoutes.JOURNALS,
            arguments: {'projectId': idProject},
          );
          break;
        case 3:
          await Get.toNamed(AppRoutes.EVENT_REPORT);
          break;
        case 4:
          await Get.toNamed(AppRoutes.FOLDERS);
          break;
        case 5:
          await Get.toNamed(AppRoutes.CENTRE_PARTAGE);
          break;
        case 6:
          await Get.toNamed(AppRoutes.GALLERY);
          break;
        case 7:
          await openSubscription();
          break;
        case 8:
          await Get.toNamed(AppRoutes.MENU_SELECT);
          break;
        case 9:
          await Get.toNamed(AppRoutes.SETTINGS);
          break;
      }
    }
  }

  Widget _buildLogoutSection(User? user) {
    return _buildMenuItem(Icons.logout_rounded, 'Deconnexion', () async {
      if (Get.isRegistered<LoginController>()) {
        await Get.find<LoginController>().logout();
        return;
      }

      await injector<HiveHelper>().logout();
      await Get.offAllNamed(AppRoutes.LOGIN);
    });
  }

  Widget _buildUserAvatar(User? user, {required double size}) {
    final imagePath = user?.image?.path;

    if (imagePath != null) {
      return CachedNetworkImage(
        imageBuilder: (context, imageProvider) =>
            CircleAvatar(radius: size / 2, backgroundImage: imageProvider),
        fit: BoxFit.cover,
        height: size,
        width: size,
        imageUrl: '${BaseUrlConfig.getBaseUrl}/$imagePath',
        placeholder: (context, url) => SizedBox(
          height: size,
          width: size,
          child: const CircularProgressIndicator(strokeWidth: 1),
        ),
        errorWidget: (context, url, error) => CircleAvatar(
          radius: size / 2,
          backgroundColor: AppColors.primarySoft,
          child: const Icon(
            Icons.person_rounded,
            color: AppColors.primaryColor,
          ),
        ),
      );
    }

    return AdvancedAvatar(
      size: size,
      statusSize: 4,
      style: AppTextStyles.settingsStyle.copyWith(
        fontSize: size > 40 ? 17 : 13,
        color: Colors.white,
      ),
      name: '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim(),
      decoration: const BoxDecoration(
        color: AppColors.primaryColor,
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildUserInfoText(
    User? user, {
    bool light = false,
    bool compact = false,
  }) {
    final name = '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.settingsStyle.copyWith(
            fontSize: compact ? 12 : 14,
            color: light ? Colors.white : AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          user?.function ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.settingsStyle.copyWith(
            fontSize: compact ? 11 : 12,
            color: light ? Colors.white.withOpacity(0.62) : AppColors.grey700,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _closeDrawer(BuildContext context) {
    if (onClose != null) {
      onClose!.call();
      return;
    }

    Navigator.pop(context);
  }

  void showArchiveProjectDialog(
    String projectName,
    BuildContext context,
    int idProject,
  ) {
    Get.dialog(
      Dialog(
        elevation: 0,
        backgroundColor: Colors.black.withOpacity(0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.0)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.red,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Action irreversible !",
                    style: AppTextStyles.navMenuStyle.copyWith(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                "Vous etes sur le point d'archiver le projet \"$projectName\". "
                "Cette action est irreversible et rendra le projet accessible uniquement en lecture seule. "
                "Aucun changement ne sera possible apres l'archivage.",
                style: AppTextStyles.navMenuStyle.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                "Voulez-vous vraiment archiver ce projet ?",
                style: AppTextStyles.navMenuStyle.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 20),
              _buildDialogButtons(context, idProject),
            ],
          ),
        ),
      ),
      barrierColor: Colors.black.withOpacity(0.5),
      barrierDismissible: true,
    );
  }

  Row _buildDialogButtons(BuildContext context, int idProject) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      CustomButton(
        width: 80,
        title: 'Archiver',
        color: AppColors.danger,
        onPressed: () async {
          if (idProject <= 0) {
            Helper.showSnackBar(
              'Projet introuvable.',
              context,
              SnackBarType.error,
            );
            return;
          }

          Get.back();
          await Get.find<HomeController>().archiveProject(context, idProject);
        },
      ),
      const SizedBox(width: 10),
      CustomButton(
        width: 80,
        title: 'Annuler',
        onPressed: () {
          Get.back();
        },
      ),
    ],
  );
}
