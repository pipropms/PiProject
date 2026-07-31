import 'package:badges/badges.dart' as badges;
import 'package:constructionflutter/app/core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../config/config.dart';
import '../../features/notification/notification.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isMainMenu;
  final String? title;
  final VoidCallback? backButtonCallback;
  final VoidCallback? onMenuPressed;
  final GlobalKey<ScaffoldState> scaffoldKey;
  final bool premiumButtons;

  const CustomAppBar({
    required this.scaffoldKey,
    this.isMainMenu = false,
    this.premiumButtons = false,
    super.key,
    this.title,
    this.backButtonCallback,
    this.onMenuPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.constructionGrey,
      elevation: 0,
      toolbarHeight: preferredSize.height,
      leadingWidth: 68,
      leading: isMainMenu ? _buildMainMenuLeading() : _buildBackButtonLeading(),
      titleSpacing: 2,
      title: isMainMenu ? _buildMainMenuTitle() : _buildBackTitle(),
      automaticallyImplyLeading: false,
      actions: isMainMenu
          ? [
              _buildNotificationIcon(),
              const SizedBox(width: 8),
              _buildSettingsIcon(),
              const SizedBox(width: 16),
            ]
          : const [
              SizedBox(width: 16),
            ],
    );
  }

  Widget _buildMainMenuLeading() => Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _buildIconButton(
            icon: Icons.menu_rounded,
            onTap: onMenuPressed ?? _openDrawer,
          ),
        ),
      );

  Widget _buildMainMenuTitle() => Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              getImagePath(title ?? ''),
              height: 22,
              width: 22,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title ?? '',
              style: AppTextStyles.appBarStyle.copyWith(
                color: AppColors.ink,
                height: 1,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      );

  Widget _buildBackButtonLeading() => Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: _buildIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () {
              Get.back();
              backButtonCallback?.call();
            },
          ),
        ),
      );

  Widget _buildBackTitle() => Text(
        title ?? '',
        style: AppTextStyles.appBarStyle.copyWith(
          color: AppColors.ink,
          height: 1,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );

  Widget _buildNotificationIcon() => Tooltip(
        message: 'Notifications',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (Get.isRegistered<NotificationController>()) {
              Get.find<NotificationController>().getAllNotificationByUserId();
            }

            Get.toNamed(AppRoutes.NOTIFICATION);
          },
          child: Get.isRegistered<NotificationController>()
              ? badges.Badge(
                  position: badges.BadgePosition.topEnd(top: -4, end: -5),
                  badgeContent: Obx(
                    () => Text(
                      Get.find<NotificationController>().nbNotifications.value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                      ),
                    ),
                  ),
                  child: _buildStaticIcon(Icons.notifications_none_rounded),
                )
              : _buildStaticIcon(Icons.notifications_none_rounded),
        ),
      );

  Widget _buildSettingsIcon() => Tooltip(
        message: 'Parametres',
        child: _buildIconButton(
          icon: Icons.tune_rounded,
          onTap: onMenuPressed ?? _openDrawer,
        ),
      );

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: _buildStaticIcon(icon),
      );

  Widget _buildStaticIcon(IconData icon) => Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: premiumButtons ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: premiumButtons
                ? AppColors.primaryColor.withOpacity(0.2)
                : AppColors.borderGrey,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: premiumButtons ? AppColors.primaryColor : AppColors.ink,
          size: 21,
        ),
      );

  void _openDrawer() {
    scaffoldKey.currentState?.openEndDrawer();
  }

  @override
  Size get preferredSize => const Size.fromHeight(72);
}

/// Returns the appropriate image path based on the title.
String getImagePath(String title) {
  switch (title) {
    case 'Acceuil':
    case 'Accueil':
      return AppImages.homeIcon;
    default:
      return AppImages.moreIcon;
  }
}
