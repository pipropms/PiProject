import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../../../core/widgets/custom_loading_widget.dart';
import '../../../../../core/widgets/empty_data_widget.dart';
import '../../../../eventReport/presentation/manager/controllers/event_report_controller.dart';
import '../../../../events/data/models/event_model.dart';
import '../../../../events/data/models/pv_model.dart';
import '../../../../events/presentation/manager/controllers/event_controller.dart';
import '../../../../events/presentation/widgets/event_card_widget.dart';
import '../../../../events/presentation/widgets/process_verbal_widget.dart';
import '../../../../journal/presentation/pages/journals_screen.dart';
import '../../../../lots/data/models/lot_model.dart' hide UserProjects;
import '../../../../lots/presentation/manager/controllers/lot_controller.dart';
import '../../../../lots/presentation/widgets/lot_card_widget.dart';
import '../../../../lots/presentation/widgets/select_predefined_lots_bottom_sheet.dart';
import '../../../../reserves/data/models/reserve_model.dart';
import '../../../../reserves/presentation/manager/controllers/reserve_controller.dart';
import '../../../../reserves/presentation/widgets/reserve_card_widget.dart';
import '../../../data/models/project.dart';
import '../../../domain/services/permission_service.dart';
import '../../manager/controllers/home_controller.dart';
import '../../manager/controllers/user_controller.dart';
import '../../widgets/user_information_widget.dart';

class LotsTab extends StatelessWidget {
  const LotsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LotController>();

    return PermissionService(
      Get.find<HomeController>().permissionModel,
    ).hasPermission('lot_read')
        ? controller.obx(
            (data) => _buildDataWidget(data ?? <LotModel>[], controller),
            onLoading: const Center(child: LoadingWidget()),
            onEmpty: _buildEmptyLots(controller),
            onError: (error) => Center(child: Text(error ?? 'Erreur')),
          )
        : const AccessDeniedWidget(
            message: 'Vous n\'avez pas la permission de lire les lots.',
          );
  }

  Widget _buildDataWidget(List<LotModel> data, LotController controller) =>
      ColoredBox(
        color: AppColors.constructionGrey,
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: data.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _buildSelectPredefinedButton(controller);
            }

            return LotCardWidget(lot: data[index - 1]);
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
        ),
      );

  Widget _buildEmptyLots(LotController controller) => LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyDataMessage(
                      title: 'Aucun lot trouve',
                      subtitle:
                          'Veuillez ajouter un lot pour commencer votre travail.',
                      imagePath: 'assets/images/lot-cover.jpeg',
                    ),
                    const SizedBox(height: 16),
                    _buildSelectPredefinedButton(controller),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _buildSelectPredefinedButton(LotController controller) {
    final hasPermission = PermissionService(
      Get.find<HomeController>().permissionModel,
    ).hasPermission('lot_update');
    if (!hasPermission) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () async {
          final result = await SelectPredefinedLotsBottomSheet.show(
            Get.context!,
            projectId: controller.idProject,
          );
          if (result == true) {
            await controller.getAllLot();
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryColor),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.checklist_rounded,
                color: AppColors.primaryColor,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Selectionner les lots predefinis',
                style: TextStyle(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TeamTab extends StatelessWidget {
  const TeamTab({required this.projectModel, super.key});

  final ProjectModel projectModel;

  @override
  Widget build(BuildContext context) {
    final homeController = Get.find<HomeController>();
    final userController = Get.find<UserController>();

    return Obx(() {
      final currentProject =
          homeController.projectModel.value.id == projectModel.id
              ? homeController.projectModel.value
              : projectModel;
      userController.project = currentProject;

      final members = currentProject.userProjects ?? <UserProjects>[];
      final projectManager = _projectManager(members);
      final projectMembers = members
          .where((member) => member.userId != projectManager?.userId)
          .toList();
      final canViewActions = userController.canManageProjectMembers();

      return ColoredBox(
        color: AppColors.constructionGrey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
          children: [
            _sectionTitle('Chef de projet'),
            if (projectManager != null)
              _memberCard(
                context: context,
                projectModel: currentProject,
                userController: userController,
                userProject: projectManager,
                badge: 'Chef de projet',
                showActions: canViewActions,
              )
            else
              _emptyCard('Aucun chef de projet défini.'),
            const SizedBox(height: 16),
            _sectionTitle('Membres du projet'),
            if (projectMembers.isEmpty)
              _emptyCard('Aucun membre dans ce projet.')
            else
              ...projectMembers.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _memberCard(
                    context: context,
                    projectModel: currentProject,
                    userController: userController,
                    userProject: member,
                    showActions: canViewActions,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  UserProjects? _projectManager(List<UserProjects> members) {
    for (final member in members) {
      final role = member.role?.trim().toLowerCase();
      if (role == 'owner' ||
          role == 'chef_de_projet' ||
          role == 'chef de projet') {
        return member;
      }
    }
    return members.isNotEmpty ? members.first : null;
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _emptyCard(String message) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: Text(
          message,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.grey600,
            fontSize: 13,
          ),
        ),
      );

  Widget _memberCard({
    required BuildContext context,
    required ProjectModel projectModel,
    required UserController userController,
    required UserProjects userProject,
    required bool showActions,
    String? badge,
  }) {
    final user = userProject.user;
    final fullName = [
      user?.firstname,
      user?.lastname,
    ].where((part) => part?.isNotEmpty == true).join(' ');
    final role = badge ?? _roleLabel(userProject.role);
    final canMutate = userController.canManageProjectMember(userProject);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primaryColor.withOpacity(0.12),
                child: Text(
                  fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName.isNotEmpty ? fullName : 'Utilisateur',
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
                      user?.email ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.grey600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _roleBadge(role),
          if (showActions) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _actionButton(
                  label: 'Consulter droits',
                  icon: Icons.visibility_outlined,
                  onTap: () => _openPermissions(
                    context: context,
                    projectModel: projectModel,
                    userController: userController,
                    userProject: userProject,
                    readOnly: true,
                  ),
                ),
                if (canMutate)
                  _actionButton(
                    label: 'Modifier droits',
                    icon: Icons.edit_outlined,
                    onTap: () => _openPermissions(
                      context: context,
                      projectModel: projectModel,
                      userController: userController,
                      userProject: userProject,
                      readOnly: false,
                    ),
                  ),
                if (canMutate)
                  _actionButton(
                    label: 'Supprimer',
                    icon: Icons.delete_outline_rounded,
                    isDanger: true,
                    onTap: () async {
                      await userController.deleteProjectMember(
                        context,
                        userProject,
                      );
                      await _refreshCurrentProject(projectModel.id);
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _roleBadge(String role) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          role,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.primaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool isDanger = false,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isDanger
                ? AppColors.danger.withOpacity(0.08)
                : AppColors.primaryColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isDanger ? AppColors.danger : AppColors.primaryColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.cardStyle.copyWith(
                  color: isDanger ? AppColors.danger : AppColors.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );

  Future<void> _openPermissions({
    required BuildContext context,
    required ProjectModel projectModel,
    required UserController userController,
    required UserProjects userProject,
    required bool readOnly,
  }) async {
    userController.preparePermissionsForMember(projectModel, userProject);
    await Get.to(
      () => UserInformationWidget(
        readOnly: readOnly,
        onSave: readOnly
            ? null
            : (saveContext) async {
                await userController.updateProjectMemberPermissions(
                  saveContext,
                  projectModel,
                  userProject,
                );
                await _refreshCurrentProject(projectModel.id);
              },
      ),
    );
  }

  Future<void> _refreshCurrentProject(int? projectId) async {
    if (projectId == null) {
      return;
    }

    final homeController = Get.find<HomeController>();
    await homeController.getAllProjects();
    for (final project in homeController.projectList) {
      if (project.id == projectId) {
        homeController.projectModel.value = project;
        break;
      }
    }
  }

  String _roleLabel(String? role) {
    final normalizedRole = role?.trim();
    if (normalizedRole == null || normalizedRole.isEmpty) {
      return 'Membre';
    }
    if (normalizedRole.toLowerCase() == 'owner' ||
        normalizedRole.toLowerCase() == 'chef_de_projet') {
      return 'Chef de projet';
    }
    return normalizedRole;
  }
}

class TeamTabDesigned extends StatelessWidget {
  const TeamTabDesigned({required this.projectModel, super.key});

  final ProjectModel projectModel;

  @override
  Widget build(BuildContext context) {
    final homeController = Get.find<HomeController>();
    final userController = Get.find<UserController>();

    return Obx(() {
      final currentProject =
          homeController.projectModel.value.id == projectModel.id
              ? homeController.projectModel.value
              : projectModel;
      userController.project = currentProject;

      final members = currentProject.userProjects ?? <UserProjects>[];
      final projectManager = _projectManager(members);
      final projectMembers = members
          .where((member) => member.userId != projectManager?.userId)
          .toList();
      final canManage = userController.canManageProjectMembers();

      return ColoredBox(
        color: AppColors.constructionGrey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 88),
          children: [
            _sectionCard(
              title: 'Chef de projet',
              icon: Icons.workspace_premium_rounded,
              action: canManage ? _inviteMemberIcon(currentProject) : null,
              child: projectManager == null
                  ? _emptyMessage('Aucun chef de projet défini.')
                  : _memberRow(
                      context: context,
                      projectModel: currentProject,
                      userController: userController,
                      userProject: projectManager,
                      badge: 'Chef de projet',
                      showActions: false,
                    ),
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: 'Membres du projet',
              count: projectMembers.length,
              child: projectMembers.isEmpty
                  ? _emptyMessage('Aucun membre dans ce projet.')
                  : Column(
                      children: [
                        for (int index = 0;
                            index < projectMembers.length;
                            index++) ...[
                          _memberRow(
                            context: context,
                            projectModel: currentProject,
                            userController: userController,
                            userProject: projectMembers[index],
                            showActions: canManage,
                          ),
                          if (index != projectMembers.length - 1)
                            const Divider(height: 24),
                        ],
                      ],
                    ),
            ),
            if (canManage) ...[
              const SizedBox(height: 14),
              _permissionsReminder(),
            ],
          ],
        ),
      );
    });
  }

  UserProjects? _projectManager(List<UserProjects> members) {
    for (final member in members) {
      final role = member.role?.trim().toLowerCase();
      if (role == 'owner' ||
          role == 'chef_de_projet' ||
          role == 'chef de projet') {
        return member;
      }
    }
    return members.isNotEmpty ? members.first : null;
  }

  Widget _inviteMemberIcon(ProjectModel projectModel) => Tooltip(
        message: 'Inviter',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _openAddMember(projectModel),
          child: Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
              border:
                  Border.all(color: AppColors.primaryColor.withOpacity(0.2)),
            ),
            child: const Icon(
              Icons.person_add_alt_1_rounded,
              color: AppColors.primaryColor,
              size: 18,
            ),
          ),
        ),
      );

  Future<void> _openAddMember(ProjectModel projectModel) async {
    final users = projectModel.userProjects
            ?.map((member) => member.user)
            .where((user) => user != null)
            .toList() ??
        <dynamic>[];
    final result = await Get.toNamed(
      AppRoutes.ADD_USER,
      arguments: {'project': projectModel, 'listUsers': users},
    );
    if (result == true) {
      await _refreshCurrentProject(projectModel.id);
    }
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    IconData? icon,
    int? count,
    Widget? action,
  }) =>
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: AppColors.primaryColor, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (action != null) ...[const SizedBox(width: 8), action],
                  if (count != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0DE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$count',
                        style: AppTextStyles.cardStyle.copyWith(
                          color: AppColors.primaryColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(16), child: child),
          ],
        ),
      );

  Widget _memberRow({
    required BuildContext context,
    required ProjectModel projectModel,
    required UserController userController,
    required UserProjects userProject,
    required bool showActions,
    String? badge,
  }) {
    final user = userProject.user;
    final fullName = [
      user?.firstname,
      user?.lastname,
    ].where((part) => part?.isNotEmpty == true).join(' ');
    final canMutate = userController.canManageProjectMember(userProject);

    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFFFF1E7),
          child: Text(
            _initials(fullName),
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.primaryColor,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fullName.isNotEmpty ? fullName : 'Utilisateur',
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
                user?.email ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.grey600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              _roleBadge(badge ?? _roleLabel(userProject.role)),
            ],
          ),
        ),
        if (showActions) ...[
          const SizedBox(width: 10),
          _memberActionsMenu(
            canMutate: canMutate,
            onView: () => _openPermissions(
              context: context,
              projectModel: projectModel,
              userController: userController,
              userProject: userProject,
              readOnly: true,
            ),
            onEdit: () => _openPermissions(
              context: context,
              projectModel: projectModel,
              userController: userController,
              userProject: userProject,
              readOnly: false,
            ),
            onDelete: () async {
              await userController.deleteProjectMember(context, userProject);
              await _refreshCurrentProject(projectModel.id);
            },
          ),
        ],
      ],
    );
  }

  Widget _memberActionsMenu({
    required bool canMutate,
    required VoidCallback onView,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) =>
      PopupMenuButton<String>(
        tooltip: 'Actions',
        offset: const Offset(0, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        color: Colors.white,
        onSelected: (value) {
          switch (value) {
            case 'view':
              onView();
              break;
            case 'edit':
              onEdit();
              break;
            case 'delete':
              onDelete();
              break;
          }
        },
        itemBuilder: (context) => [
          _menuActionItem(
            value: 'view',
            icon: Icons.visibility_outlined,
            label: 'Voir',
          ),
          if (canMutate)
            _menuActionItem(
              value: 'edit',
              icon: Icons.edit_outlined,
              label: 'Modifier',
            ),
          if (canMutate)
            _menuActionItem(
              value: 'delete',
              icon: Icons.delete_outline_rounded,
              label: 'Supprimer',
              color: AppColors.danger,
            ),
        ],
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderGrey),
          ),
          child: const Icon(
            Icons.more_vert_rounded,
            color: AppColors.grey700,
            size: 21,
          ),
        ),
      );

  PopupMenuItem<String> _menuActionItem({
    required String value,
    required IconData icon,
    required String label,
    Color color = AppColors.ink,
  }) =>
      PopupMenuItem<String>(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppTextStyles.cardStyle.copyWith(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );

  Widget _roleBadge(String role) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0DE),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          role,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.primaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _permissionsReminder() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFFE0B2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.shield_outlined,
              color: AppColors.primaryColor,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Permissions',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gestion autorisee pour ce projet.',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.grey700,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _emptyMessage(String message) => Text(
        message,
        style: AppTextStyles.cardStyle.copyWith(
          color: AppColors.grey600,
          fontSize: 13,
        ),
      );

  Future<void> _openPermissions({
    required BuildContext context,
    required ProjectModel projectModel,
    required UserController userController,
    required UserProjects userProject,
    required bool readOnly,
  }) async {
    userController.preparePermissionsForMember(projectModel, userProject);
    await Get.to(
      () => UserInformationWidget(
        readOnly: readOnly,
        onSave: readOnly
            ? null
            : (saveContext) async {
                await userController.updateProjectMemberPermissions(
                  saveContext,
                  projectModel,
                  userProject,
                );
                await _refreshCurrentProject(projectModel.id);
              },
      ),
    );
  }

  Future<void> _refreshCurrentProject(int? projectId) async {
    if (projectId == null) {
      return;
    }

    final homeController = Get.find<HomeController>();
    await homeController.getAllProjects();
    for (final project in homeController.projectList) {
      if (project.id == projectId) {
        homeController.projectModel.value = project;
        break;
      }
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _roleLabel(String? role) {
    final normalizedRole = role?.trim();
    if (normalizedRole == null || normalizedRole.isEmpty) {
      return 'Membre';
    }
    if (normalizedRole.toLowerCase() == 'owner' ||
        normalizedRole.toLowerCase() == 'chef_de_projet') {
      return 'Chef de projet';
    }
    return normalizedRole;
  }
}

class EventsTab extends StatelessWidget {
  const EventsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EventController>();

    return PermissionService(
      Get.find<HomeController>().permissionModel,
    ).hasPermission('event_read')
        ? controller.obx(
            (data) => _buildDataWidget(data ?? <EventModel>[]),
            onLoading: const Center(child: LoadingWidget()),
            onEmpty: _buildEmptyState(
              title: 'Aucun evenement',
              subtitle: 'Veuillez creer un nouvel evenement.',
              imagePath: 'assets/images/event-cover.jpeg',
            ),
            onError: (error) => Center(child: Text(error ?? 'Erreur')),
          )
        : const AccessDeniedWidget(
            message:
                "Vous n'avez pas la permission d'accéder à cette fonctionnalité.",
          );
  }

  Widget _buildDataWidget(List<EventModel> data) => ColoredBox(
        color: AppColors.constructionGrey,
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: data.length,
          itemBuilder: (context, index) =>
              EventCardWidget(eventModel: data[index]),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
        ),
      );
}

class ReservesTab extends StatelessWidget {
  const ReservesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ReserveController>()
        ? Get.find<ReserveController>()
        : Get.put(ReserveController());

    return PermissionService(
      Get.find<HomeController>().permissionModel,
    ).hasPermission('reserve_read')
        ? controller.obx(
            (data) => _buildDataWidget(data ?? <ReserveModel>[]),
            onLoading: const Center(child: LoadingWidget()),
            onEmpty: _buildEmptyState(
              title: 'Aucune reserve trouvee',
              subtitle: 'Veuillez ajouter une nouvelle reserve.',
              imagePath: 'assets/images/event-cover.jpeg',
            ),
            onError: (error) => _ProjectTabLoadError(
              message: error ?? 'Impossible de charger les réserves.',
              onRetry: controller.getAllReserves,
            ),
          )
        : const AccessDeniedWidget(
            message: 'Vous n\'avez pas la permission de lire les reserves.',
          );
  }

  Widget _buildDataWidget(List<ReserveModel> data) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        child: ListView.separated(
          itemCount: data.length,
          itemBuilder: (context, index) =>
              ReserveCardWidget(reserveModel: data[index]),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
        ),
      );
}

class _ProjectTabLoadError extends StatelessWidget {
  const _ProjectTabLoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 42),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
}

class JournalTab extends StatelessWidget {
  const JournalTab({super.key});

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: JournalsScreen(),
      );
}

class PvTab extends StatelessWidget {
  const PvTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EventRapportController>();

    return PermissionService(
      Get.find<HomeController>().permissionModel,
    ).hasPermission('pv_read')
        ? Obx(() {
            if (controller.isLoading.value && controller.pvList.isEmpty) {
              return const Center(child: LoadingWidget());
            }

            if (controller.pvList.isEmpty) {
              return _buildEmptyState(
                title: 'Aucun PV',
                subtitle: 'Aucun procès verbal pour ce chantier.',
                imagePath: 'assets/images/event-cover.jpeg',
              );
            }

            return _buildPvWidget(controller.pvList);
          })
        : const AccessDeniedWidget(
            message:
                'Vous n\'avez pas la permission de lire les Procès-Verbaux.',
          );
  }

  Widget _buildPvWidget(List<PvModel> data) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        child: ListView.separated(
          itemCount: data.length,
          itemBuilder: (context, index) => ProcessVerbalCard(pv: data[index]),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
        ),
      );
}

Widget _buildEmptyState({
  required String title,
  String? subtitle,
  String? imagePath,
}) =>
    LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: EmptyDataMessage(
                title: title,
                subtitle: subtitle,
                imagePath: imagePath,
              ),
            ),
          ),
        );
      },
    );
