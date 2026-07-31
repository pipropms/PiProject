import 'package:constructionflutter/app/features/zone/presentation/pages/zone_content_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../core/core.dart';
import '../../data/models/zone_model.dart';
import '../manager/controllers/zone_controller.dart';

class ZoneScreen extends StatelessWidget {
  const ZoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ZoneController controller = Get.isRegistered<ZoneController>()
        ? Get.find<ZoneController>()
        : Get.put(ZoneController());
    final args = Get.arguments as Map?;
    final bool isSelectionMode = args?['fileSelectionMode'] == true;

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        scaffoldKey: scaffoldKey,
        title: 'Plans de références',
      ),
      backgroundColor: AppColors.constructionGrey,
      endDrawer: CustomDrawer(
        isMainDrawer: false,
        title: 'Plan',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMenu(),
          const ZoneContentScreen(),
        ],
      ),
      floatingActionButton: CustomFloatButton(
        slug: 'zone',
        name: 'Plan',
        path: AppRoutes.ADD_ZONE,
        onPressed: () {
          controller.clearData();
          () async {
            final result = await Get.toNamed(
              AppRoutes.ADD_ZONE,
              arguments: {'fileSelectionMode': isSelectionMode},
            );

            if (isSelectionMode && result is ZoneModel) {
              Get.back(result: result);
              return;
            }

            await controller.getAllZones();
          }();
        },
      ),
    );
  }

  Widget _buildMenu() => MenuScrollWidget(
        menuItems: const ['Plans'],
        onItemSelected: (selectedIndex) {},
      );
}
