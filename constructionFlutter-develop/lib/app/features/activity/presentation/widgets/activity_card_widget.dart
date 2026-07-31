import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../../core/enums/enums.dart';
import '../../../home/domain/services/permission_service.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/activity.dart';
import '../manager/controllers/activity_controller.dart';

class ActivityCardWidget extends StatefulWidget {
  final ActivityModel activityModel;

  const ActivityCardWidget({required this.activityModel, super.key});

  @override
  State<ActivityCardWidget> createState() => _ActivityCardWidgetState();
}

class _ActivityCardWidgetState extends State<ActivityCardWidget> {
  bool _expanded = false;

  DataStatus? _parseStatus(String? raw) {
    if (raw == null) return null;
    final normalized = raw.toLowerCase().trim();
    if (normalized.contains('non') && normalized.contains('trait')) {
      return DataStatus.untreated;
    }
    if (normalized.contains('conform') && !normalized.contains('non')) {
      return DataStatus.compliant;
    }
    if (normalized.contains('non') && normalized.contains('conform')) {
      return DataStatus.nonCompliant;
    }
    return DataStatusUtils.fromStringToDataStatus(normalized);
  }

  String _statusLabel(DataStatus? status) {
    switch (status) {
      case DataStatus.compliant:
        return 'Conforme';
      case DataStatus.nonCompliant:
        return 'Non conforme';
      case DataStatus.untreated:
        return 'Non traité';
      default:
        return 'Inconnu';
    }
  }

  Color _statusColor(DataStatus? status) {
    switch (status) {
      case DataStatus.compliant:
        return AppColors.success;
      case DataStatus.nonCompliant:
        return AppColors.danger;
      case DataStatus.untreated:
        return AppColors.warning;
      default:
        return AppColors.grey600;
    }
  }

  IconData _statusIcon(DataStatus? status) {
    switch (status) {
      case DataStatus.compliant:
        return Icons.check_circle_outline;
      case DataStatus.nonCompliant:
        return Icons.cancel_outlined;
      case DataStatus.untreated:
        return Icons.pending_outlined;
      default:
        return Icons.help_outline;
    }
  }

  Map<DataStatus?, int> _buildStatusCounts() {
    final counts = <DataStatus?, int>{};
    for (final control in widget.activityModel.taskControls ?? []) {
      final status = _parseStatus(control.status);
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) => Container(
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 10),
                    _buildDescription(),
                    const SizedBox(height: 12),
                    _buildStatusCountsRow(),
                    if (_expanded) ...[
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: AppColors.grey200),
                      const SizedBox(height: 14),
                      _buildControlActivitiesList(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _buildHeader() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_turned_in_outlined,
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
                  widget.activityModel.name ?? 'Activité sans nom',
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if ((widget.activityModel.lotName).isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.activityModel.lotName,
                    style: AppTextStyles.cardStyle.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AnimatedRotation(
            turns: _expanded ? 0.5 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.expand_more_rounded,
                color: AppColors.grey600,
                size: 20,
              ),
            ),
          ),
        ],
      );

  Widget _buildDescription() {
    final desc = widget.activityModel.description?.trim();
    if (desc == null || desc.isEmpty) return const SizedBox.shrink();
    return Text(
      desc,
      style: AppTextStyles.cardStyle.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.grey700,
        height: 1.35,
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildStatusCountsRow() {
    final counts = _buildStatusCounts();
    final total = widget.activityModel.taskControls?.length ?? 0;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildCountChip(
          Icons.list_alt_rounded,
          '$total',
          'Total',
          AppColors.grey800,
        ),
        if (counts[DataStatus.untreated] != null)
          _buildCountChip(
            Icons.pending_outlined,
            '${counts[DataStatus.untreated]}',
            'Non traité',
            AppColors.warning,
          ),
        if (counts[DataStatus.compliant] != null)
          _buildCountChip(
            Icons.check_circle_outline,
            '${counts[DataStatus.compliant]}',
            'Conforme',
            AppColors.success,
          ),
        if (counts[DataStatus.nonCompliant] != null)
          _buildCountChip(
            Icons.cancel_outlined,
            '${counts[DataStatus.nonCompliant]}',
            'Non conforme',
            AppColors.danger,
          ),
      ],
    );
  }

  Widget _buildCountChip(
    IconData icon,
    String count,
    String label,
    Color color,
  ) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              count,
              style: AppTextStyles.cardStyle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.cardStyle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color.withOpacity(0.9),
              ),
            ),
          ],
        ),
      );

  Widget _buildControlActivitiesList(BuildContext context) {
    final controls = widget.activityModel.taskControls ?? [];
    if (controls.isEmpty) {
      return Text(
        'Aucune activité de contrôle',
        style: AppTextStyles.cardStyle.copyWith(
          color: AppColors.grey600,
          fontSize: 13,
        ),
      );
    }

    final canUpdate = PermissionService(Get.find<HomeController>().permissionModel)
        .hasPermission('activity_update');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Activités de contrôle',
              style: AppTextStyles.cardStyle.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.grey800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...controls.map((control) => _buildControlTile(control, canUpdate, context)),
      ],
    );
  }

  Widget _buildControlTile(
    TaskActivity control,
    bool canUpdate,
    BuildContext context,
  ) {
    final status = _parseStatus(control.status);
    final color = _statusColor(status);
    final label = control.taskControl?.name ??
        control.taskControl?.description ??
        control.description ??
        'Contrôle sans nom';
    final observation = control.description?.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.greyCard,
        borderRadius: BorderRadius.circular(AppBorderRadius.small),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _statusIcon(status),
                  color: color,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.cardStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.grey800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _statusLabel(status),
                        style: AppTextStyles.cardStyle.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (canUpdate)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _showStatusPicker(context, control),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit_note_rounded,
                      color: AppColors.primaryColor,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
          if (observation != null && observation.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppColors.grey200),
            const SizedBox(height: 8),
            Text(
              'Observation :',
              style: AppTextStyles.cardStyle.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.grey700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              observation,
              style: AppTextStyles.cardStyle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.grey600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showStatusPicker(BuildContext context, TaskActivity control) {
    final statuses = [
      DataStatus.untreated,
      DataStatus.compliant,
      DataStatus.nonCompliant,
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Modifier le statut',
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              ...statuses.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final statusStr = DataStatusUtils.fromDataStatusToString(s);
                    if (statusStr != null && control.id != null) {
                      await Get.find<ActivityController>()
                          .updateControlActivityStatus(
                        controlActivityId: control.id!,
                        status: statusStr,
                        context: context,
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor(s).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _statusColor(s).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _statusIcon(s),
                          color: _statusColor(s),
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _statusLabel(s),
                          style: AppTextStyles.cardStyle.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _statusColor(s),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
