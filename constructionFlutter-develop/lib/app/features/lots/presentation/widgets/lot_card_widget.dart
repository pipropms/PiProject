import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../core/widgets/custom_avatars_list.dart';
import '../../../../core/widgets/reserve_count_widget.dart';
import '../../data/models/lot_model.dart';

class LotCardWidget extends StatelessWidget {
  final LotModel lot;

  const LotCardWidget({required this.lot, super.key});

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(24),
    onTap: () {
      Get.toNamed(AppRoutes.LOT, arguments: {'lotModel': lot});
    },
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.view_module_rounded,
                  color: AppColors.primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _buildProjectRow()),
              const Icon(Icons.chevron_right_rounded, color: AppColors.grey600),
            ],
          ),
          if ((lot.description ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              lot.description ?? '',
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

        ],
      ),
    ),
  );

  Widget _buildProjectRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        lot.name ?? '',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.cardStyle.copyWith(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Lot de chantier',
        style: AppTextStyles.cardStyle.copyWith(
          color: AppColors.grey700,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  Widget _buildInfoChip(IconData icon, String text) => Container(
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

  Widget _buildReserveWidget() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: ReserveCountWidget(countOfReserve: lot.countofReserve ?? 0),
      ),
      _buildAvatarStack(),
    ],
  );

  Widget _buildAvatarStack() {
    final avatars =
        lot.userProjects?.where((role) => role.user != null).map((role) {
          final user = role.user!;

          return CustomAvatar(
            firstname: user.firstname,
            lastname: user.lastname,
            path: user.image?.path,
            radius: 10,
          );
        }).toList() ??
        [];

    return AvatarRow(avatars: avatars);
  }
}
