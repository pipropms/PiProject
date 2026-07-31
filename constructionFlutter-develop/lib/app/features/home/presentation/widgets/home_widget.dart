import 'package:constructionflutter/app/features/home/data/models/project.dart';
import 'package:constructionflutter/app/features/home/presentation/widgets/project_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../manager/controllers/home_controller.dart';

class HomeWidget extends StatelessWidget {
  final VoidCallback? onMenuTap;

  const HomeWidget({this.onMenuTap, super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return controller.obx(
      (data) => _buildDataWidget(data ?? [], controller, context),
      onLoading: const Center(child: LoadingWidget()),
      onEmpty: const Center(
        child: EmptyDataMessage(
          title: 'Aucun projet trouvé',
          subtitle: 'Veuillez ajouter un projet pour commencer votre travail.',
          imagePath: 'assets/images/project-cover.jpeg',
        ),
      ),
      onError: (error) =>
          Center(child: Text(error ?? 'Une erreur est survenue')),
    );
  }

  Widget _buildDataWidget(
    List<ProjectModel> data,
    HomeController controller,
    BuildContext ctx,
  ) => RefreshIndicator(
    color: AppColors.primaryColor,
    onRefresh: () async {
      await controller.getAllProjects();
    },
    child: Obx(() {
      final projects = controller.filteredProjects;
      final showArchived = controller.showArchivedProjects.value;
      if (projects.isEmpty &&
          (controller.searchQuery.value.isNotEmpty || showArchived)) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 160),
          children: [
            _buildHeader(0, ctx),
            const SizedBox(height: 40),
            Center(
              child: EmptyDataMessage(
                title: 'Aucun résultat',
                subtitle: 'Essayez un autre terme de recherche.',
                icon: showArchived
                    ? Icons.archive_outlined
                    : Icons.search_off_rounded,
              ),
            ),
          ],
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 160),
        itemCount: projects.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildHeader(projects.length, context);
          }

          final project = projects[index - 1];
          return CustomProjectCard(
            project: project,
            onDelete: () {
              final id = project.id;
              if (id != null) {
                controller.deleteProject(id);
              }
            },
            onUpdate: () {
              controller.projectModel.value = project;
              controller.updateRedirection();
            },
          );
        },
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: 12),
      );
    }),
  );

  Widget _buildHeader(int count, BuildContext context) => Obx(() {
    final showArchived = Get.find<HomeController>().showArchivedProjects.value;

    return TweenAnimationBuilder<double>(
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
        padding: const EdgeInsets.only(bottom: 4),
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
              if (onMenuTap != null)
                InkWell(
                  onTap: onMenuTap,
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
              if (onMenuTap != null) const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            showArchived
                                ? 'Chantiers archives'
                                : 'Chantiers actifs',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardStyle.copyWith(
                              color: AppColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                        if (showArchived) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: Get.find<HomeController>().showActiveList,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Actifs',
                                style: AppTextStyles.cardStyle.copyWith(
                                  color: AppColors.primaryColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.folder_copy_rounded,
                          color: AppColors.primaryColor,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '$count projet${count > 1 ? 's' : ''} dans votre espace',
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
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  showArchived
                      ? Icons.archive_rounded
                      : Icons.engineering_rounded,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  });
}
