import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../config/app_raduis.dart';
import '../../../../config/base_url_config.dart';
import '../../../../core/widgets/pdf_view_widget.dart';
import '../../data/models/taskControl_model.dart';

class ReferenceItemWidget extends StatelessWidget {
  final ControlTaskModel referenceItem;
  final VoidCallback? onTap;

  const ReferenceItemWidget({Key? key, required this.referenceItem, this.onTap})
    : super(key: key);

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppBorderRadius.small),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          spreadRadius: 1,
          blurRadius: 5,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: InkWell(
      onTap: onTap ?? () => _openReference(context),
      borderRadius: BorderRadius.circular(AppBorderRadius.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document icon header
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppBorderRadius.small),
                topRight: Radius.circular(AppBorderRadius.small),
              ),
            ),
            child: Center(
              child: Icon(
                Icons.description_outlined,
                size: 60,
                color: AppColors.primaryColor,
              ),
            ),
          ),

          // Content section
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  referenceItem.name ?? 'Sans titre',
                  style: AppTextStyles.cardStyle.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Description
                if (referenceItem.description != null &&
                    referenceItem.description!.isNotEmpty) ...[
                  Text(
                    referenceItem.description!,
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.grey,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                ],

                // Task ID info
                if (referenceItem.taskId != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.task_alt,
                        size: 14,
                        color: AppColors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tâche #${referenceItem.taskId}',
                        style: AppTextStyles.cardStyle.copyWith(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  void _openReference(BuildContext context) {
    final path = referenceItem.referencePath?.trim();
    if (path == null || path.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Document introuvable')));
      return;
    }

    Get.to(() => PDFViewer(pdfUrl: _referenceUrl(path)));
  }

  String _referenceUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    final baseUrl = BaseUrlConfig.getBaseUrl;
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;

    return '$normalizedBase/$normalizedPath';
  }
}
