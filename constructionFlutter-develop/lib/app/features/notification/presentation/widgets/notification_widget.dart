import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../data/models/notification.dart';
import '../../notification.dart';

class NotificationWidget extends StatelessWidget {
  final NotificationModel notificationModel;

  const NotificationWidget({required this.notificationModel, super.key});

  @override
  Widget build(BuildContext context) {
    final NotificationController notificationController =
        Get.find<NotificationController>();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white,
        border: Border.all(color: AppColors.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProjectRow(context),
          const SizedBox(height: 10),
          _bodyWidget(context, notificationController),
        ],
      ),
    );
  }

  Widget _buildProjectRow(BuildContext context) => Row(
    children: [
      Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.notifications_active_rounded,
          color: AppColors.primaryColor,
          size: 22,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          'Notification',
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      _buildStatusPill(),
    ],
  );

  Widget _bodyWidget(
    BuildContext context,
    NotificationController notificationController,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        notificationModel.message ?? '',
        style: AppTextStyles.activityCardStyle.copyWith(
          color: AppColors.grey700,
          fontSize: 13,
          height: 1.35,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 12),
      _buildActionButtons(context, notificationController),
      const SizedBox(height: 10),
      Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            color: AppColors.grey600,
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            timeago.format(notificationModel.createdAt!, locale: 'fr'),
            style: AppTextStyles.activityCardStyle.copyWith(
              color: AppColors.grey600,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _buildStatusPill() {
    final status = notificationModel.status;
    if (status == 'info') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xffE0F2FE),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          'Nouveau',
          style: AppTextStyles.cardStyle.copyWith(
            color: const Color(0xff0284C7),
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    if (status != 'accepted' && status != 'rejected') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          'En attente',
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.primaryColor,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    final accepted = status == 'accepted';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accepted ? const Color(0xffDCFCE7) : const Color(0xffFEE2E2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        accepted ? 'Accepte' : 'Refuse',
        style: AppTextStyles.cardStyle.copyWith(
          color: accepted ? AppColors.success : AppColors.danger,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    NotificationController notificationController,
  ) {
    if (notificationModel.status == 'accepted' ||
        notificationModel.status == 'rejected' ||
        notificationModel.status == 'info') {
      return const SizedBox.shrink();
    }

    switch (notificationModel.entity) {
      case 'project':
        return Row(
          children: [
            Expanded(
              child: CustomButton(
                hasBorder: true,
                color: Colors.white,
                title: 'Refuser',
                onPressed: () {
                  notificationController.rejectProjectInvite(
                    notificationModel.entityId!,
                    context,
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CustomButton(
                title: 'Accepter',
                onPressed: () {
                  notificationController.acceptProjectInvite(
                    notificationModel.entityId!,
                    context,
                  );
                },
              ),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
