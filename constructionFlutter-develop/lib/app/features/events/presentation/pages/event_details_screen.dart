import 'package:constructionflutter/app/features/events/presentation/pages/process_verbal/proces_verbal_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/custom_drawer.dart';
import '../../../../core/widgets/custom_float_button.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../login/data/models/user.dart';
import '../../data/models/event_model.dart';
import '../manager/controllers/event_controller.dart';
import '../manager/controllers/pv_controller.dart';
import '../manager/controllers/rapport_event_controller.dart';
import 'apercu_screen.dart';
import 'contol_rapport/event_rapport_screen.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late EventController controller;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    controller = Get.find<EventController>();

    if (controller.currentEventModel.value == null) {
      controller.currentEventModel.value = EventModel();
    }

    final Map<String, dynamic> args = Get.arguments ?? {};
    final eventModelFromArgs = args['eventModel'];

    if (eventModelFromArgs != null) {
      controller.currentEventModel.value = eventModelFromArgs;
      setState(() {
        isLoading = false;
      });
    } else if (args['eventId'] != null) {
      _loadEventById(args['eventId']);
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _loadEventById(int eventId) async {
    try {
      final event = await controller.getEventById(eventId, context);

      if (event == null && controller.currentEventModel.value == null) {
        controller.currentEventModel.value = EventModel();
      }

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      if (controller.currentEventModel.value == null) {
        controller.currentEventModel.value = EventModel();
      }

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chargement...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Obx(() {
      final eventModel = controller.currentEventModel.value;

      if (eventModel == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Erreur')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Impossible de charger les details de l evenement'),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  child: const Text('Retour'),
                ),
              ],
            ),
          ),
        );
      }

      return Scaffold(
        key: scaffoldKey,
        backgroundColor: AppColors.constructionGrey,
        drawer: CustomDrawer(isMainDrawer: false, title: eventModel.name),
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProjectHeader(scaffoldKey),
              _buildMenu(controller, eventModel),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.of(context).size.height - 200,
                      ),
                      child: _buildSelectedScreen(controller, eventModel),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: Obx(
          () => controller.selectedItem.value == 1
              ? const CustomFloatButton(
                  slug: 're',
                  name: 'Rapport de contrôle',
                  path: AppRoutes.ADD_RE,
                )
              : controller.selectedItem.value == 2
              ? const CustomFloatButton(
                  slug: 'pv',
                  name: 'Procès Verbal',
                  path: AppRoutes.ADD_PV,
                )
              : const SizedBox.shrink(),
        ),
      );
    });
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

  Widget _buildMenu(EventController controller, EventModel eventModel) {
    final users =
        Get.find<HomeController>().projectModel.value.userProjects
            ?.map((e) => e.user)
            .where((user) => user != null)
            .toList() ??
        <User?>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInviteAndUsers(
          userList: users,
          onTap: () async {
            final homeController = Get.find<HomeController>();
            final result = await Get.toNamed(AppRoutes.LIST_USER, arguments: {
              'project': homeController.projectModel.value,
              'idProject': homeController.projectModel.value.id,
              'listUsers': users,
            });

            if (result == true) {
              await homeController.getAllProjects();
              if (controller.idEvent != null) {
                await controller.getEventById(controller.idEvent!, context);
              }
            }
          },
        ),
        _buildTabs(controller),
      ],
    );
  }

  Widget _buildInviteAndUsers({
    required List<User?> userList,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.primaryColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.add_rounded,
                  color: AppColors.primaryColor,
                  size: 21,
                ),
                const SizedBox(width: 6),
                Text(
                  'Inviter',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: userList.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final user = userList[index];
                final name = '${user?.firstname ?? ''} ${user?.lastname ?? ''}'
                    .trim();
                return CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    _initials(name),
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.primaryColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildTabs(EventController controller) {
    const tabs = ['Aperçu', 'Rapport de contrôle', 'Procès Verbal'];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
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
            children: List.generate(tabs.length, (index) {
              final isSelected = controller.selectedItem.value == index;
              return Padding(
                padding: EdgeInsets.only(
                  right: index == tabs.length - 1 ? 0 : 4,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => controller.selectedItem.value = index,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 42,
                    constraints: BoxConstraints(
                      minWidth: index == 0 ? 88 : 150,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      tabs[index],
                      maxLines: 1,
                      style: AppTextStyles.navMenuStyle.copyWith(
                        color: isSelected ? Colors.white : AppColors.grey700,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedScreen(
    EventController controller,
    EventModel eventModel,
  ) => Obx(() {
    switch (controller.selectedItem.value) {
      case 0:
        return EventPreviewScreen(eventModel: eventModel);
      case 1:
        final eventRapportController = Get.find<RapportEventController>();
        if (eventModel.activities != null &&
            eventModel.activities!.isNotEmpty) {
          eventRapportController.activityElement = eventModel.activities!.first;
        } else {
          eventRapportController.activityElement = null;
        }

        eventRapportController.getAllPvByEventId();
        return EventRapportScreen(eventModel: eventModel);
      case 2:
        final pvController = Get.find<PVController>();
        pvController.getAllPvByEventId();
        return ProcesVerbalScreen(eventModel: eventModel);
      default:
        return const SizedBox.shrink();
    }
  });

  String _initials(String value) {
    final parts = value
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
