import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../data/models/event_model.dart';
import '../manager/controllers/event_controller.dart';

class EventPreviewScreen extends StatelessWidget {
  final EventModel eventModel;

  const EventPreviewScreen({required this.eventModel, super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEventPreview(context),
          const SizedBox(height: 16),
          _buildActivityList(),
        ],
      ),
    ),
  );

  Widget _buildEventPreview(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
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
            _iconBubble(Icons.info_outline_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Aperçu',
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ),
            _editButton(context),
          ],
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 420;
            final items = [
              _InfoItem(
                icon: Icons.title_rounded,
                label: 'Nom',
                value: eventModel.name ?? '',
              ),
              _InfoItem(
                icon: Icons.add,
                label: 'Date',
                value: _eventDate,
              ),
              _InfoItem(
                icon: Icons.schedule_rounded,
                label: 'Heure',
                value:
                    '${eventModel.startHour ?? ''}'
                    '${eventModel.endHour != null ? ' - ${eventModel.endHour}' : ''}',
              ),
              _InfoItem(
                icon: Icons.location_on_outlined,
                label: 'Localisation',
                value: eventModel.zone ?? '',
              ),
              _InfoItem(
                icon: Icons.notes_rounded,
                label: 'Description',
                value: eventModel.description ?? '',
                fullWidth: true,
              ),
            ];

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: items
                  .map(
                    (item) => SizedBox(
                      width: item.fullWidth || !isWide
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 12) / 2,
                      child: _infoTile(item),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    ),
  );

  Widget _editButton(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () async {
      final updated = await Get.toNamed(
        AppRoutes.ADD_EVENT,
        arguments: {'isUpdate': true, 'eventModel': eventModel},
      );

      if (updated == true && eventModel.id != null && context.mounted) {
        await Get.find<EventController>().getEventById(eventModel.id!, context);
      }
    },
    child: Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.edit_outlined, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            'Modifier',
            style: AppTextStyles.cardStyle.copyWith(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _infoTile(_InfoItem item) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.constructionGrey,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderGrey),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item.icon, color: AppColors.primaryColor, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.value.isNotEmpty ? item.value : 'Non défini',
                maxLines: item.fullWidth ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey700,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildActivityList() {
    final activities = eventModel.activities;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
              _iconBubble(Icons.checklist_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Liste des Activités',
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (activities == null || activities.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  "Pas d'activités",
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 13,
                    color: AppColors.grey700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ...activities.map(
              (activity) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildActivityCard(activity),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(ActivityElement eventActivity) {
    final name = eventActivity.activity?.name ?? '';
    final description = eventActivity.activity?.description ?? '';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Get.toNamed(
        AppRoutes.PROCESS_VERBAL_DETAIL,
        arguments: eventActivity,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _iconBubble(_activityIcon(name)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardStyle.copyWith(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardStyle.copyWith(
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                          height: 1.35,
                          color: AppColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: AppColors.constructionGrey,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: AppColors.borderGrey),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.grey700,
                    size: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildTaskStatus(
                  DataStatus.untreated,
                  eventActivity.statusCounts?.notTraited ?? 0,
                ),
                _buildTaskStatus(
                  DataStatus.compliant,
                  eventActivity.statusCounts?.conforme ?? 0,
                ),
                _buildTaskStatus(
                  DataStatus.nonCompliant,
                  eventActivity.statusCounts?.notConforme ?? 0,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBubble(IconData icon) => Container(
    height: 42,
    width: 42,
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(icon, color: AppColors.primaryColor, size: 21),
  );

  IconData _activityIcon(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('assainissement')) {
      return Icons.water_drop_outlined;
    }
    if (normalized.contains('coffrage')) {
      return Icons.foundation_rounded;
    }
    if (normalized.contains('ferraillage')) {
      return Icons.grid_on_rounded;
    }
    return Icons.engineering_outlined;
  }

  Widget _buildTaskStatus(DataStatus state, int nbrOfTask) {
    Color statusColor;
    Color backgroundColor;
    String statusText;
    IconData statusIcon;

    switch (state) {
      case DataStatus.compliant:
        statusText = 'Conforme';
        statusColor = AppColors.success;
        backgroundColor = AppColors.success.withOpacity(0.12);
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      case DataStatus.nonCompliant:
        statusText = 'Non conforme';
        statusColor = AppColors.danger;
        backgroundColor = AppColors.danger.withOpacity(0.12);
        statusIcon = Icons.cancel_outlined;
        break;
      case DataStatus.untreated:
        statusText = 'Non traité';
        statusColor = AppColors.grey700;
        backgroundColor = const Color(0xffF4F4F5);
        statusIcon = Icons.pending_outlined;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, color: statusColor, size: 15),
          const SizedBox(width: 5),
          Text(
            '$nbrOfTask',
            style: AppTextStyles.cardStyle.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: AppTextStyles.cardStyle.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }

  String get _eventDate {
    final rawDate = eventModel.date;
    if (rawDate == null || rawDate.isEmpty) {
      return 'Date non disponible';
    }

    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) {
      return rawDate;
    }

    return Helper.formatDateEvent(parsed);
  }
}

class _InfoItem {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
    this.fullWidth = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool fullWidth;
}
