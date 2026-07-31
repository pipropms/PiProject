import 'package:flutter/material.dart';
import 'package:flutter_slider_drawer/flutter_slider_drawer.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../core/widgets/app_floating_action_button.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/core.dart';
import '../../../../../core/helpers/hive_helper.dart';
import '../../../../../core/services/injector.dart';
import '../../../../events/presentation/manager/controllers/event_controller.dart';
import '../../../../journal/presentation/manager/controllers/journal_controller.dart';
import '../../../../lots/presentation/manager/controllers/lot_controller.dart';
import '../../../../reserves/presentation/manager/controllers/reserve_controller.dart';
import '../../../data/models/project.dart';
import '../../../presentation/manager/controllers/home_controller.dart';
import 'project_tabs.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({super.key});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  static const List<String> _tabLabels = [
    'Lots',
    'Équipe',
    'Événements',
    'Réserves',
    'Journal',
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<SliderDrawerState> _sliderDrawerKey =
      GlobalKey<SliderDrawerState>();
  final PageController _pageController = PageController();
  final Set<int> _loadedTabs = <int>{};

  int? _currentProjectId;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();
    final Map<String, dynamic> args = Get.arguments ?? {};
    final ProjectModel? projectModel = args['projectModel'];

    if (projectModel == null) {
      return const Scaffold(
        body: Center(child: Text('Aucun projet selectionne')),
      );
    }

    final activeProject = _projectForDisplay(controller, projectModel);
    _syncProject(controller, activeProject);

    return SafeArea(
      bottom: false,
      child: SliderDrawer(
        key: _sliderDrawerKey,
        sliderOpenSize: MediaQuery.of(context).size.width * 0.82,
        slideDirection: SlideDirection.leftToRight,
        appBar: CustomAppBar(
          isMainMenu: true,
          scaffoldKey: _scaffoldKey,
          title: 'Chantier',
          onMenuPressed: () => _sliderDrawerKey.currentState?.toggle(),
        ),
        slider: CustomDrawer(
          isMainDrawer: false,
          title: activeProject.name,
          idProject: activeProject.id,
          onClose: () => _sliderDrawerKey.currentState?.closeSlider(),
        ),
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.constructionGrey,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMenu(controller, activeProject),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    controller.selectedItem.value = index;
                    _ensureTabData(index, activeProject);
                  },
                  children: [
                    const LotsTab(),
                    TeamTabDesigned(projectModel: activeProject),
                    const EventsTab(),
                    const ReservesTab(),
                    const JournalTab(),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: _buildFloatingActionButton(
            controller,
            activeProject,
          ),
        ),
      ),
    );
  }

  ProjectModel _projectForDisplay(
    HomeController controller,
    ProjectModel routeProject,
  ) {
    final routeProjectId = routeProject.id;
    if (routeProjectId == null) {
      return routeProject;
    }

    final currentProject = controller.projectModel.value;
    if (currentProject.id == routeProjectId &&
        _hasAtLeastSameTeamData(currentProject, routeProject)) {
      return currentProject;
    }

    for (final listedProject in controller.projectList) {
      if (listedProject.id == routeProjectId &&
          _hasAtLeastSameTeamData(listedProject, routeProject)) {
        return listedProject;
      }
    }

    return routeProject;
  }

  bool _hasAtLeastSameTeamData(
    ProjectModel candidate,
    ProjectModel fallback,
  ) {
    final candidateMembers = candidate.userProjects?.length;
    final fallbackMembers = fallback.userProjects?.length;
    if (candidateMembers == null) {
      return false;
    }
    if (fallbackMembers == null) {
      return true;
    }
    return candidateMembers >= fallbackMembers;
  }

  void _syncProject(HomeController controller, ProjectModel projectModel) {
    final int projectId = projectModel.id ?? controller.selectedIdProject;

    controller.projectModel.value = projectModel;
    controller.selectedIdProject = projectId;

    if (_currentProjectId == projectId) return;

    _currentProjectId = projectId;
    _loadedTabs.clear();
    controller.selectedItem.value = 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _ensureTabData(0, projectModel, force: true);
    });
  }

  Future<void> _ensureTabData(
    int index,
    ProjectModel projectModel, {
    bool force = false,
  }) async {
    final int projectId = projectModel.id ?? 0;
    if (projectId <= 0) return;
    if (!force && _loadedTabs.contains(index)) return;

    _loadedTabs.add(index);

    switch (index) {
      case 0:
        final lotController = Get.isRegistered<LotController>()
            ? Get.find<LotController>()
            : Get.put(LotController());
        lotController.idProject = projectId;
        await lotController.getAllLot(projectId: projectId);
        break;
      case 1:
        break;
      case 2:
        final eventController = _eventController();
        eventController.listUsers =
            projectModel.userProjects
                ?.map((projectUser) => projectUser.user)
                .where((user) => user != null)
                .toList() ??
            [];
        await eventController.getAllActivityByProject(projectId);
        await eventController.getAllEventsByIdProject(projectId);
        break;
      case 3:
        final reserveController = Get.isRegistered<ReserveController>()
            ? Get.find<ReserveController>()
            : Get.put(ReserveController());
        reserveController.projectId = projectId;
        await reserveController.getAllReserves();
        break;
      case 4:
        final journalController = Get.isRegistered<JournalController>()
            ? Get.find<JournalController>()
            : Get.put(JournalController());
        journalController.projectId.value = projectId;
        await journalController.getAllJournals(
          force: force,
          source: 'ProjectScreen',
        );
        break;
    }
  }

  EventController _eventController() => Get.isRegistered<EventController>()
      ? Get.find<EventController>()
      : Get.put(EventController());

  Widget _buildFloatingActionButton(
    HomeController controller,
    ProjectModel projectModel,
  ) => Obx(() {
    switch (controller.selectedItem.value) {
      case 2:
        final currentUserId = injector<HiveHelper>().getUser()?.id;
        final ownerId = controller.permissionModel.idOwner;

        if (currentUserId != ownerId) {
          return const SizedBox.shrink();
        }

        return _buildFab(
          icon: Icons.add_rounded,
          onPressed: () async {
            if (projectModel.id != null && projectModel.id! > 0) {
              _eventController().idProject = projectModel.id;
            }
            final result = await Get.toNamed(
              AppRoutes.ADD_EVENT,
              arguments: {'projectModel': projectModel},
            );
            if (result == true) {
              await _ensureTabData(2, projectModel, force: true);
            }
          },
        );
      case 3:
        return _buildFab(
          icon: Icons.add_rounded,
          onPressed: () async {
            await Get.toNamed(AppRoutes.ADD_RESERVE);
            await _ensureTabData(3, projectModel, force: true);
          },
        );
      case 4:
        return const SizedBox.shrink();
      default:
        return const SizedBox.shrink();
    }
  });

  Widget _buildFab({
    required IconData icon,
    required VoidCallback onPressed,
  }) =>
      AppFloatingActionButton(
        icon: icon,
        onPressed: onPressed,
      );

  Widget _buildMenu(HomeController controller, ProjectModel projectModel) =>
      Container(
        color: AppColors.constructionGrey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProjectHeader(_sliderDrawerKey, projectModel),
            DetailsProjectWidget(
              projectModel: projectModel,
            ),
            _buildProjectTabBar(controller, projectModel),
          ],
        ),
      );

  Widget _buildProjectTabBar(
    HomeController controller,
    ProjectModel projectModel,
  ) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderGrey),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Obx(
        () => Row(
          children: List.generate(
            _tabLabels.length,
            (index) => Padding(
              padding: EdgeInsets.only(
                right: index == _tabLabels.length - 1 ? 0 : 4,
              ),
              child: _ProjectTabButton(
                label: _tabLabels[index],
                isSelected: controller.selectedItem.value == index,
                onTap: () => _selectTab(index, projectModel),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  void _selectTab(int index, ProjectModel projectModel) {
    Get.find<HomeController>().selectedItem.value = index;
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
    _ensureTabData(index, projectModel);
  }

  Widget _buildProjectHeader(
    GlobalKey<SliderDrawerState> sliderDrawerKey,
    ProjectModel projectModel,
  ) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 12 * (1 - value)),
        child: child,
      ),
    ),
    child: Padding(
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkWell(
              onTap: () => sliderDrawerKey.currentState?.openSlider(),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_rounded,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    projectModel.name ?? 'Chantier',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primaryColor,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          projectModel.localisation?.isNotEmpty == true
                              ? projectModel.localisation!
                              : 'Localisation non definie',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardStyle.copyWith(
                            color: AppColors.grey700,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildStatusChip(projectModel.isActive == true),
          ],
        ),
      ),
    ),
  );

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

}

class _ProjectTabButton extends StatelessWidget {
  const _ProjectTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor = isSelected
        ? AppColors.primaryColor
        : Colors.transparent;
    final Color textColor = isSelected ? AppColors.white : AppColors.grey700;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        constraints: const BoxConstraints(minWidth: 86),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.navMenuStyle.copyWith(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
