import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../core/widgets/custom_avatars_list.dart';
import '../../data/models/event_model.dart';
import '../manager/controllers/event_controller.dart';

class EventCardWidget extends StatefulWidget {
  final EventModel eventModel;

  const EventCardWidget({required this.eventModel, super.key});

  @override
  State<EventCardWidget> createState() => _EventCardWidgetState();
}

class _EventCardWidgetState extends State<EventCardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.985).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) => Transform.scale(
            scale: _scaleAnimation.value,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTapDown: (_) {
                _animationController.forward();
                HapticFeedback.lightImpact();
              },
              onTapUp: (_) async {
                _animationController.reverse();
                final EventModel? event =
                    await Get.find<EventController>().getEventById(
                  widget.eventModel.id ?? -1,
                  context,
                );
                Get.find<EventController>().idEvent = event?.id;
                Get.find<EventController>().nameEvent = event?.name;

                await Get.toNamed(
                  AppRoutes.EVENT,
                  arguments: {'eventModel': event},
                );
              },
              onTapCancel: () {
                _animationController.reverse();
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: Colors.white,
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
                    _buildEventHeader(),
                    const SizedBox(height: 14),
                    _bodyWidget(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _buildEventHeader() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.event_note_rounded,
              color: AppColors.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.eventModel.name ?? 'Evenement sans nom',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.eventModel.project?.name != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.eventModel.project?.name ?? '',
                    style: AppTextStyles.reserveCardStyle.copyWith(
                      color: AppColors.grey700,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildDateEvent(),
        ],
      );

  Widget _buildDurationBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          widget.eventModel.duration ?? '',
          style: AppTextStyles.reserveCardStyle.copyWith(
            color: AppColors.primaryColor,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      );

  Widget _buildDateEvent() {
    final DateTime eventDate =
        DateTime.tryParse(widget.eventModel.date ?? '') ?? DateTime.now();
    final String formattedDate = Helper.formatDateEvent(eventDate);
    final bool isToday = _isToday(eventDate);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primaryColor : AppColors.constructionGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isToday ? Icons.add : Icons.add,
            color: isToday ? Colors.white : AppColors.primaryColor,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            formattedDate,
            style: AppTextStyles.cardStyle.copyWith(
              color: isToday ? Colors.white : AppColors.grey700,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  Widget _bodyWidget() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoChip(
                Icons.access_time_rounded,
                '${widget.eventModel.startHour ?? "--:--"} - ${widget.eventModel.endHour ?? "--:--"}',
              ),
              if (widget.eventModel.duration != null) _buildDurationBadge(),
              if (widget.eventModel.zone != null &&
                  widget.eventModel.zone!.isNotEmpty)
                _buildInfoChip(Icons.place_rounded, widget.eventModel.zone!),
            ],
          ),
          if (widget.eventModel.description != null &&
              widget.eventModel.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              widget.eventModel.description!,
              style: AppTextStyles.cardStyle.copyWith(
                color: AppColors.grey700,
                fontWeight: FontWeight.w500,
                fontSize: 13,
                height: 1.35,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.borderGrey.withOpacity(0.8)),
          const SizedBox(height: 14),
          _buildParticipantsSection(),
        ],
      );

  Widget _buildInfoChip(IconData icon, String text) => Container(
        constraints: const BoxConstraints(maxWidth: 240),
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
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.grey700,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );

  Widget _buildParticipantsSection() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.people_alt_rounded,
                color: AppColors.primaryColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Participants',
                style: AppTextStyles.cardStyle.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          _buildAvatarStack(),
        ],
      );

  Widget _buildAvatarStack() {
    final avatars = widget.eventModel.eventUsers
            ?.where((role) => role.user != null)
            .map((role) {
          final user = role.user!;

          return CustomAvatar(
            firstname: user.firstname,
            lastname: user.lastname,
            path: user.image?.path,
            radius: 10,
          );
        }).toList() ??
        [];

    return avatars.isEmpty
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.constructionGrey,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Aucun',
              style: AppTextStyles.reserveCardStyle.copyWith(
                color: AppColors.grey600,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : AvatarRow(
            avatars: avatars,
            avatarSize: 28.0,
            infoWidgetSize: 28.0,
            infoWidgetColor: AppColors.primaryColor,
          );
  }
}
