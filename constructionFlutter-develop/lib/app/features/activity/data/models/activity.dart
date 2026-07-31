import '../../../../core/helpers/safe_number.dart';

String _stringFromJsonValue(dynamic value, [String fieldName = '']) {
  if (fieldName.isNotEmpty) {
    print(
      '[JSON DEBUG] $fieldName runtimeType=${value.runtimeType} value=$value',
    );
  }
  if (value is String) {
    return value;
  }
  if (value is List) {
    return value.isNotEmpty ? _stringFromJsonValue(value.first) : '';
  }
  if (value is Map) {
    return _stringFromJsonValue(
      value['name'] ?? value['slug'] ?? value['role'] ?? value['label'],
    );
  }
  return value?.toString() ?? '';
}

class ActivityModelMapper {
  static List<ActivityModel>? transformToModel(final entity) {
    try {
      if (entity == null) return null;

      List<dynamic> list;
      if (entity is List) {
        list = entity;
      } else if (entity is Map) {
        // Handle nested lot response: { "activities": [...] }
        final activities = entity['activities'];
        if (activities is List) {
          list = activities;
        } else {
          return null;
        }
      } else {
        return null;
      }
      return list.map((e) => ActivityModel.fromJson(e)).toList();
    } catch (e) {
      rethrow;
    }
  }
}

class ActivityModel {
  ActivityModel(
      {this.id,
      this.name,
      this.description,
      this.delai,
      this.delaiUnity,
      this.documentation,
      this.zone,
      this.projectId,
      this.menuItems,
      this.defectActivities,
      this.eventItems,
      this.eventActivities,
      this.lotId,
      this.lot,
      this.taskControlsIds,
      this.activityUsersIds,
      this.activityUsers,
      this.isPredefined = false,
      this.taskControls});

  final int? id;
  final String? name;
  final int? delai;
  final String? delaiUnity;
  final String? description;
  final String? documentation;
  final String? zone;
  final int? projectId;
  final List<int>? menuItems;
  final List<int>? defectActivities;
  final List<int>? eventItems;
  final List<int>? eventActivities;
  final int? lotId;
  final ActivityLot? lot;
  final List<int>? taskControlsIds;
  final List<int?>? activityUsersIds;
  final List<ActivityUser>? activityUsers;
  final bool isPredefined;
  final List<TaskActivity>? taskControls;

  String get lotName {
    final directLotName = lot?.name?.trim();
    if (directLotName != null && directLotName.isNotEmpty) {
      return directLotName;
    }

    final nestedLotNames = taskControls?.allLotNames ?? [];
    if (nestedLotNames.isNotEmpty) {
      return nestedLotNames.first ?? 'Sans lot';
    }

    return 'Sans lot';
  }

  factory ActivityModel.fromJson(Map<String, dynamic> json) => ActivityModel(
        id: safeInt(json['id']),
        name: _stringFromJsonValue(json['name'], 'Activity.name'),
        delai: safeInt(json['delai']),
        taskControls:
            (json['taskControls'] ?? json['controlActivities']) == null
                ? []
                : List<TaskActivity>.from(
                    (json['taskControls'] ?? json['controlActivities'])!
                        .map((x) => TaskActivity.fromJson(x))),
        delaiUnity:
            _stringFromJsonValue(json['delai_unity'], 'Activity.delai_unity'),
        description:
            _stringFromJsonValue(json['description'], 'Activity.description'),
        documentation: _stringFromJsonValue(
          json['documentation'],
          'Activity.documentation',
        ),
        zone: _stringFromJsonValue(json['zone'], 'Activity.zone'),
        projectId: safeNullableInt(json['projectId']),
        lotId: safeNullableInt(json['lotId']),
        lot: json['lot'] == null ? null : ActivityLot.fromJson(json['lot']),
        isPredefined: json['isPredefined'] == true,
        activityUsers: json['activityUsers'] == null
            ? []
            : List<ActivityUser>.from(
                json['activityUsers']!.map((x) => ActivityUser.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'documentation': documentation,
        'delai': delai,
        'delai_unity': delaiUnity,
        'zone': zone,
        'projectId': projectId,
        'menuItems': menuItems?.map((x) => x).toList(),
        'defectActivities': defectActivities?.map((x) => x).toList(),
        'eventItems': eventItems?.map((x) => x).toList(),
        'eventActivities': eventActivities?.map((x) => x).toList(),
        'lotId': lotId,
        'lot': lot?.toJson(),
        'taskControlsIds': taskControlsIds?.map((x) => x).toList(),
        'activityUsers': activityUsersIds?.map((x) => x).toList(),
      };

  @override
  String toString() =>
      '$name, $description, $documentation, $zone, $projectId, $menuItems, $defectActivities, $eventItems, $eventActivities, $taskControlsIds, ';
}

class ActivityLot {
  ActivityLot({
    required this.id,
    required this.name,
    this.description,
  });

  final int? id;
  final String? name;
  final String? description;

  factory ActivityLot.fromJson(Map<String, dynamic> json) => ActivityLot(
        id: safeInt(json['id']),
        name: _stringFromJsonValue(json['name'], 'Activity.Lot.name'),
        description: _stringFromJsonValue(
          json['description'],
          'Activity.Lot.description',
        ),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };
}

class ActivityUser {
  ActivityUser({
    required this.id,
    required this.activityId,
    required this.userId,
    required this.user,
  });

  final int? id;
  final int? activityId;
  final int? userId;
  final UserImageActivity? user;

  factory ActivityUser.fromJson(Map<String, dynamic> json) => ActivityUser(
        id: safeInt(json['id']),
        activityId: safeInt(json['activityId']),
        userId: safeInt(json['userId']),
        user: json['user'] == null
            ? null
            : UserImageActivity.fromJson(json['user']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'activityId': activityId,
        'userId': userId,
        'user': user?.toJson(),
      };

  @override
  String toString() => '$id, $activityId, $userId, $user, ';
}

class UserImageActivity {
  UserImageActivity({
    required this.firstname,
    required this.lastname,
    required this.image,
  });

  final String? firstname;
  final String? lastname;
  final Image? image;

  factory UserImageActivity.fromJson(Map<String, dynamic> json) =>
      UserImageActivity(
        firstname:
            _stringFromJsonValue(json['firstname'], 'Activity.User.firstname'),
        lastname:
            _stringFromJsonValue(json['lastname'], 'Activity.User.lastname'),
        image: json['image'] == null ? null : Image.fromJson(json['image']),
      );

  Map<String, dynamic> toJson() => {
        'firstname': firstname,
        'lastname': lastname,
        'image': image?.toJson(),
      };

  @override
  String toString() => '$firstname, $lastname, $image, ';
}

class Image {
  Image({
    required this.path,
  });

  final String? path;

  factory Image.fromJson(Map<String, dynamic> json) => Image(
        path: _stringFromJsonValue(json['path'], 'Activity.Image.path'),
      );

  Map<String, dynamic> toJson() => {
        'path': path,
      };

  @override
  String toString() => '$path, ';
}

class TaskActivity {
  TaskActivity({
    required this.id,
    required this.status,
    required this.activityId,
    required this.taskControlId,
    required this.evidencePath,
    required this.description,
    required this.taskControl,
  });

  final int? id;
  final String? status;
  final int? activityId;
  final int? taskControlId;
  final String? evidencePath;
  final String? description;
  final TaskControlActivity? taskControl;

  factory TaskActivity.fromJson(Map<String, dynamic> json) {
    TaskControlActivity? taskControl;
    if (json['taskControl'] != null) {
      taskControl = TaskControlActivity.fromJson(json['taskControl']);
    } else if (json['label'] != null || json['name'] != null) {
      // Handle flat control activity objects from nested lot response
      taskControl = TaskControlActivity(
        id: safeInt(json['id']),
        name: _stringFromJsonValue(
          json['label'] ?? json['name'],
          'Activity.TaskControl.name',
        ),
        description: '',
        referencePath: '',
        taskId: null,
        task: null,
      );
    }

    return TaskActivity(
      id: safeInt(json["id"]),
      status: _stringFromJsonValue(json["status"], 'Activity.Task.status'),
      activityId: safeInt(json["activityId"]),
      taskControlId: safeInt(json["taskControlId"]),
      evidencePath: _stringFromJsonValue(
        json["evidencePath"],
        'Activity.Task.evidencePath',
      ),
      description: _stringFromJsonValue(
        json["description"] ?? json["label"],
        'Activity.Task.description',
      ),
      taskControl: taskControl,
    );
  }
}

class TaskControlActivity {
  TaskControlActivity({
    required this.id,
    required this.name,
    required this.description,
    required this.referencePath,
    required this.taskId,
    required this.task,
  });

  final int? id;
  final String? name;
  final String? description;
  final String? referencePath;
  final int? taskId;
  final Task? task;

  factory TaskControlActivity.fromJson(Map<String, dynamic> json) {
    return TaskControlActivity(
      id: safeInt(json["id"]),
      name: _stringFromJsonValue(
        json["name"] ?? json["label"],
        'Activity.TaskControl.name',
      ),
      description: _stringFromJsonValue(
        json["description"],
        'Activity.TaskControl.description',
      ),
      referencePath: _stringFromJsonValue(
        json["referencePath"],
        'Activity.TaskControl.referencePath',
      ),
      taskId: safeInt(json["taskId"]),
      task: json["task"] == null ? null : Task.fromJson(json["task"]),
    );
  }
}

class Task {
  Task({
    required this.id,
    required this.name,
    required this.description,
    this.lotId,
    this.lot,
  });

  final int? id;
  final String? name;
  final String? description;
  final int? lotId;
  final ActivityLot? lot;

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: safeInt(json["id"]),
        name: _stringFromJsonValue(json["name"], 'Activity.NestedTask.name'),
        description: _stringFromJsonValue(
          json["description"],
          'Activity.NestedTask.description',
        ),
        lotId: safeNullableInt(json['lotId']),
        lot: json['lot'] == null ? null : ActivityLot.fromJson(json['lot']),
      );
}

extension TaskActivityListExtensions on List<TaskActivity> {
  /// Get all Task names from the nested TaskControlActivity.task
  List<String?> get allTaskNames =>
      map((taskActivity) => taskActivity.taskControl?.task?.name)
          .where((name) => name != null)
          .toSet()
          .toList();

  List<String?> get allLotNames =>
      map((taskActivity) => taskActivity.taskControl?.task?.lot?.name)
          .where((name) => name != null)
          .toSet()
          .toList();

  /// Get all TaskControlActivity objects (non-null)
  List<TaskControlActivity> get allTaskControlActivities =>
      map((taskActivity) => taskActivity.taskControl)
          .where((taskControl) => taskControl != null)
          .cast<TaskControlActivity>()
          .toList();
}
