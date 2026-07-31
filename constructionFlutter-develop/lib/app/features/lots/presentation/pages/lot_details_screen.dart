import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_drawer.dart';
import '../../../../core/widgets/custom_float_button.dart';
import '../../../activity/presentation/manager/controllers/activity_controller.dart';
import '../../../activity/presentation/pages/activity_screen.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/lot_model.dart';
import '../manager/controllers/lot_controller.dart';

class LotDetailScreen extends StatelessWidget {
  const LotDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final LotController controller = Get.find<LotController>();
    final Map<String, dynamic> args = Get.arguments ?? {};
    final LotModel lotModel = args['lotModel'];

    controller.lot.value = lotModel;
    controller.selectedItem.value = 0;

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.constructionGrey,
      drawer: CustomDrawer(isMainDrawer: false, title: lotModel.name),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProjectHeader(scaffoldKey),
            _buildActivityScreen(lotModel),
          ],
        ),
      ),
      floatingActionButton: const CustomFloatButton(
        slug: 'activity',
        name: 'Activité',
        path: AppRoutes.ADD_ACTIVITY,
      ),
    );
  }

  Widget _buildProjectHeader(GlobalKey<ScaffoldState> scaffoldKey) {
    final project = Get.find<HomeController>().projectModel.value;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            InkWell(
              onTap: () => scaffoldKey.currentState?.openDrawer(),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_rounded,
                  color: AppColors.primaryColor,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name ?? 'Chantier',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          project.localisation ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardStyle.copyWith(
                            color: AppColors.grey700,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildStatusChip(project.isActive == true),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(bool isActive) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      isActive ? 'Actif' : 'Archive',
      style: AppTextStyles.cardStyle.copyWith(
        color: isActive ? AppColors.success : AppColors.danger,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _buildActivityScreen(LotModel lotModel) {
    Get.lazyPut<ActivityController>(() => ActivityController());
    final activityController = Get.find<ActivityController>();
    activityController.listSelectUsers =
        lotModel.userProjects
            ?.map((e) => e.user)
            .where((user) => user != null)
            .toList() ??
        [];
    activityController.getAllTasks();
    activityController.getAllActivities();
    return const ActivityScreen();
  }
}
