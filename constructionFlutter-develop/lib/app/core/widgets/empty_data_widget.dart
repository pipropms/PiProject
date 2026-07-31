import 'package:constructionflutter/app/config/app_text_styles.dart';
import 'package:flutter/material.dart';

import '../../config/app_colors.dart';

class EmptyDataMessage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? imagePath;
  final IconData? icon;
  final double imageSize;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;

  const EmptyDataMessage({
    super.key,
    required this.title,
    this.subtitle,
    this.imagePath,
    this.icon,
    this.imageSize = 120,
    this.action,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 24,
    this.backgroundColor = Colors.white,
  });

  bool get _hasImage => imagePath != null && imagePath!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(color: AppColors.borderGrey),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _hasImage ? _buildImage(context) : _fallbackIcon(context),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: AppTextStyles.emptyDataMessage.copyWith(
                      color: AppColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      subtitle!,
                      style: AppTextStyles.emptyDataMessage.copyWith(
                        color: AppColors.grey700,
                        fontSize: 12,
                        height: 1.35,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (action != null) ...[
                    const SizedBox(height: 18),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildImage(BuildContext context) {
    final path = imagePath!;
    final Widget image =
        (path.startsWith('http://') || path.startsWith('https://'))
            ? Image.network(
                path,
                width: imageSize,
                height: imageSize,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => _fallbackIcon(context),
              )
            : Image.asset(
                path,
                width: imageSize,
                height: imageSize,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => _fallbackIcon(context),
              );

    return Container(
      width: imageSize + 18,
      height: imageSize + 18,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(26),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: image,
      ),
    );
  }

  Widget _fallbackIcon(BuildContext context) => Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Icon(
          icon ?? Icons.inbox_outlined,
          size: imageSize * 0.42,
          color: AppColors.primaryColor,
        ),
      );
}
