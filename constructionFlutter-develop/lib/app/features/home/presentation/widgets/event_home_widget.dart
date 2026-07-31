import 'package:constructionflutter/app/core/widgets/empty_data_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../events/data/models/event_model.dart';
import '../../../events/presentation/manager/controllers/event_controller.dart';

class EventHomeWidget extends StatelessWidget {
  const EventHomeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EventController>();

    return controller.obx(
      (data) => _buildDataWidget(data ?? [], controller),
      onLoading: const Center(child: LoadingWidget()),
      onEmpty: const Center(
        child: EmptyDataMessage(title: 'Aucun événement actuellement.'),
      ),
      onError: (error) =>
          Center(child: Text(error ?? 'Une erreur est survenue')),
    );
  }

Widget _buildDataWidget(List<EventModel> data, EventController controller) {
  if (data.isEmpty) {
    return const Center(
      child: EmptyDataMessage(title: 'Aucun événement actuellement.'),
    );
  }

  return ListView.separated(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: data.length,
    itemBuilder: (context, index) {
      final event = data[index];
      return _HomeEventCard(eventModel: event);
    },
    separatorBuilder: (context, index) => const SizedBox(height: 8),
  );
}
}

class _HomeEventCard extends StatelessWidget {
  const _HomeEventCard({required this.eventModel});

  final EventModel eventModel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        final EventModel? event = await Get.find<EventController>()
            .getEventById(eventModel.id ?? -1, context);
        Get.find<EventController>().idEvent = event?.id;
        Get.find<EventController>().nameEvent = event?.name;

        await Get.toNamed(AppRoutes.EVENT, arguments: {'eventModel': event});
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.event_note_rounded,
                color: AppColors.primaryColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                eventModel.name ?? 'Evenement sans nom',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _infoChip(Icons.add, _eventDate),
                const SizedBox(height: 6),
                _infoChip(Icons.access_time_rounded, _eventTime),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _infoChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.constructionGrey,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.primaryColor, size: 14),
        const SizedBox(width: 5),
        Text(
          text,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.grey700,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  String get _eventDate {
    final parsed = DateTime.tryParse(eventModel.date ?? '');
    if (parsed == null) return eventModel.date ?? '--';
    return Helper.formatDate(parsed);
  }

  String get _eventTime =>
      '${eventModel.startHour ?? '--:--'} - ${eventModel.endHour ?? '--:--'}';
}
