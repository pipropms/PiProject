import 'dart:async';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../activity/data/models/activity.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../login/data/models/user.dart';
import '../../../../lots/presentation/manager/controllers/lot_controller.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/activity_repo.dart';

class ActivityController extends GetxController
    with StateMixin<List<ActivityModel>> {
  /// Loading
  RxBool isLoading = false.obs;
  Rx<ActivityModel> activityModelDetail = ActivityModel().obs;

  /// Form keys for each step in the project creation process
  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> step2FormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> step3FormKey = GlobalKey<FormState>();

  /// Text editing controllers for project details
  TextEditingController activityNameController = TextEditingController();
  TextEditingController activityLocationController = TextEditingController();
  TextEditingController activityDescriptionController = TextEditingController();
  TextEditingController activityDurationController = TextEditingController();

  final List<ActivityModel> activityList = <ActivityModel>[];
  ActivityModel activityModel = ActivityModel();

  String selectedDurationUnit = LanguageGlobalVar.DAY.tr;
  List<TaskModel> tasks = [];
  List<int> taskControlsIds = [];
  List<User?> listSelectUsers = <User?>[];
  final RxString selectedLotFilter = 'Tous'.obs;

  List<String> getActivityLotFilters(List<ActivityModel> activities) {
    final lots = activities
        .map((activity) => activity.lotName)
        .where((lotName) => lotName.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['Tous', ...lots];
  }

  List<ActivityModel> filterActivitiesByLot(List<ActivityModel> activities) {
    final selectedLot = selectedLotFilter.value;
    if (selectedLot == 'Tous') return activities;
    return activities
        .where((activity) => activity.lotName == selectedLot)
        .toList();
  }

  @override
  Future<void> onInit() async {
    activityLocationController.text =
        Get.find<HomeController>().projectModel.value.localisation ?? '';

    super.onInit();
  }

  /// Get All Project
  Future<void> getAllTasks() async {
    tasks.clear();
    final result = await injector<ActivityRepoImpl>().getAllTasks();
    result.fold(
      (failure) {},
      (tasksData) {
        if (tasksData?.isEmpty ?? true) {
        } else {
          tasks.assignAll(
              tasksData!); // Assign fetched projects to the projectList
        }
      },
    );
  }

  Future<void> getAllActivities() async {
    activityList.clear();
    change([], status: RxStatus.loading());

    final projectId = Get.find<LotController>().lot.value.id;
    print('[ACTIVITY_CTRL] getAllActivities - projectId: $projectId');

    if (projectId == null || projectId <= 0) {
      print('[ACTIVITY_CTRL] Invalid projectId, aborting');
      change([], status: RxStatus.empty());
      return;
    }

    final result = await injector<ActivityRepoImpl>().getAllActivityByProjectId(projectId);
    result.fold(
      (failure) {
        print('[ACTIVITY_CTRL] getAllActivities FAILED: ${failure.message}');
        change([], status: RxStatus.error(failure.message));
      },
      (projects) {
        print('[ACTIVITY_CTRL] getAllActivities SUCCESS: ${projects?.length ?? 0} activities');
        for (final activity in projects ?? []) {
          print('[ACTIVITY_CTRL]   - Activity: ${activity.name}, controls: ${activity.taskControls?.length ?? 0}');
        }

        if (projects?.isEmpty ?? true) {
          change([], status: RxStatus.empty());
        } else {
          activityList.assignAll(projects!);
          change(activityList, status: RxStatus.success());
        }
      },
    );
  }

  Future<void> addActivity({required BuildContext context}) async {
    isLoading.toggle();
    try {
      // Group selected task control IDs by their parent TaskModel ("mother" task)
      final Map<int, List<int>> selectedIdsByTaskId = <int, List<int>>{};
      final Map<int, String> taskNameById = <int, String>{};

      for (final task in tasks) {
        final int taskId = task.id ?? -1;
        if (taskId == -1) continue;
        taskNameById[taskId] = task.name ?? '';

        for (final control in task.taskControls) {
          final int? controlId = control.id;
          if (controlId != null && taskControlsIds.contains(controlId)) {
            selectedIdsByTaskId
                .putIfAbsent(taskId, () => <int>[])
                .add(controlId);
          }
        }
      }

      if (selectedIdsByTaskId.isEmpty) {
        Helper.showSnackBar(
            'Veuillez sélectionner au moins un contrôle de tâche',
            context,
            SnackBarType.warning);
        return;
      }

      // Create one activity per TaskModel group with the parent name and the selected control IDs
      for (final entry in selectedIdsByTaskId.entries) {
        final String motherTaskName = taskNameById[entry.key] ?? 'Activité';
        final List<int> controlIds = entry.value;
        final selectedTask =
            tasks.firstWhereOrNull((task) => task.id == entry.key);

        final result = await injector<ActivityRepoImpl>().addActivity(
          ActivityModel(
            name: motherTaskName,
            description: motherTaskName,
            zone: 'Zone 1',
            delai: 0,
            delaiUnity: selectedDurationUnit,
            projectId: Get.find<LotController>().lot.value.id ?? -1,
            lotId: selectedTask?.lotId,
            taskControlsIds: controlIds,
            activityUsersIds:
                listSelectUsers.map((e) => e?.id).whereType<int>().toList(),
          ),
        );

        await result.fold(
          (failure) {
            Helper.showSnackBar(failure.message, context, SnackBarType.error);
          },
          (success) async {
            await getAllActivities();
            Helper.showSnackBar(
              'Votre activité "$motherTaskName" a été créée avec succès',
              context,
              SnackBarType.success,
            );
          },
        );
      }

      // Cleanup after all activities
      clearData();
      Get.back();
    } catch (e, st) {
      Get.snackbar('Erreur', 'Une erreur est survenue: $e');
      debugPrintStack(stackTrace: st);
    } finally {
      isLoading.toggle();
    }
  }

  /// Update Activity
  Future<void> updateActivity({
    required BuildContext context,
  }) async {
    isLoading.toggle();
    try {
      final result = await injector<ActivityRepoImpl>().updateActivity(
        activityModel.id ?? -1,
        ActivityModel(
          name: activityNameController.text,
          description: activityDescriptionController.text,
          zone: activityLocationController.text,
          delai: int.parse(activityDurationController.text),
          delaiUnity: selectedDurationUnit,
          projectId: activityModel.projectId,
          taskControlsIds: taskControlsIds.isEmpty
              ? activityModel.taskControlsIds
              : taskControlsIds,
          activityUsersIds: listSelectUsers.isEmpty
              ? activityModel.activityUsersIds
              : listSelectUsers.map((e) => e?.id).toList(),
        ),
      );
      await result.fold(
        (l) {
          Helper.showSnackBar(l.message, context, SnackBarType.error);
        },
        (r) async {
          await getAllActivities();
          activityModelDetail.value = activityList.firstWhere(
            (activity) => activity.id == activityModel.id,
            orElse: () => ActivityModel(),
          );
          clearData();
          Get.back();
          Helper.showSnackBar('Votre activité a été mise à jour avec succès',
              context, SnackBarType.success);
        },
      );
    } catch (e) {
      Get.snackbar('Error', 'Erreur lors de la mise à jour de l\'activité: $e');
    } finally {
      isLoading.toggle();
    }
  }

  /// Update Redirection - Prepares the controller for editing an activity
  Future<void> updateRedirection() async {
    // Set basic activity details
    activityNameController.text = activityModel.name ?? '';
    activityDescriptionController.text = activityModel.description ?? '';
    activityLocationController.text = activityModel.zone ?? '';
    activityDurationController.text = activityModel.delai?.toString() ?? '0';
    selectedDurationUnit = activityModel.delaiUnity ?? LanguageGlobalVar.DAY.tr;

    // Fetch all tasks first to ensure we have the complete list
    await getAllTasks();

    // Set task controls if available
    taskControlsIds.clear();
    if (activityModel.taskControls != null &&
        activityModel.taskControls!.isNotEmpty) {
      taskControlsIds = activityModel.taskControls!
          .map((e) => e.taskControlId)
          .whereType<int>()
          .toList();
    }

    // Set activity users if available
    listSelectUsers.clear();
    if (activityModel.activityUsers != null &&
        activityModel.activityUsers!.isNotEmpty) {
      // Map ActivityUser to User objects
      final userProjectList =
          Get.find<LotController>().lot.value.userProjects ?? [];

      for (var activityUser in activityModel.activityUsers!) {
        // Find the corresponding user in the project's user list
        final matchingUser = userProjectList
            .map((e) => e.user)
            .where((user) => user != null && user.id == activityUser.userId)
            .firstOrNull;

        if (matchingUser != null &&
            !listSelectUsers.any((u) => u?.id == matchingUser.id)) {
          listSelectUsers.add(matchingUser);
        }
      }
    }
    await Get.toNamed(AppRoutes.ADD_ACTIVITY, arguments: {'isUpdate': true});
  }

  Future<void> updateControlActivityStatus({
    required int controlActivityId,
    required String status,
    required BuildContext context,
  }) async {
    isLoading.toggle();
    try {
      final response = await injector<NetworkCall>().request(
        '/control-activities/$controlActivityId',
        params: {'status': status},
        options: Options(method: Method.patch.name),
      );
      print('updateControlActivityStatus response: $response');
      await getAllActivities();
      Helper.showSnackBar(
        'Statut mis à jour avec succès',
        context,
        SnackBarType.success,
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de la mise à jour du statut',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.toggle();
    }
  }

  void clearData() {
    activityNameController.clear();
    activityLocationController.clear();
    activityDescriptionController.clear();
    activityDurationController.clear();
  }
}
