import 'package:flutter/material.dart';

import '../../../../config/config.dart';
import '../../../../core/enums/enums.dart';

class TaskCard extends StatefulWidget {
  final String title;
  final DataStatus? state;

  const TaskCard({
    required this.title,
    required this.state,
    super.key,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  bool _isExpanded = true;
  DataStatus? selectedStatus;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.constructionGrey,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGrey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTitleContainer(),
              if (_isExpanded) ...[
                const SizedBox(height: 12),
                Text(
                  'Document de reference',
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 12,
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildButton('Non traite', DataStatus.untreated),
                    _buildButton('Conforme', DataStatus.compliant),
                    _buildButton('Non conforme', DataStatus.nonCompliant),
                  ],
                ),
              ],
            ],
          ),
        ),
      );

  Widget _buildButton(String buttonText, DataStatus status) {
    final bool isSelected = widget.state == status;
    final Color color = isSelected ? _getColor(status) : AppColors.grey600;
    final Color bgColor =
        isSelected ? _getColor(status).withOpacity(0.12) : Colors.white;
    final Color borderColor =
        isSelected ? _getColor(status).withOpacity(0.32) : AppColors.borderGrey;

    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () {
        setState(() {
          selectedStatus = isSelected ? null : status;
        });
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Text(
            buttonText,
            style: AppTextStyles.cardStyle.copyWith(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Color _getColor(DataStatus status) {
    switch (status) {
      case DataStatus.untreated:
        return AppColors.grey700;
      case DataStatus.compliant:
        return AppColors.success;
      case DataStatus.nonCompliant:
        return AppColors.danger;
    }
  }

  Widget _buildTitleContainer() {
    String statusText;
    Color statusColor;
    switch (widget.state) {
      case DataStatus.compliant:
        statusText = 'Conforme';
        statusColor = AppColors.success;
        break;
      case DataStatus.nonCompliant:
        statusText = 'Non conforme';
        statusColor = AppColors.danger;
        break;
      case DataStatus.untreated:
        statusText = 'Non traite';
        statusColor = AppColors.grey700;
        break;
      case null:
        statusText = '';
        statusColor = AppColors.grey700;
        break;
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            widget.title,
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        const SizedBox(width: 8),
        if (statusText.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              statusText,
              style: AppTextStyles.cardStyle.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 10,
                color: statusColor,
              ),
            ),
          ),
        const SizedBox(width: 4),
        Icon(
          _isExpanded
              ? Icons.keyboard_arrow_up_rounded
              : Icons.keyboard_arrow_down_rounded,
          color: AppColors.grey600,
        ),
      ],
    );
  }
}
