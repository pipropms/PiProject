import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../../config/config.dart';
import '../../../../../core/core.dart';
import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../../../core/widgets/custom_time_widget.dart';
import '../../../../activity/data/models/activity.dart';
import '../../../../home/data/models/project.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../data/models/event_model.dart';
import '../../manager/controllers/event_controller.dart';
import '../../widgets/card_selected_widget.dart';
import '../select_location_screen.dart';

class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  late final EventController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<EventController>();
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] == true;
    final eventModel = args['eventModel'];
    final projectModel = args['projectModel'];

    if (!isUpdate) {
      controller.clearData();
    }

    if (projectModel is ProjectModel &&
        projectModel.id != null &&
        projectModel.id! > 0) {
      controller.idProject = projectModel.id;
      final homeController = Get.find<HomeController>();
      homeController.selectedIdProject = projectModel.id!;
      homeController.projectModel.value = projectModel;
    }

    controller.prepareAddEventForm().then((_) {
      if (isUpdate && eventModel is EventModel) {
        controller.loadEventForUpdate(eventModel);
      }
      if (mounted) {
        setState(() {});
      }
    });
  }

  // Helper method to build section headers
  Widget _buildSectionHeader(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 10.0),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.grey800,
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] ?? false;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        backButtonCallback: () {}, //controller.clearData(),
        scaffoldKey: scaffoldKey,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double screenWidth = constraints.maxWidth;
          final double padding =
              screenWidth * 0.01; // Example padding as 5% of screen width

          final currentUserId = injector<HiveHelper>().getUser()?.id;
          final ownerId = Get.find<HomeController>().permissionModel.idOwner;
          final isOwner = currentUserId == ownerId;

          return isOwner
              ? CustomStepper(
                  isLoading: controller.isLoading,
                  steps: [_step1(isUpdate, padding, context)],
                  onFinish: () => isUpdate
                      ? controller.updateEvent(context: context)
                      : controller.addEvent(context: context),
                )
              : const AccessDeniedWidget(
                  message:
                      "Vous n'avez pas les droits nécessaires pour accéder à cette page.",
                );
        },
      ),
    );
  }

  CustomStepWidget _step1(
    bool isUpdate,
    double padding,
    BuildContext context,
  ) =>
      CustomStepWidget(
        key: UniqueKey(),
        subTitle: "Détail de l'évènement.",
        formKey: controller.step1FormKey,
        title: !isUpdate
            ? LanguageGlobalVar.NEW_EVENT.tr
            : LanguageGlobalVar.UPDATE_EVENT.tr,
        contentWidgets: [
          // Section: Informations de base
          _buildSectionHeader(context, 'Informations de base'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event type section header
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_note,
                          color: AppColors.primaryColor,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "Order d'évènement",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: padding * 0.3),

                  // Dropdown for event type selection
                  CustomDropdown(
                    options: controller.predefinedEventTypes,
                    hint: controller.selectedEventType,
                    label: '',
                    onChanged: (val) {
                      controller.selectedEventType.value = val;
                      // Haptic feedback for better user experience
                      HapticFeedback.selectionClick();
                    },
                  ),

                  // Show custom input field only when "Autre..." is selected
                  Obx(
                    () => controller.isCustomEventSelected.value
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: padding * 0.5),
                              CustomInputField(
                                hintText: 'Entrez un nom personnalisé',
                                label: 'Nom personnalisé',
                                controller: controller.eventNameController,
                                validator: (text) =>
                                    Validators.validateNullOrEmpty(text!),
                              ),
                            ],
                          )
                        : SizedBox.shrink(),
                  ),
                  SizedBox(height: padding * 0.5),

                  CustomInputField(
                    isParagraph: true,
                    hintText: LanguageGlobalVar.INPUT_PROJECT_DESCRIPTION.tr,
                    label: LanguageGlobalVar.INPUT_PROJECT_DESCRIPTION.tr,
                    controller: controller.eventDescriptionController,
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                ],
              ),
            ),
          ),

          // Section: Localisation
          _buildSectionHeader(context, 'Localisation'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              onTap: () async {
                final result = await Get.to(() => const SelectLocationScreen());

                if (result != null && result is Map) {
                  controller.setMapLocation(
                    result['latitude'],
                    result['longitude'],
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primaryColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Localisation de l’évènement',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.grey800,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: AppColors.grey500),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Obx(
                      () => Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: controller.hasSelectedLocation.value
                              ? AppColors.primaryColor.withOpacity(0.08)
                              : AppColors.grey100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: controller.hasSelectedLocation.value
                                ? AppColors.primaryColor.withOpacity(0.4)
                                : AppColors.grey300,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              controller.hasSelectedLocation.value
                                  ? Icons.check_circle_outline
                                  : Icons.location_off_outlined,
                              color: controller.hasSelectedLocation.value
                                  ? Colors.green
                                  : AppColors.grey500,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                controller.hasSelectedLocation.value
                                    ? controller.eventLocationController.text
                                    : 'Sélectionner une localisation sur la carte',
                                style: TextStyle(
                                  color: controller.hasSelectedLocation.value
                                      ? AppColors.grey800
                                      : AppColors.grey600,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Section: Date et heure
          _buildSectionHeader(context, 'Date et heure'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomDatePickerField(
                    label: LanguageGlobalVar.INPUT_EVENT_DATE.tr,
                    hintText: LanguageGlobalVar.HINT_EVENT_DATE.tr,
                    context: context,
                    controller: controller.eventDateController,
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                  SizedBox(height: padding * 0.5),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTimePickerField(
                          validator: (text) =>
                              Validators.validateNullOrEmpty(text!),
                          label: LanguageGlobalVar.INPUT_EVENT_START_TIME.tr,
                          hintText: LanguageGlobalVar.HINT_EVENT_START_TIME.tr,
                          context: context,
                          controller: controller.eventStartTimeController,
                          onChanged: (time) {
                            controller.eventStartTimeController.text =
                                '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                            controller.calculateDuration();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTimePickerField(
                          validator: (text) =>
                              Validators.validateNullOrEmpty(text!),
                          label: LanguageGlobalVar.INPUT_EVENT_END_TIME.tr,
                          hintText: LanguageGlobalVar.HINT_EVENT_END_TIME.tr,
                          context: context,
                          controller: controller.eventEndTimeController,
                          onChanged: (time) {
                            controller.eventEndTimeController.text =
                                '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                            controller.calculateDuration();
                          },
                        ),
                      ),
                    ],
                  ),
                  Obx(
                    () => controller.duration.value.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              controller.duration.value,
                              style: AppTextStyles.activityCardStyle.copyWith(
                                color: const Color(0xff71717A),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),

          // Section: Activités associées
          _buildSectionHeader(context, 'Activités associées'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildActivitySearchField(),
                  const SizedBox(height: 12),
                  Obx(() {
                    if (controller.isLoadingActivities.value) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.0),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final groupedTasks = controller.activitiesGroupedByLot;
                    print(
                        '[UI] activitiesGroupedByLot - groups: ${groupedTasks.length}, total: ${groupedTasks.values.fold<int>(0, (sum, list) => sum + list.length)}');

                    if (groupedTasks.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              controller.activitySearchQuery.value.isEmpty
                                  ? 'Aucune activite disponible'
                                  : 'Aucun resultat',
                              style: const TextStyle(color: AppColors.grey400),
                            ),
                            if (controller.activitySearchQuery.value.isEmpty)
                              TextButton.icon(
                                onPressed: controller
                                    .reloadActivitiesForCurrentProject,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Recharger'),
                              ),
                          ],
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: groupedTasks.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.grey100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.grey200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 10, 12, 4),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.folder_outlined,
                                        size: 16,
                                        color: AppColors.primaryColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          entry.key,
                                          style:
                                              AppTextStyles.cardStyle.copyWith(
                                            color: AppColors.grey800,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...entry.value.map(_buildActivityChoice),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }),
                  SizedBox(height: padding * 0.5),
                  Obx(
                    () => controller.listSelectActivities.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Aucune activité sélectionnée',
                              style: TextStyle(color: AppColors.grey400),
                            ),
                          )
                        : Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: controller.listSelectActivities
                                .map(
                                  (e) => CardSelectedActivityWidget(
                                    title: e?.name ?? '',
                                    onDelete: () {
                                      if (e != null) {
                                        controller.toggleActivitySelection(e);
                                      }
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ],
              ),
            ),
          ),
          _participantsSection(context),
        ],
      );

  Widget _buildActivitySearchField() => Obx(
        () => TextField(
          controller: controller.activitySearchController,
          onChanged: controller.updateActivitySearch,
          decoration: InputDecoration(
            hintText: 'Rechercher une activité ou un contrôle',
            hintStyle: AppTextStyles.cardStyle.copyWith(
              color: AppColors.grey500,
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primaryColor,
              size: 20,
            ),
            suffixIcon: controller.activitySearchQuery.value.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.grey500,
                      size: 18,
                    ),
                    onPressed: controller.clearActivitySearch,
                  ),
            filled: true,
            fillColor: AppColors.grey100,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.grey200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryColor),
            ),
          ),
        ),
      );

  Widget _buildActivityChoice(ActivityModel activity) {
    final controls = controller.activityControls(activity);

    return Obx(() {
      final isSelected = controller.isActivitySelected(activity);
      final selectedControls = controller.selectedActivityControlCount(
        activity,
      );

      return Container(
        margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : AppColors.grey200,
          ),
        ),
        child: Column(
          children: [
            CheckboxListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              value: isSelected,
              onChanged: (_) => controller.toggleActivitySelection(activity),
              activeColor: AppColors.primaryColor,
              title: Text(
                activity.name ?? '',
                style: AppTextStyles.cardStyle.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: controls.isEmpty
                  ? null
                  : Text(
                      '$selectedControls/${controls.length} contrôles',
                      style: AppTextStyles.cardStyle.copyWith(
                        color: AppColors.grey600,
                        fontSize: 11,
                      ),
                    ),
            ),
            if (controls.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                child: Column(
                  children: controls
                      .map(
                        (control) =>
                            _buildActivityControlChoice(activity, control),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildActivityControlChoice(
    ActivityModel activity,
    TaskActivity control,
  ) =>
      Obx(
        () => CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          value: controller.isActivityControlSelected(activity, control),
          onChanged: (_) =>
              controller.toggleActivityControlSelection(activity, control),
          activeColor: AppColors.primaryColor,
          title: Text(
            control.taskControl?.name ?? control.description ?? '',
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.grey700,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );

  Widget _participantsSection(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, 'Participants / Utilisateurs concernés'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 8.0,
                      ),
                      child: Text(
                        'Sélectionner les utilisateurs présents ou concernés',
                        style: AppTextStyles.cardStyle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey700,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final projectUsers = controller.listUsers
                              .where((user) => user != null)
                              .toList();

                          if (projectUsers.isEmpty) {
                            return const Center(
                              child: Text(
                                'Aucun utilisateur lié au projet',
                                style: TextStyle(color: AppColors.grey400),
                              ),
                            );
                          }

                          return ListView.builder(
                            itemCount: projectUsers.length,
                            itemBuilder: (context, index) {
                              final user = projectUsers[index];
                              return Obx(() {
                                final isSelected = controller.selectedEventUsers
                                    .any((element) => element?.id == user?.id);
                                return CheckboxListTile(
                                  value: isSelected,
                                  onChanged: (_) =>
                                      controller.toggleEventUserSelection(user),
                                  activeColor: AppColors.primaryColor,
                                  title: Text(
                                    '${user?.firstname ?? ''} ${user?.lastname ?? ''}',
                                    style: AppTextStyles.cardStyle.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: user?.email != null
                                      ? Text(
                                          user!.email!,
                                          style: AppTextStyles.lotCardStyle,
                                        )
                                      : null,
                                );
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );

  CustomStepWidget step2(
    bool isUpdate,
    double padding,
    BuildContext context,
  ) =>
      CustomStepWidget(
        key: UniqueKey(),
        stepNumber: 2,
        subTitle: 'Séléctionner les participant.',
        formKey: controller.step2FormKey,
        title: !isUpdate
            ? LanguageGlobalVar.NEW_EVENT.tr
            : LanguageGlobalVar.UPDATE_EVENT.tr,
        contentWidgets: [
          // Section: Participants
          _buildSectionHeader(context, 'Participants'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height - 120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 8.0,
                      ),
                      child: Text(
                        'Sélectionner les participants',
                        style: AppTextStyles.cardStyle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey700,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Obx(() {
                        final projectUsers = Get.find<HomeController>()
                                .projectModel
                                .value
                                .userProjects
                                ?.map((e) => e.user)
                                .where((u) => u != null)
                                .toList() ??
                            [];
                        return ListView.builder(
                          itemCount: projectUsers.length,
                          itemBuilder: (context, index) {
                            final user = projectUsers[index];
                            return Obx(() {
                              final isSelected =
                                  controller.selectedEventUsers.contains(user);
                              return CheckboxListTile(
                                value: isSelected,
                                onChanged: (_) =>
                                    controller.toggleEventUserSelection(user),
                                activeColor: AppColors.primaryColor,
                                title: Text(
                                  '${user?.firstname ?? ''} ${user?.lastname ?? ''}',
                                  style: AppTextStyles.cardStyle.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: user?.email != null
                                    ? Text(
                                        user!.email!,
                                        style: AppTextStyles.lotCardStyle,
                                      )
                                    : null,
                              );
                            });
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}
