import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../config/config.dart';
import '../../../../core/enums/enums.dart';
import '../../data/models/event_model.dart';
import 'task_card_widget.dart';

class ActivityCard extends StatefulWidget {
  final Task task;

  const ActivityCard({
    required this.task,
    super.key,
  });

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = true;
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
              onTapDown: (_) {
                _animationController.forward();
                HapticFeedback.lightImpact();
              },
              onTapUp: (_) {
                _animationController.reverse();
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              borderRadius: BorderRadius.circular(24),
              onTapCancel: () {
                _animationController.reverse();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                constraints: const BoxConstraints(minHeight: 124),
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
                    _buildHeader(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTaskStatusRow(),
                          if (_isExpanded) ...[
                            const SizedBox(height: 16),
                            const Divider(
                              height: 1,
                              color: AppColors.borderGrey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Controles',
                              style: AppTextStyles.cardStyle.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...widget.task.taskControls
                                .map(
                                  (taskControl) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: TaskCard(
                                      title: taskControl.name ?? '',
                                      state: DataStatusUtils
                                          .fromStringToDataStatus(
                                        taskControl.status ?? '',
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _buildHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.assignment_rounded,
                color: AppColors.primaryColor,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.task.task?.name ?? '',
                style: AppTextStyles.cardStyle.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.ink,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
            const SizedBox(width: 8),
            AnimatedRotation(
              turns: _isExpanded ? 0.0 : 0.5,
              duration: const Duration(milliseconds: 260),
              child: Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  color: AppColors.constructionGrey,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: AppColors.grey600,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildTaskStatusRow() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.constructionGrey,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: _buildTaskStatus(
                  DataStatus.untreated,
                  widget.task.taskControlCounts?.notTraited ?? 0,
                ),
              ),
              _buildVerticalDivider(),
              Expanded(
                child: _buildTaskStatus(
                  DataStatus.compliant,
                  widget.task.taskControlCounts?.conforme ?? 0,
                ),
              ),
              _buildVerticalDivider(),
              Expanded(
                child: _buildTaskStatus(
                  DataStatus.nonCompliant,
                  widget.task.taskControlCounts?.notConforme ?? 0,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildVerticalDivider() => Container(
        height: 28,
        width: 1,
        color: AppColors.borderGrey,
      );

  Widget _buildTaskStatus(DataStatus state, int nbrOfTask) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (state) {
      case DataStatus.compliant:
        statusText = 'Conforme';
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      case DataStatus.nonCompliant:
        statusText = 'Non conforme';
        statusColor = AppColors.danger;
        statusIcon = Icons.cancel_outlined;
        break;
      case DataStatus.untreated:
        statusText = 'Non traite';
        statusColor = AppColors.grey700;
        statusIcon = Icons.pending_outlined;
        break;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(statusIcon, color: statusColor, size: 17),
        ),
        const SizedBox(height: 7),
        Text(
          nbrOfTask.toString(),
          textAlign: TextAlign.center,
          style: AppTextStyles.cardStyle.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: statusColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          statusText,
          textAlign: TextAlign.center,
          style: AppTextStyles.cardStyle.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 10,
            color: AppColors.grey700,
          ),
        ),
      ],
    );
  }
}
