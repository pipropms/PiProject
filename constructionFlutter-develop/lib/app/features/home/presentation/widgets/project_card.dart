import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../core/widgets/custom_avatars_list.dart';
import '../../../../core/widgets/reserve_count_widget.dart';
import '../../home.dart';

class CustomProjectCard extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback? onDelete;
  final VoidCallback? onUpdate;

  const CustomProjectCard({
    required this.project,
    super.key,
    this.onDelete,
    this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final bool isActive = project.isActive ?? true;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () async {
        if (isActive) {
          final homeController = Get.find<HomeController>();
          homeController.selectedItem.value = 0;
          homeController.selectedIdProject = project.id ?? 0;
          homeController.projectModel.value = project;
          await homeController.getProjectNameAndPermissions();
          await Get.toNamed(
            AppRoutes.PROJECT,
            arguments: {'projectModel': project},
          );
        }
      },
      child: Opacity(
        opacity: isActive ? 1.0 : 0.62,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderGrey),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProjectIcon(),
                  const SizedBox(width: 12),
                  Expanded(child: _buildProjectTitle(isActive)),
                  const SizedBox(width: 8),
                  _buildStatusBadge(isActive),
                ],
              ),
              if ((project.description ?? '').isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  project.description ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.grey700,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildMetaChip(
                    Icons.place_rounded,
                    (project.localisation ?? '').isEmpty
                        ? 'Localisation non definie'
                        : project.localisation ?? '',
                  ),
                  _buildMetaChip(
                    Icons.payments_rounded,
                    '${Helper.formatWithPeriods((project.budget ?? 0).toString())} TND',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: ReserveCountWidget(countOfReserve: project.countofReserve ?? 0)),
                  _buildAvatarStack(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectIcon() => Container(
        height: 48,
        width: 48,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.apartment_rounded,
          color: AppColors.primaryColor,
          size: 25,
        ),
      );

  Widget _buildProjectTitle(bool isActive) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            project.name ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isActive ? 'Ouvrir le chantier' : 'Projet archive',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardStyle.copyWith(
              color: isActive ? AppColors.grey700 : AppColors.danger,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );

  Widget _buildStatusBadge(bool isActive) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xffDCFCE7) : const Color(0xffFEE2E2),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          isActive ? 'Actif' : 'Archive',
          style: AppTextStyles.cardStyle.copyWith(
            color: isActive ? AppColors.success : AppColors.danger,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _buildMetaChip(IconData icon, String text) => Container(
        constraints: const BoxConstraints(maxWidth: 230),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.constructionGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primaryColor, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.grey700,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildAvatarStack() {
    final avatars = project.userProjects?.where((role) => role.user != null).map((role) {
          final user = role.user;

          return CustomAvatar(
            firstname: user?.firstname,
            lastname: user?.lastname,
            path: user?.image?.path,
            radius: 10,
          );
        }).toList() ??
        [];

    return AvatarRow(avatars: avatars);
  }
}
