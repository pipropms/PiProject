import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../data/models/control_rapport_model.dart';
import '../manager/controllers/rapport_event_controller.dart';

class EventRapportCard extends StatelessWidget {
  final EventRapportModel pv;

  const EventRapportCard({required this.pv, super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final result = await Get.toNamed(
          AppRoutes.DETAILS_RE,
          arguments: {'pvModel': pv},
        );

        if (result == true && Get.isRegistered<RapportEventController>()) {
          await Get.find<RapportEventController>().getAllPvByEventId();
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.greyCard,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProjectRow(),
            const SizedBox(height: 12),
            attendanceBuild(),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderGrey),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            color: AppColors.primaryColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pv.nom ?? 'Rapport',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                pv.zone?.isNotEmpty == true ? pv.zone! : 'Zone non définie',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w400,
                  color: AppColors.grey700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.grey700,
        ),
      ],
    );
  }

  Widget attendanceBuild() {
    final int objections = pv.listObjections?.length ?? 0;
    final int files = pv.parcourir.length;
    final int participants = pv.pvUsers?.length ?? 0;

    final currentUserId = injector<HiveHelper>().getUser()?.id;
    final currentUserPv = pv.pvUsers?.firstWhereOrNull(
      (element) => element.userId == currentUserId,
    );
    final bool isPresent =
        currentUserPv?.statut?.trim().toLowerCase() == 'present';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _infoChip(
          icon: isPresent
              ? Icons.check_circle_outline_rounded
              : Icons.cancel_outlined,
          label: isPresent ? 'Présent' : 'Absent',
          fg: isPresent ? AppColors.success : const Color(0xffEF4444),
          iconColor:
              isPresent ? AppColors.success : const Color(0xffEF4444),
          bg: isPresent ? const Color(0xffDCFCE7) : const Color(0xffFEE2E2),
        ),
        _infoChip(
          icon: Icons.place_outlined,
          label: pv.zone?.isNotEmpty == true ? pv.zone! : 'Zone -',
        ),
        _infoChip(
          icon: Icons.report_gmailerrorred_outlined,
          label: 'Objections: $objections',
        ),
        _infoChip(
          icon: Icons.attach_file_outlined,
          label: 'Fichiers: $files',
        ),
        _infoChip(
          icon: Icons.group_outlined,
          label: 'Participants: $participants',
        ),
      ],
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String label,
    Color? fg,
    Color? bg,
    Color? iconColor,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 180),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg ?? AppColors.grey100,
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: iconColor ?? AppColors.grey700,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: AppTextStyles.cardStyle.copyWith(
                  color: fg ?? AppColors.grey700,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
