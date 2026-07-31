import 'package:flutter/material.dart';
import 'package:flutter_slider_drawer/flutter_slider_drawer.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/core.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../data/models/project.dart';
import '../../../events/presentation/manager/controllers/event_controller.dart';
import '../manager/controllers/home_controller.dart';
import '../widgets/analytics_widget.dart';
import '../widgets/event_home_widget.dart';
import '../widgets/home_widget.dart';
import '../widgets/notification_body_widget.dart';
import '../widgets/profile_body_widget.dart';

class HomeMainScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<SliderDrawerState> sliderDrawerKey =
      GlobalKey<SliderDrawerState>();
  final HomeController controller = Get.find();

  HomeMainScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SliderDrawer(
      key: sliderDrawerKey,
      sliderOpenSize: MediaQuery.of(context).size.width * 0.82,
      slideDirection: SlideDirection.leftToRight,
      appBar: CustomAppBar(
        title: 'Accueil',
        isMainMenu: true,
        scaffoldKey: scaffoldKey,
        onMenuPressed: () => sliderDrawerKey.currentState?.toggle(),
      ),
      slider: CustomDrawer(
        onClose: () => sliderDrawerKey.currentState?.closeSlider(),
      ),
      child: Scaffold(
        key: scaffoldKey,
        resizeToAvoidBottomInset: true,
        backgroundColor: AppColors.constructionGrey,
        body: Obx(() => _buildBody()),
        floatingActionButton: Obx(
          () =>
              controller.currentNavIndex.value == 0 &&
                  controller.selectedItemHome.value == 0 &&
                  !controller.showArchivedProjects.value
              ? AppFloatingActionButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Ajouter un projet',
                  onPressed: () {
                    Get.toNamed(AppRoutes.ADD_PROJECT);
                  },
                )
              : const SizedBox.shrink(),
        ),
        bottomNavigationBar: _buildBottomNav(context),
      ),
    ),
  );

  Widget _buildBody() {
    switch (controller.currentNavIndex.value) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MenuScrollWidget(
              onItemSelected: (selectedItem) =>
                  controller.selectedItemHome.value = selectedItem,
              menuItems: const ['Projets', 'Evenements', 'Analytics'],
            ),
            Expanded(child: _buildSelectedScreen()),
          ],
        );
      case 2:
        return const NotificationBodyWidget();
      case 3:
        return const ProfileBodyWidget();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSelectedScreen() => Obx(() {
    switch (controller.selectedItemHome.value) {
      case 0:
        return HomeWidget(
          onMenuTap: () => sliderDrawerKey.currentState?.openSlider(),
        );
      case 1:
        Get.lazyPut<EventController>(() => EventController());
        final eventController = Get.find<EventController>();
        eventController.idProject = null;
        eventController.getAllEventsByIdUser();
        return const EventHomeWidget();
      case 2:
        return const AnalyticsWidget();
      default:
        return const SizedBox.shrink();
    }
  });

  Widget _buildBottomNav(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.08),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: Obx(
        () => BottomNavigationBar(
          currentIndex: controller.currentNavIndex.value,
          onTap: (index) {
            if (index == 1) {
              controller.showActiveList();
              controller.currentNavIndex.value = 0;
              controller.selectedItemHome.value = 0;
              _showSearchSheet(context);
              return;
            }

            if (index == 0) {
              controller.showActiveList();
              controller.selectedItemHome.value = 0;
            }

            controller.currentNavIndex.value = index;
          },
          backgroundColor: Colors.white,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primaryColor,
          unselectedItemColor: AppColors.grey400,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Accueil',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search_rounded),
              label: 'Recherche',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications_rounded),
              label: 'Notifications',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    ),
  );

  void _showSearchSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _ProjectSearchSheet(controller: controller),
      ),
    );
  }
}

class _ProjectSearchSheet extends StatelessWidget {
  const _ProjectSearchSheet({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.78,
    ),
    decoration: const BoxDecoration(
      color: AppColors.constructionGrey,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey400,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            _buildSearchField(),
            const SizedBox(height: 12),
            Flexible(
              child: Obx(() {
                final projects = controller.filteredProjects;

                if (projects.isEmpty) {
                  return Center(
                    child: Text(
                      controller.searchQuery.value.isEmpty
                          ? 'Tapez pour rechercher un chantier'
                          : 'Aucun resultat trouve',
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.grey700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: projects.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      _buildProjectResult(context, projects[index]),
                );
              }),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildSearchField() => Obx(() {
    final hasQuery = controller.searchQuery.value.isNotEmpty;

    return TextField(
      controller: controller.searchController,
      autofocus: true,
      onChanged: (value) => controller.searchQuery.value = value,
      decoration: InputDecoration(
        hintText: 'Rechercher par nom, adresse ou prix...',
        hintStyle: AppTextStyles.cardStyle.copyWith(
          color: AppColors.grey400,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.primaryColor,
          size: 22,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(
                  Icons.clear_rounded,
                  color: AppColors.grey400,
                  size: 20,
                ),
                onPressed: () {
                  controller.searchController.clear();
                  controller.searchQuery.value = '';
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.borderGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.borderGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.primaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  });

  Widget _buildProjectResult(BuildContext context, ProjectModel project) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final projectId = project.id;
          if (projectId == null) return;

          controller.selectedItem.value = 0;
          controller.selectedIdProject = projectId;
          controller.projectModel.value = project;
          await controller.getProjectNameAndPermissions();

          if (context.mounted) {
            Navigator.of(context).pop();
          }

          await Get.toNamed(
            AppRoutes.PROJECT,
            arguments: {'projectModel': project},
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGrey),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  color: AppColors.primaryColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      project.localisation ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.grey700,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${project.budget ?? 0} TND',
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
}
