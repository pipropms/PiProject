import 'package:flutter/material.dart';
import 'package:flutter_image_slideshow/flutter_image_slideshow.dart';
import 'package:get/get.dart';

import '../../../../config/config.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../features/home/domain/services/permission_service.dart';
import '../../../../features/home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/reserve_model.dart';
import '../manager/controllers/reserve_controller.dart';

class ReserveCardWidget extends StatelessWidget {
  const ReserveCardWidget({required this.reserveModel, super.key});

  final ReserveModel reserveModel;

  @override
  Widget build(BuildContext context) {
    final isFixed = _isFixed();
    final activeColor = isFixed ? AppColors.success : AppColors.primaryColor;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.white,
        border: Border.all(color: AppColors.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImageSection(context),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reserveModel.nom ?? 'Sans nom',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  reserveModel.declaration ?? 'Aucune declaration',
                  style: AppTextStyles.reserveCardStyle.copyWith(
                    fontSize: 12,
                    color: AppColors.grey700,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                _buildInfoLine(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Get.toNamed(
                            AppRoutes.RESERVE_DETAIL,
                            arguments: {'reserveModel': reserveModel},
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryColor,
                          side: BorderSide(
                            color: AppColors.primaryColor.withOpacity(0.3),
                          ),
                          backgroundColor: AppColors.primarySoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: AppTextStyles.reserveCardStyle.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Voir détails'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            reserveModel.id == null ||
                                !Get.isRegistered<ReserveController>()
                            ? null
                            : () {
                                Get.find<ReserveController>()
                                    .updateReserveStatus(
                                      reserveModel.id!,
                                      isFixed ? 'En cours' : 'Corrigée',
                                      context,
                                    );
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: activeColor,
                          side: BorderSide(color: activeColor.withOpacity(0.3)),
                          backgroundColor: isFixed
                              ? AppColors.success.withOpacity(0.08)
                              : AppColors.primarySoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: AppTextStyles.reserveCardStyle.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(
                          isFixed ? 'Marquer en cours' : 'Marquer corrigée',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection(BuildContext context) {
    final imagePaths = reserveModel.imagesPath ?? const <String>[];
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (MediaQuery.sizeOf(context).width * devicePixelRatio)
        .round()
        .clamp(1, 1600);
    final cacheHeight = (140 * devicePixelRatio).round().clamp(1, 800);

    return Stack(
      children: [
        SizedBox(
          height: 140,
          width: double.infinity,
          child: ImageSlideshow(
            initialPage: 0,
            indicatorColor: AppColors.primaryColor,
            indicatorBackgroundColor: Colors.white.withOpacity(0.65),
            indicatorRadius: 4,
            autoPlayInterval: 0,
            isLoop: true,
            onPageChanged: (value) {},
            children: imagePaths.isNotEmpty
                ? imagePaths
                      .map(
                        (imagePath) => Image.network(
                          _networkImageUrl(imagePath),
                          fit: BoxFit.cover,
                          cacheWidth: cacheWidth,
                          cacheHeight: cacheHeight,
                          filterQuality: FilterQuality.low,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const ColoredBox(
                              color: AppColors.constructionGrey,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primaryColor,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              const ColoredBox(
                                color: AppColors.constructionGrey,
                                child: Center(
                                  child: Icon(
                                    Icons.image_not_supported_rounded,
                                    color: AppColors.grey600,
                                    size: 34,
                                  ),
                                ),
                              ),
                        ),
                      )
                      .toList()
                : [
                    const ColoredBox(
                      color: AppColors.constructionGrey,
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          color: AppColors.grey600,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
          ),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: Row(
            children: [
              _buildPriorityBadge(),
              const SizedBox(width: 6),
              _buildStatusBadge(context),
            ],
          ),
        ),
        if (imagePaths.length > 1)
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.58),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${imagePaths.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _networkImageUrl(String path) {
    final normalizedPath = path.trim();
    final uri = Uri.tryParse(normalizedPath);
    if (uri != null && uri.hasScheme) return uri.toString();

    final baseUrl = BaseUrlConfig.getBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final relativePath = normalizedPath.replaceFirst(RegExp(r'^/+'), '');
    return '$baseUrl/$relativePath';
  }

  Widget _buildInfoLine() {
    final lotName = reserveModel.filePlan?.name;
    final loc = reserveModel.localisation;

    if ((lotName == null || lotName.isEmpty) && (loc == null || loc.isEmpty)) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        if (lotName != null && lotName.isNotEmpty) ...[
          Icon(Icons.folder_copy_outlined, size: 12, color: AppColors.grey600),
          const SizedBox(width: 4),
          Text(
            lotName,
            style: AppTextStyles.reserveCardStyle.copyWith(
              fontSize: 11,
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (lotName != null &&
            lotName.isNotEmpty &&
            loc != null &&
            loc.isNotEmpty)
          Text(
            '  •  ',
            style: AppTextStyles.reserveCardStyle.copyWith(
              fontSize: 11,
              color: AppColors.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (loc != null && loc.isNotEmpty) ...[
          Icon(Icons.location_on_rounded, size: 12, color: AppColors.grey600),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              loc,
              style: AppTextStyles.reserveCardStyle.copyWith(
                fontSize: 11,
                color: AppColors.grey600,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }

  bool _isFixed() {
    final s = reserveModel.status?.toLowerCase().trim() ?? '';
    return s == 'corrigée' || s == 'corrigee' || s == 'fixed' || s == 'done';
  }

  static final List<Map<String, dynamic>> _statusOptions = [
    {'label': 'En cours', 'color': AppColors.warning},
    {'label': 'À corriger', 'color': AppColors.danger},
    {'label': 'Corrigée', 'color': AppColors.success},
    {'label': 'Rejetée', 'color': AppColors.grey700},
    {'label': 'Suspendue', 'color': AppColors.mediumBlue},
  ];

  Color _statusColor(String? status) {
    final s = status?.toLowerCase().trim() ?? '';
    if (s == 'corrigée' || s == 'corrigee' || s == 'fixed' || s == 'done') {
      return AppColors.success;
    }
    if (s == 'à corriger' || s == 'a corriger' || s == 'to fix') {
      return AppColors.danger;
    }
    if (s == 'rejetée' || s == 'rejetee' || s == 'rejected') {
      return AppColors.grey700;
    }
    if (s == 'suspendue' || s == 'suspended') {
      return AppColors.mediumBlue;
    }
    return AppColors.warning;
  }

  IconData _statusIcon(String? status) {
    final s = status?.toLowerCase().trim() ?? '';
    if (s == 'corrigée' || s == 'corrigee' || s == 'fixed' || s == 'done') {
      return Icons.check_circle_outline_rounded;
    }
    if (s == 'à corriger' || s == 'a corriger' || s == 'to fix') {
      return Icons.error_outline_rounded;
    }
    if (s == 'rejetée' || s == 'rejetee' || s == 'rejected') {
      return Icons.block_rounded;
    }
    if (s == 'suspendue' || s == 'suspended') {
      return Icons.pause_circle_outline_rounded;
    }
    return Icons.hourglass_bottom_rounded;
  }

  bool _canChangeStatus() {
    if (!Get.isRegistered<ReserveController>()) return false;
    try {
      final homeController = Get.find<HomeController>();
      return PermissionService(
        homeController.permissionModel,
      ).hasPermission('reserve_update');
    } catch (_) {
      return false;
    }
  }

  Future<bool> _showConfirmDialog(BuildContext context, String status) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Confirmer',
          style: AppTextStyles.cardStyle.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        content: Text(
          'Voulez-vous vraiment marquer cette réserve comme "$status" ?',
          style: AppTextStyles.reserveCardStyle.copyWith(
            fontSize: 13,
            color: AppColors.grey700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Annuler',
              style: AppTextStyles.reserveCardStyle.copyWith(
                color: AppColors.grey600,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Confirmer',
              style: AppTextStyles.reserveCardStyle.copyWith(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Widget _buildStatusBadge(BuildContext context) {
    final currentStatus = reserveModel.status ?? 'En cours';
    final currentColor = _statusColor(currentStatus);
    final currentIcon = _statusIcon(currentStatus);

    final badge = _buildBadge(
      label: currentStatus,
      color: currentColor,
      icon: currentIcon,
      trailing: _canChangeStatus()
          ? const Icon(Icons.keyboard_arrow_down_rounded, size: 14)
          : null,
    );

    if (!_canChangeStatus() || reserveModel.id == null) return badge;

    return PopupMenuButton<String>(
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tooltip: 'Changer le statut',
      onSelected: (newStatus) async {
        if (newStatus == reserveModel.status) return;
        if (newStatus == 'Corrigée') {
          final confirmed = await _showConfirmDialog(context, newStatus);
          if (!confirmed) return;
        }
        await Get.find<ReserveController>().updateReserveStatus(
          reserveModel.id!,
          newStatus,
          context,
        );
      },
      itemBuilder: (context) => _statusOptions.map((opt) {
        final color = opt['color'] as Color;
        final label = opt['label'] as String;
        return PopupMenuItem<String>(
          value: label,
          child: Row(
            children: [
              Icon(_statusIcon(label), size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.reserveCardStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: badge,
    );
  }

  Widget _buildPriorityBadge() {
    final priority = reserveModel.priority?.toLowerCase() ?? '';
    late final String label;
    late final IconData icon;

    switch (priority) {
      case 'urgent':
      case 'elevee':
      case 'eleve':
      case 'high':
        label = 'Urgent';
        icon = Icons.error_outline_rounded;
        break;
      case 'moyenne':
      case 'medium':
        label = 'Moyenne';
        icon = Icons.warning_amber_rounded;
        break;
      case 'faible':
      case 'low':
        label = 'Faible';
        icon = Icons.keyboard_arrow_down_rounded;
        break;
      default:
        label = 'Normal';
        icon = Icons.info_outline_rounded;
    }

    final color = _getPriorityColor(reserveModel.priority);

    return _buildBadge(label: label, color: color, icon: icon);
  }

  Widget _buildBadge({
    required String label,
    required Color color,
    required IconData icon,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.reserveCardStyle.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 2), trailing],
        ],
      ),
    );
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toLowerCase()) {
      case 'urgent':
      case 'elevee':
      case 'eleve':
      case 'high':
        return AppColors.danger;
      case 'moyenne':
      case 'medium':
        return AppColors.warning;
      case 'faible':
      case 'low':
        return AppColors.success;
      default:
        return AppColors.primaryColor;
    }
  }
}
