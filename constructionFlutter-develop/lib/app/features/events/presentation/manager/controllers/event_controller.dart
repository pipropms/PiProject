import 'dart:async';

import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../activity/data/models/activity.dart';
import '../../../../activity/data/models/task.dart';
import '../../../../activity/data/repositories/activity_repo.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/models/event_model.dart' hide Task;
import '../../../data/repositories/event_repo.dart';

class EventController extends GetxController with StateMixin<List<EventModel>> {
  RxInt selectedItem = 0.obs;

  /// Current event model for detail screen
  Rx<EventModel?> currentEventModel = Rx<EventModel?>(null);

  /// id projet
  int? idProject;

  /// id event
  int? idEvent;

  /// id event
  String? nameEvent;

  /// id lot
  String? idLot;

  /// Predefined event types with "Autre..." option
  final List<String> predefinedEventTypes = [
    'Démarrage des travaux',
    'Suivie des travaux',
    'Contrôle des travaux',
    'Autre...',
  ];

  /// Flag to track if "Autre..." is selected
  RxBool isCustomEventSelected = false.obs;

  /// Selected predefined event type
  RxString selectedEventType = ''.obs;

  /// Form keys for each step in the project creation process
  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> step2FormKey = GlobalKey<FormState>();

  final RxList<ActivityModel> activityList = <ActivityModel>[].obs;
  final RxList<TaskModel> taskList = <TaskModel>[].obs;

  /// Text editing controllers for project details
  TextEditingController eventNameController = TextEditingController();
  TextEditingController eventDescriptionController = TextEditingController();
  TextEditingController eventLocationController = TextEditingController();
  TextEditingController eventDateController = TextEditingController();
  TextEditingController eventStartTimeController = TextEditingController();
  TextEditingController eventEndTimeController = TextEditingController();
  TextEditingController activitySearchController = TextEditingController();
  final RxString activitySearchQuery = ''.obs;
  RxString duration = ''.obs;
  final List<EventModel> eventList = <EventModel>[];
  List<User?> listSelectUsers = <User?>[];
  List<User?> listUsers = <User?>[];
  final RxList<User?> selectedEventUsers = <User?>[].obs;
  RxList<ActivityModel?> listSelectActivities = <ActivityModel?>[].obs;
  RxList<TaskModel?> listSelectTasks = <TaskModel?>[].obs;
  final RxMap<String, Set<int>> selectedActivityControlIds =
      <String, Set<int>>{}.obs;

  /// Loading
  RxBool isLoading = false.obs;
  RxBool isLoadingActivities = false.obs;

  /// Map location
  RxDouble selectedLatitude = 0.0.obs;
  RxDouble selectedLongitude = 0.0.obs;
  RxBool hasSelectedLocation = false.obs;
  @override
  Future<void> onInit() async {
    super.onInit();

    // Initialize currentEventModel with an empty model to avoid null errors
    currentEventModel.value ??= EventModel();

    // Initialize with first predefined event type
    if (predefinedEventTypes.isNotEmpty) {
      selectedEventType.value = predefinedEventTypes[0];
    }

    // Set up listener for selectedEventType changes
    ever(selectedEventType, (String type) {
      if (type == 'Autre...') {
        isCustomEventSelected.value = true;
      } else {
        isCustomEventSelected.value = false;
        // If a predefined type is selected, update the name controller
        if (type.isNotEmpty && type != 'Autre...') {
          eventNameController.text = type;
        }
      }
    });
  }

  Future<void> prepareAddEventForm() async {
    final homeController = Get.find<HomeController>();
    final project = homeController.projectModel.value;

    int? resolvedProjectId;
    if (idProject != null && idProject! > 0) {
      resolvedProjectId = idProject;
    } else if (homeController.selectedIdProject > 0) {
      resolvedProjectId = homeController.selectedIdProject;
    } else if (project.id != null && project.id! > 0) {
      resolvedProjectId = project.id;
    }

    print(
        '[EVENT] prepareAddEventForm - project.id=${project.id}, selectedIdProject=${homeController.selectedIdProject}, idProject=$idProject, resolvedProjectId=$resolvedProjectId');

    if (resolvedProjectId == null || resolvedProjectId <= 0) {
      print(
          '[EVENT] Invalid projectId ($resolvedProjectId), clearing activityList');
      activityList.clear();
      return;
    }

    idProject = resolvedProjectId;
    homeController.selectedIdProject = resolvedProjectId;
    listUsers = project.userProjects
            ?.map((projectUser) => projectUser.user)
            .where((user) => user != null)
            .toList() ??
        [];

    print('[EVENT] User count: ${listUsers.length}');

    await getAllActivityByProject(resolvedProjectId);
    try {
      await getAllTasks();
    } catch (e) {
      print('[EVENT] getAllTasks error (non-blocking): $e');
    }
  }

  Future<void> getAllEventsByIdProject(int id) async {
    idProject = id;
    eventList.clear();
    change([], status: RxStatus.loading());
    final result = await injector<EventRepoImpl>().getAllEventsByIdProject(id);
    result.fold(
      (failure) {
        change([], status: RxStatus.error(failure.message));
      },
      (projects) {
        if (projects?.isEmpty ?? true) {
          change([], status: RxStatus.empty());
        } else {
          eventList.assignAll(
            projects!,
          ); // Assign fetched projects to the projectList
          change(eventList, status: RxStatus.success());
        }
      },
    );
  }

  Future<void> getAllEventsByIdUser() async {
    eventList.clear();
    change([], status: RxStatus.loading());
    final result = await injector<EventRepoImpl>().getAllEventsByIdUser(
      injector<HiveHelper>().getUser()?.id ?? 0,
    );
    result.fold(
      (failure) {
        change([], status: RxStatus.error(failure.message));
      },
      (projects) {
        if (projects?.isEmpty ?? true) {
          change([], status: RxStatus.empty());
        } else {
          eventList.assignAll(
            projects!,
          ); // Assign fetched projects to the projectList
          change(eventList, status: RxStatus.success());
        }
      },
    );
  }

  /// Get all activities attached to the current project.
  Future<void> getAllActivityByProject(int id) async {
    print('[EVENT] getAllActivityByProject - projectId: $id');
    isLoadingActivities.value = true;
    final loadedActivities = <ActivityModel>[];
    final loadedActivityKeys = <String>{};

    try {
      final projectActivitiesResult =
          await injector<ActivityRepoImpl>().getAllActivityByProjectId(id);
      projectActivitiesResult.fold((failure) {
        print('[EVENT] getAllActivityByProjectId FAILED: ${failure.message}');
      }, (activities) {
        print(
            '[EVENT] getAllActivityByProjectId SUCCESS: ${activities?.length ?? 0} activities');
        for (final activity in activities ?? <ActivityModel>[]) {
          final activityKey = _activityListKey(activity, isPredefined: false);
          if (loadedActivityKeys.add(activityKey)) {
            loadedActivities.add(activity);
          }
        }
      });
    } catch (e) {
      print('[EVENT] getAllActivityByProjectId EXCEPTION: $e');
    }

    try {
      final projectLotActivitiesResult =
          await injector<ActivityRepoImpl>().getActivitiesByProjectLots(id);
      projectLotActivitiesResult.fold((failure) {
        print('[EVENT] getActivitiesByProjectLots FAILED: ${failure.message}');
      }, (activities) {
        print(
            '[EVENT] getActivitiesByProjectLots SUCCESS: ${activities?.length ?? 0} activities');
        for (final activity in activities ?? <ActivityModel>[]) {
          final activityKey = _activityListKey(activity, isPredefined: true);
          if (loadedActivityKeys.add(activityKey)) {
            loadedActivities.add(activity);
          }
        }
      });
    } catch (e) {
      print('[EVENT] getActivitiesByProjectLots EXCEPTION: $e');
    }

    if (loadedActivities.isEmpty) {
      print('[EVENT] No project activities found, using /tasks fallback');
      await getAllTasks();
      final fallbackActivities = _activityModelsFromTasks(id);
      print(
          '[EVENT] /tasks fallback activities count: ${fallbackActivities.length}');
      for (final activity in fallbackActivities) {
        final activityKey = _activityListKey(activity, isPredefined: true);
        if (loadedActivityKeys.add(activityKey)) {
          loadedActivities.add(activity);
        }
      }
    }

    print('[EVENT] Total unique activities loaded: ${loadedActivities.length}');
    activityList.assignAll(loadedActivities);
    print('[EVENT] activityList updated, length: ${activityList.length}');
    isLoadingActivities.value = false;
  }

  List<ActivityModel> _activityModelsFromTasks(int projectId) {
    return taskList
        .where((task) => task.id != null)
        .map(
          (task) => ActivityModel(
            id: task.id,
            name: task.name,
            description: task.description,
            projectId: projectId,
            lotId: task.lotId,
            lot: task.lot == null
                ? null
                : ActivityLot(
                    id: task.lot!.id,
                    name: task.lot!.name,
                    description: task.lot!.description,
                  ),
            isPredefined: true,
            taskControls: task.taskControls
                .where((control) => control.id != null)
                .map(
                  (control) => TaskActivity(
                    id: control.id,
                    status: control.status,
                    activityId: task.id,
                    taskControlId: control.id,
                    evidencePath: '',
                    description: control.description,
                    taskControl: TaskControlActivity(
                      id: control.id,
                      name: control.name,
                      description: control.description,
                      referencePath: control.referencePath,
                      taskId: control.taskId ?? task.id,
                      task: Task(
                        id: task.id,
                        name: task.name,
                        description: task.description,
                        lotId: task.lotId,
                        lot: task.lot == null
                            ? null
                            : ActivityLot(
                                id: task.lot!.id,
                                name: task.lot!.name,
                                description: task.lot!.description,
                              ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        )
        .toList();
  }

  Future<void> reloadActivitiesForCurrentProject() async {
    final projectId = idProject ?? Get.find<HomeController>().selectedIdProject;
    print('[EVENT] reloadActivitiesForCurrentProject - projectId: $projectId');
    if (projectId <= 0) {
      print(
          '[EVENT] reloadActivitiesForCurrentProject skipped: invalid projectId');
      return;
    }
    await getAllActivityByProject(projectId);
  }

  Future<void> getAllTasks() async {
    final result = await injector<ActivityRepoImpl>().getAllTasks();
    result.fold(
      (failure) {
        taskList.clear();
      },
      (tasks) {
        taskList.assignAll(tasks ?? <TaskModel>[]);
      },
    );
  }

  Map<String, List<TaskModel>> get tasksGroupedByLot {
    final grouped = <String, List<TaskModel>>{};
    for (final task in taskList) {
      grouped.putIfAbsent(task.lotName, () => <TaskModel>[]).add(task);
    }
    return Map.fromEntries(
      grouped.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  Map<String, List<ActivityModel>> get activitiesGroupedByLot {
    final grouped = <String, List<ActivityModel>>{};
    final query = activitySearchQuery.value.trim().toLowerCase();
    for (final activity in activityList) {
      final controls = activityControls(activity);
      final matchesActivity = query.isEmpty ||
          (activity.name ?? '').toLowerCase().contains(query) ||
          activity.lotName.toLowerCase().contains(query) ||
          controls.any(
            (control) =>
                (control.taskControl?.name ?? control.description ?? '')
                    .toLowerCase()
                    .contains(query),
          );
      if (!matchesActivity) continue;

      grouped
          .putIfAbsent(activity.lotName, () => <ActivityModel>[])
          .add(activity);
    }
    return Map.fromEntries(
      grouped.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  List<TaskActivity> activityControls(ActivityModel activity) =>
      activity.taskControls
          ?.where((control) => _controlId(control) != null)
          .toList() ??
      <TaskActivity>[];

  bool isActivitySelected(ActivityModel activity) => listSelectActivities.any(
        (selected) =>
            selected != null &&
            _activitySelectionKey(selected) == _activitySelectionKey(activity),
      );

  void toggleActivitySelection(ActivityModel activity) {
    final activityId = activity.id;
    if (activityId == null) return;
    final activityKey = _activitySelectionKey(activity);

    final selectedIndex = listSelectActivities.indexWhere(
      (selected) =>
          selected != null && _activitySelectionKey(selected) == activityKey,
    );
    if (selectedIndex >= 0) {
      listSelectActivities.removeAt(selectedIndex);
      selectedActivityControlIds.remove(activityKey);
    } else {
      listSelectActivities.add(activity);
      final controls = activityControls(
        activity,
      ).map(_controlId).whereType<int>().toSet();
      if (controls.isNotEmpty) {
        selectedActivityControlIds[activityKey] = controls;
      }
    }
    listSelectActivities.refresh();
    selectedActivityControlIds.refresh();
  }

  bool isActivityControlSelected(ActivityModel activity, TaskActivity control) {
    final activityId = activity.id;
    final controlId = _controlId(control);
    if (activityId == null || controlId == null) return false;
    return selectedActivityControlIds[_activitySelectionKey(activity)]
            ?.contains(
          controlId,
        ) ??
        false;
  }

  void toggleActivityControlSelection(
    ActivityModel activity,
    TaskActivity control,
  ) {
    final activityId = activity.id;
    final controlId = _controlId(control);
    if (activityId == null || controlId == null) return;
    final activityKey = _activitySelectionKey(activity);

    final current = selectedActivityControlIds[activityKey] ?? <int>{};
    if (current.contains(controlId)) {
      current.remove(controlId);
    } else {
      current.add(controlId);
    }

    if (current.isEmpty) {
      selectedActivityControlIds.remove(activityKey);
      listSelectActivities.removeWhere(
        (selected) =>
            selected != null && _activitySelectionKey(selected) == activityKey,
      );
    } else {
      selectedActivityControlIds[activityKey] = current;
      if (!isActivitySelected(activity)) {
        listSelectActivities.add(activity);
      }
    }

    listSelectActivities.refresh();
    selectedActivityControlIds.refresh();
  }

  int selectedActivityControlCount(ActivityModel activity) {
    final activityId = activity.id;
    if (activityId == null) return 0;
    return selectedActivityControlIds[_activitySelectionKey(activity)]
            ?.length ??
        0;
  }

  int? _controlId(TaskActivity control) =>
      control.taskControlId ?? control.taskControl?.id ?? control.id;

  void updateActivitySearch(String value) {
    activitySearchQuery.value = value;
  }

  void clearActivitySearch() {
    activitySearchController.clear();
    activitySearchQuery.value = '';
  }

  String _activityListKey(
    ActivityModel activity, {
    required bool isPredefined,
  }) =>
      '${isPredefined ? 'predefined' : 'activity'}-${activity.id ?? 0}-${activity.lotId ?? 0}-${activity.name ?? ''}';

  String _activitySelectionKey(ActivityModel activity) =>
      _activityListKey(activity, isPredefined: activity.isPredefined);

  bool isTaskSelected(TaskModel task) =>
      listSelectTasks.any((selectedTask) => selectedTask?.id == task.id);

  void toggleTaskSelection(TaskModel task) {
    final selectedIndex = listSelectTasks.indexWhere(
      (selectedTask) => selectedTask?.id == task.id,
    );
    if (selectedIndex >= 0) {
      listSelectTasks.removeAt(selectedIndex);
    } else {
      listSelectTasks.add(task);
    }
    listSelectTasks.refresh();
  }

  void toggleEventUserSelection(User? user) {
    if (user?.id == null) return;
    final selectedIndex = selectedEventUsers.indexWhere(
      (element) => element?.id == user!.id,
    );
    if (selectedIndex >= 0) {
      selectedEventUsers.removeAt(selectedIndex);
    } else {
      selectedEventUsers.add(user);
    }
  }

  /// Get All Activity
  Future<EventModel?> getEventById(int id, BuildContext context) async {
    final result = await injector<EventRepoImpl>().getEventById(id);
    return result.fold(
      (failure) {
        Helper.showSnackBar(failure.message, context, SnackBarType.error);
        return null;
      },
      (event) {
        // Store the event in the currentEventModel property
        currentEventModel.value = event;
        return event;
      },
    );
  }

  void loadEventForUpdate(EventModel event) {
    clearData();
    idEvent = event.id;
    idProject = event.projectId ?? idProject;
    nameEvent = event.name;

    final eventName = event.name ?? '';
    if (predefinedEventTypes.contains(eventName)) {
      selectedEventType.value = eventName;
      isCustomEventSelected.value = false;
    } else {
      selectedEventType.value = 'Autre...';
      isCustomEventSelected.value = true;
      eventNameController.text = eventName;
    }

    eventDescriptionController.text = event.description ?? '';
    eventLocationController.text = event.zone ?? '';
    eventDateController.text = _dateTextForInput(event.date);
    eventStartTimeController.text = event.startHour ?? '';
    eventEndTimeController.text = event.endHour ?? '';
    hasSelectedLocation.value = eventLocationController.text.isNotEmpty;
    calculateDuration();

    final selectedUserIds = event.eventUsers
            ?.map((eventUser) => eventUser.userId ?? eventUser.user?.id)
            .whereType<int>()
            .toSet() ??
        <int>{};
    selectedEventUsers.assignAll(
      listUsers.where((user) => selectedUserIds.contains(user?.id)),
    );

    final selectedActivityIds = event.activities
            ?.map((eventActivity) => eventActivity.activity?.id)
            .whereType<int>()
            .toSet() ??
        <int>{};
    listSelectActivities.assignAll(
      activityList.where(
        (activity) => selectedActivityIds.contains(activity.id),
      ),
    );
    selectedActivityControlIds.clear();
    for (final activity in listSelectActivities.whereType<ActivityModel>()) {
      final activityId = activity.id;
      if (activityId == null) continue;
      final controls = activityControls(
        activity,
      ).map(_controlId).whereType<int>().toSet();
      if (controls.isNotEmpty) {
        selectedActivityControlIds[_activitySelectionKey(activity)] = controls;
      }
    }
    selectedActivityControlIds.refresh();
  }

  String _dateTextForInput(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) return rawDate;
    return Helper.formatDate(parsed);
  }

  EventModel _buildEventPayload() {
    final String eventName = isCustomEventSelected.value
        ? eventNameController.text
        : selectedEventType.value;
    final selectedUserIds = selectedEventUsers
        .map((user) => user?.id)
        .whereType<int>()
        .toSet()
        .toList();
    final selectedActivities = listSelectActivities
        .whereType<ActivityModel>()
        .where((activity) => activity.id != null)
        .toList();

    return EventModel(
      projectId: idProject,
      userId: injector<HiveHelper>().getUser()?.id,
      description: eventDescriptionController.text,
      name: eventName,
      title: eventName,
      startHour: eventStartTimeController.text,
      endHour: eventEndTimeController.text,
      date: Helper.textToIsoFormat(eventDateController.text),
      zone: eventLocationController.text,
      participantIds: selectedUserIds,
      activityIds: const [],
      eventData: selectedUserIds.isEmpty
          ? []
          : selectedUserIds.map((id) => EventData(userId: id)).toList(),
      eventActivityData: selectedActivities
          .map(
            (activity) => EventActivityData(
              activityId: activity.id,
              isPredefined: activity.isPredefined,
              taskControlIds:
                  selectedActivityControlIds[_activitySelectionKey(activity)]
                          ?.toList() ??
                      [],
            ),
          )
          .toList(),
    );
  }

  ///ADD Event
  Future<void> addEvent({required BuildContext context}) async {
    isLoading.toggle();
    if (listSelectActivities.isEmpty) {
      Helper.showSnackBar(
        "Veuillez d'abord sélectionner au moins une activité",
        context,
        SnackBarType.error,
      );
      isLoading.value = false;
      return;
    }
    try {
      final result = await injector<EventRepoImpl>().addEvent(
        _buildEventPayload(),
      );
      await result.fold(
        (l) {
          Helper.showSnackBar(l.message, context, SnackBarType.error);
        },
        (r) async {
          clearData();
          if (idProject != null) {
            await getAllEventsByIdProject(idProject!);
          }
          Get.back(result: true);
          Helper.showSnackBar(
            'Votre événement a été créé avec succès',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur lors de la création: $e');
    } finally {
      clearData();
      isLoading.toggle();
    }
  }

  Future<void> updateEvent({required BuildContext context}) async {
    if (idEvent == null) {
      Helper.showSnackBar(
        "Impossible de modifier cet événement.",
        context,
        SnackBarType.error,
      );
      return;
    }
    isLoading.value = true;
    if (listSelectActivities.isEmpty) {
      Helper.showSnackBar(
        "Veuillez d'abord sélectionner au moins une activité",
        context,
        SnackBarType.error,
      );
      isLoading.value = false;
      return;
    }
    try {
      final result = await injector<EventRepoImpl>().updateEvent(
        idEvent!,
        _buildEventPayload(),
      );
      await result.fold(
        (l) {
          Helper.showSnackBar(l.message, context, SnackBarType.error);
        },
        (r) async {
          final updatedEvent = await getEventById(idEvent!, context);
          if (updatedEvent != null) {
            currentEventModel.value = updatedEvent;
          }
          if (idProject != null) {
            await getAllEventsByIdProject(idProject!);
          }
          clearData();
          Get.back(result: true);
          Helper.showSnackBar(
            'Votre événement a été modifié avec succès',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (e) {
      Get.snackbar('Erreur', 'Erreur lors de la modification: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void setMapLocation(double lat, double lng) {
    selectedLatitude.value = lat;
    selectedLongitude.value = lng;
    hasSelectedLocation.value = true;

    eventLocationController.text =
        '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

    update();
  }

  void clearData() {
    eventNameController.clear();
    eventDescriptionController.clear();
    eventLocationController.clear();
    eventDateController.clear();
    eventStartTimeController.clear();
    eventEndTimeController.clear();
    activitySearchController.clear();

    listSelectUsers.clear();
    selectedEventUsers.clear();
    listSelectActivities.clear();
    listSelectTasks.clear();
    selectedActivityControlIds.clear();
    activitySearchQuery.value = '';

    duration.value = '';

    isCustomEventSelected.value = false;

    selectedLatitude.value = 0.0;
    selectedLongitude.value = 0.0;
    hasSelectedLocation.value = false;

    if (predefinedEventTypes.isNotEmpty) {
      selectedEventType.value = predefinedEventTypes[0];
    }
  }

  void calculateDuration() {
    final startTimeText = eventStartTimeController.text;
    final endTimeText = eventEndTimeController.text;
    duration.value = Helper.calculateDuration(startTimeText, endTimeText);
  }
}
