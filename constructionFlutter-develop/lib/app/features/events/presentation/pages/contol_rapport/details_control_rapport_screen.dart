import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_raduis.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/core.dart';
import '../../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../../core/widgets/custom_avatars_list.dart';
import '../../../../../core/widgets/app_floating_action_button.dart';
import '../../../../../core/widgets/pdf_view_widget.dart';
import '../../../data/models/control_rapport_model.dart';
import '../../../../home/domain/services/permission_service.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../manager/controllers/rapport_event_controller.dart';

class DetailEventRapportScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  DetailEventRapportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments ?? {};
    final EventRapportModel pvModel = args['pvModel'];
    return Scaffold(
      backgroundColor: AppColors.constructionGrey,
      appBar: CustomAppBar(
        backButtonCallback: () {},
        scaffoldKey: scaffoldKey,
        title: 'Rapport de contrôle',
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildModernPreviewWidget(pvModel),
                  const SizedBox(height: 10),
                  _buildAttendancesWidget(context, pvModel),
                  const SizedBox(height: 10),
                  _buildAbsentAttendancesWidget(context, pvModel),
                  const SizedBox(height: 10),
                  _buildObjectionWidget(context, pvModel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildModernPreviewWidget(EventRapportModel pvModel) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
         Row(
  children: [
    Container(
      height: 38,
      width: 38,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Icon(
        Icons.fact_check_outlined,
        color: AppColors.primaryColor,
        size: 20,
      ),
    ),
    const SizedBox(width: 10),
    Expanded(
      child: Text(
        'Aperçu',
        style: AppTextStyles.cardStyle.copyWith(
          color: AppColors.ink,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),

    IconButton(
      tooltip: 'Visualiser',
      icon: const Icon(
        Icons.visibility_outlined,
        size: 20,
        color: AppColors.primaryColor,
      ),
      onPressed: () {
        Get.to(
          PDFViewer(
            id: pvModel.id,
          ),
        );
      },
    ),

    if (PermissionService(Get.find<HomeController>().permissionModel)
        .hasPermission('cr_update'))
      IconButton(
        tooltip: 'Modifier',
        icon: const Icon(
          Icons.edit_outlined,
          size: 18,
          color: AppColors.greyColor400,
        ),
        onPressed: () async {
          final updated = await Get.toNamed(
            AppRoutes.ADD_RE,
            arguments: {'isUpdate': true, 'pvModel': pvModel},
          );
          if (updated == true) {
            Get.back(result: true);
          }
        },
      ),
  ],
),
 const SizedBox(height: 14),
          _buildModernDataRow('Nom', pvModel.nom ?? 'N/A'),
          const SizedBox(height: 10),
          _buildModernDataRow('Localisation', pvModel.zone ?? 'N/A'),
        ],
      ),
    );

Widget _buildModernDataRow(String title, String description) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.grey700,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.ink,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

Widget _buildPreviewWidget(EventRapportModel pvModel) => DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.greyCard,
        borderRadius: BorderRadius.circular(AppBorderRadius.medium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aperçu',
                  style: AppTextStyles.detailProjectStyle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryColor,
                  ),
                ),
                const Icon(
                  Icons.edit,
                  size: 18,
                  color: Color(0xffD4D4D8),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDataRow('Nom :', pvModel.nom ?? ''),
            _buildDataRow('Localisation :', pvModel.zone ?? ''),
          ],
        ),
      ),
    );

Widget _buildDataRow(String title, String description) => Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 12,
              color: AppColors.grey700,
            ),
          ),
          Text(
            description,
            maxLines: 1,
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 12,
              color: AppColors.greyColor400,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );

Widget _buildAttendancesWidget(
        BuildContext context, EventRapportModel pvModel) =>
    Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        listTileTheme: ListTileTheme.of(context).copyWith(
          dense: true,
          minVerticalPadding: 0,
          iconColor: AppColors.greyColor400,
        ),
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderGrey),
        ),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: ExpansionTile(
          title: Text(
            'Liste des participants présents',
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.primaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          collapsedBackgroundColor: Colors.white,
          backgroundColor: Colors.white,
          childrenPadding: EdgeInsets.zero,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          iconColor: AppColors.greyColor400,
          collapsedIconColor: AppColors.greyColor400,
          children: <Widget>[
            Container(
              width: MediaQuery.of(context).size.width,
              decoration: const BoxDecoration(
                borderRadius:
                    BorderRadius.all(Radius.circular(AppBorderRadius.medium)),
                color: Colors.white,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAttendanceRow(
                      null,
                      const Color(0xff22C55E),
                      pvModel.pvUsers
                              ?.where((element) =>
                                  element.statut?.trim().toLowerCase() ==
                                  'present')
                              .map((element) => element.user)
                              .toList() ??
                          [],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

Widget _buildAbsentAttendancesWidget(
        BuildContext context, EventRapportModel pvModel) =>
    Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        listTileTheme: ListTileTheme.of(context).copyWith(
          dense: true,
          minVerticalPadding: 0,
          iconColor: AppColors.greyColor400,
        ),
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderGrey),
        ),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: ExpansionTile(
          title: Text(
            'Liste des participants absents',
            style: AppTextStyles.cardStyle.copyWith(
              color: const Color(0xffEF4444),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          collapsedBackgroundColor: Colors.white,
          backgroundColor: Colors.white,
          childrenPadding: EdgeInsets.zero,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          iconColor: AppColors.greyColor400,
          collapsedIconColor: AppColors.greyColor400,
          children: <Widget>[
            Container(
              width: MediaQuery.of(context).size.width,
              decoration: const BoxDecoration(
                borderRadius:
                    BorderRadius.all(Radius.circular(AppBorderRadius.medium)),
                color: Colors.white,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAttendanceRow(
                      null,
                      const Color(0xffEF4444),
                      pvModel.pvUsers
                              ?.where((element) =>
                                  element.statut?.trim().toLowerCase() ==
                                  'absent')
                              .map((element) => element.user)
                              .toList() ??
                          [],
                    ),
                    const SizedBox(height: 15),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

Widget _buildObjectionWidget(BuildContext context, EventRapportModel pvModel) =>
    GetBuilder<RapportEventController>(
      builder: (controller) {
        // Always use the latest PV model from arguments to ensure we have the most recent data
        final EventRapportModel currentPvModel =
            Get.arguments['pvModel'] ?? pvModel;

        return Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.transparent,
            listTileTheme: ListTileTheme.of(context).copyWith(
              dense: true,
              minVerticalPadding: 0,
              iconColor: AppColors.greyColor400,
            ),
          ),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.borderGrey),
            ),
            clipBehavior: Clip.antiAlias,
            margin: EdgeInsets.zero,
            child: ExpansionTile(
              title: Row(
                children: [
                  Text(
                    'Objections',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: const Color(0xffEF4444),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Show count of objections
                  if (currentPvModel.listObjections != null &&
                      currentPvModel.listObjections!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xffEF4444).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${currentPvModel.listObjections!.length}',
                        style: TextStyle(
                            color: const Color(0xffEF4444), fontSize: 12),
                      ),
                    ),
                ],
              ),
              initiallyExpanded: true,
              // Always show objections by default
              collapsedBackgroundColor: Colors.white,
              backgroundColor: Colors.white,
              childrenPadding: EdgeInsets.zero,
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              iconColor: AppColors.greyColor400,
              collapsedIconColor: AppColors.greyColor400,
              children: <Widget>[
                Container(
                  width: MediaQuery.of(context).size.width,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(
                        Radius.circular(AppBorderRadius.medium)),
                    color: Colors.white,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildObjectionRow(
                            context,
                            currentPvModel.id!,
                            '',
                            true,
                            injector<HiveHelper>().getUser()?.image?.path,
                            injector<HiveHelper>().getUser()?.firstname,
                            injector<HiveHelper>().getUser()?.lastname,
                            userId: injector<HiveHelper>().getUser()?.id,
                            currentUserId:
                                injector<HiveHelper>().getUser()?.id),
                        const SizedBox(height: 15),
                        // Display objections with animation for better UX
                        ...?currentPvModel.listObjections
                            ?.map((e) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.only(bottom: 12.0),
                                  child: _buildObjectionRow(
                                    context,
                                    currentPvModel.id!,
                                    e.objection ?? '',
                                    false,
                                    e.user?.image,
                                    e.user?.firstname,
                                    e.user?.lastname,
                                    objectionId: e.id,
                                    userId: e.userId,
                                    currentUserId:
                                        injector<HiveHelper>().getUser()?.id,
                                  ),
                                )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

Widget _buildObjectionRow(BuildContext context, int pvId, String objection,
    bool isInput, String? path, String? firstname, String? lastname,
    {int? objectionId, int? userId, int? currentUserId}) {
  final bool isCurrentUser =
      userId != null && currentUserId != null && userId == currentUserId;

  if (isInput) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CustomAvatar(
          firstname: firstname,
          lastname: lastname,
          path: path,
          radius: 15,
          borderWidth: 0.5,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Obx(() {
            final controller = Get.find<RapportEventController>();
            return Row(
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    decoration: BoxDecoration(
                      color: AppColors.constructionGrey,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderGrey),
                    ),
                    child: TextField(
                      controller: controller.objectionController,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.ink,
                        fontSize: 13,
                        height: 1.25,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Rédiger une objection',
                        hintStyle: AppTextStyles.cardStyle.copyWith(
                          color: AppColors.greyColor400,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                controller.isLoading.value
                    ? const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primaryColor),
                          ),
                        ),
                      )
                    : AppFloatingActionButton(
                        icon: Icons.send_rounded,
                        size: 44,
                        tooltip: 'Envoyer l\'objection',
                        onPressed: () {
                          controller.addObjection(
                              context: context, pvId: pvId);
                        },
                      ),
              ],
            );
          }),
        )
      ],
    );
  } else {
    return Row(
      mainAxisAlignment:
          isCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isCurrentUser) ...[
          CustomAvatar(
            firstname: firstname,
            lastname: lastname,
            path: path,
            radius: 15,
            borderWidth: 0.5,
          ),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: isCurrentUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                decoration: BoxDecoration(
                  color: isCurrentUser
                      ? AppColors.primarySoft
                      : AppColors.constructionGrey,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isCurrentUser
                        ? AppColors.primaryColor.withOpacity(0.25)
                        : AppColors.borderGrey,
                    width: 1,
                  ),
                ),
                child: Text(
                  objection,
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (isCurrentUser && objectionId != null) ...[
                const SizedBox(height: 4),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  offset: const Offset(0, 20),
                  icon: Icon(
                    Icons.more_horiz,
                    size: 18,
                    color: AppColors.greyColor400,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showEditObjectionDialog(
                        context,
                        pvId: pvId,
                        objectionId: objectionId,
                        initialText: objection,
                      );
                    } else if (value == 'delete') {
                      _showDeleteConfirmationDialog(
                        context,
                        pvId: pvId,
                        objectionId: objectionId,
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Modifier',
                            style: AppTextStyles.cardStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Color(0xffEF4444),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Supprimer',
                            style: AppTextStyles.cardStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xffEF4444),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (isCurrentUser) ...[
          const SizedBox(width: 10),
          CustomAvatar(
            firstname: firstname,
            lastname: lastname,
            path: path,
            radius: 15,
            borderWidth: 0.5,
          ),
        ],
      ],
    );
  }
}

void _showEditObjectionDialog(
  BuildContext context, {
  required int pvId,
  required int objectionId,
  required String initialText,
}) {
  final TextEditingController editController =
      TextEditingController(text: initialText);
  final controller = Get.find<RapportEventController>();

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Modifier l\'objection',
        style: AppTextStyles.cardStyle.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      content: TextField(
        controller: editController,
        minLines: 2,
        maxLines: 5,
        decoration: InputDecoration(
          hintText: 'Votre objection...',
          filled: true,
          fillColor: AppColors.constructionGrey,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(
            'Annuler',
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.greyColor400,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Obx(() {
          return controller.isLoading.value
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : TextButton(
                  onPressed: () async {
                    await controller.updateObjection(
                      context: ctx,
                      pvId: pvId,
                      objectionId: objectionId,
                      objection: editController.text,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(
                    'Enregistrer',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
        }),
      ],
    ),
  );
}

void _showDeleteConfirmationDialog(
  BuildContext context, {
  required int pvId,
  required int objectionId,
}) {
  final controller = Get.find<RapportEventController>();

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Supprimer l\'objection',
        style: AppTextStyles.cardStyle.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      content: Text(
        'Êtes-vous sûr de vouloir supprimer cette objection ? Cette action est irréversible.',
        style: AppTextStyles.cardStyle.copyWith(
          fontSize: 13,
          color: AppColors.grey700,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(
            'Annuler',
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.greyColor400,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Obx(() {
          return controller.isLoading.value
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : TextButton(
                  onPressed: () async {
                    await controller.deleteObjection(
                      context: ctx,
                      pvId: pvId,
                      objectionId: objectionId,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(
                    'Supprimer',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: const Color(0xffEF4444),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
        }),
      ],
    ),
  );
}

Widget _buildAttendanceRow(String? title, Color color, List<User?> users) {
  final avatars = users
          .map((user) => CustomAvatar(
                firstname: user?.firstname,
                lastname: user?.lastname,
                path: user?.image,
                radius: 10,
              ))
          .toList() ??
      [];

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title != null)
        Text(
          title!,
          style: AppTextStyles.cardStyle.copyWith(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      const SizedBox(height: 8),
      if (avatars.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.constructionGrey,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderGrey),
          ),
          child: Text(
            'Aucun participant',
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.greyColor400,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        )
      else
        AvatarRow(
          avatarSize: 40,
          infoWidgetSize: 40,
          avatars: avatars,
        ),
    ],
  );
}
