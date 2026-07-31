import '../../../activity/activity.dart';
import '../../../../core/helpers/safe_number.dart';
import '../../../home/data/models/planning.dart';
import '../../../login/data/models/user.dart';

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

List<String> _stringListFromJsonValue(dynamic value) {
  if (value is List) {
    return value
        .map((item) => _stringFromJsonValue(item))
        .where((item) => item.isNotEmpty)
        .toList();
  }
  if (value is Map) {
    final dynamic nested = value['permissionSlugs'] ??
        value['permissions'] ??
        value['roles'] ??
        value['items'];
    return _stringListFromJsonValue(nested);
  }
  if (value is String && value.isNotEmpty) {
    return [value];
  }
  return [];
}

class LotModelMapper {
  static List<LotModel>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return entity.map((e) => LotModel.fromJson(e)).toList();
      } else {
        return null; // or handle it accordingly based on your requirements
      }
    } catch (e) {
      rethrow;
    }
  }
}

class LotModel {
  int? id;
  String? name;
  String? description;
  String? startDate;
  String? endDate;
  double? budget;
  String? localisation;
  String? latitude;
  String? longitude;
  bool? isActive;
  String? color;
  String? delaiUnity;
  int? delai;
  int? parentId;
  List<ActivityProjects>? activityProjects;
  List<UserProjectPermissions>? userProjectPermissions;
  List<UserProjects>? userProjects;
  List<int>? listIdPlannings;
  List<Planning>? plannings;
  int? countofReserve;

  LotModel({
    this.id,
    this.name,
    this.description,
    this.startDate,
    this.endDate,
    this.budget,
    this.localisation,
    this.latitude,
    this.longitude,
    this.isActive,
    this.color,
    this.delaiUnity,
    this.delai,
    this.parentId,
    this.activityProjects,
    this.userProjectPermissions,
    this.userProjects,
    this.listIdPlannings,
    this.plannings,
    this.countofReserve,
  });

  LotModel.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Lot.name');
    description = _stringFromJsonValue(json['description'], 'Lot.description');
    startDate = _stringFromJsonValue(json['startDate'], 'Lot.startDate');
    endDate = _stringFromJsonValue(json['endDate'], 'Lot.endDate');
    budget = safeDouble(json['budget']);
    localisation =
        _stringFromJsonValue(json['localisation'], 'Lot.localisation');
    latitude = _stringFromJsonValue(json['latitude'], 'Lot.latitude');
    longitude = _stringFromJsonValue(json['longitude'], 'Lot.longitude');
    isActive = json['isActive'];
    color = _stringFromJsonValue(json['color'], 'Lot.color');
    delaiUnity = _stringFromJsonValue(json['delai_unity'], 'Lot.delai_unity');
    delai = safeInt(json['delai']);
    countofReserve = safeInt(json['countofReserve']);
    parentId = safeNullableInt(json['parentId']);
    if (json['activityProjects'] != null) {
      activityProjects = <ActivityProjects>[];
      json['activityProjects'].forEach((v) {
        activityProjects!.add(ActivityProjects.fromJson(v));
      });
    }
    if (json['userProjectPermissions'] != null) {
      userProjectPermissions = <UserProjectPermissions>[];
      json['userProjectPermissions'].forEach((v) {
        userProjectPermissions!.add(UserProjectPermissions.fromJson(v));
      });
    }
    if (json['userProjects'] != null) {
      userProjects = <UserProjects>[];
      json['userProjects'].forEach((v) {
        userProjects!.add(UserProjects.fromJson(v));
      });
    }
    if (json['listIdPlanning'] != null) {
      listIdPlannings = (json['listIdPlanning'] as List).map(safeInt).toList();
    }
    if (json['plannings'] != null) {
      plannings = <Planning>[];
      json['plannings'].forEach((v) {
        plannings!.add(Planning.fromJson(v));
      });
    }
  }

  LotModel copyWith({
    int? id,
    String? name,
    String? description,
    String? startDate,
    String? endDate,
    double? budget,
    String? localisation,
    bool? isActive,
    String? color,
    String? delaiUnity,
    int? delai,
    int? parentId,
    List<ActivityProjects>? activityProjects,
    List<UserProjectPermissions>? userProjectPermissions,
    List<UserProjects>? userProjects,
    List<int>? listIdPlannings,
    List<Planning>? plannings,
    int? countofReserve,
  }) =>
      LotModel(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        budget: budget ?? this.budget,
        localisation: localisation ?? this.localisation,
        isActive: isActive ?? this.isActive,
        color: color ?? this.color,
        delaiUnity: delaiUnity ?? this.delaiUnity,
        delai: delai ?? this.delai,
        parentId: parentId ?? this.parentId,
        activityProjects: activityProjects ?? this.activityProjects,
        userProjectPermissions:
            userProjectPermissions ?? this.userProjectPermissions,
        userProjects: userProjects ?? this.userProjects,
        listIdPlannings: listIdPlannings ?? this.listIdPlannings,
        plannings: plannings ?? this.plannings,
        countofReserve: countofReserve ?? this.countofReserve,
      );

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['name'] = name;
    data['description'] = description;
    data['startDate'] = startDate;
    data['endDate'] = endDate;
    data['budget'] = budget;
    data['localisation'] = localisation;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['color'] = color;
    data['delai_unity'] = delaiUnity;
    data['delai'] = delai;
    data['isActive'] = isActive;
    data['parentId'] = parentId;
    data['activityProjects'] =
        activityProjects?.map((v) => v.toJson()).toList() ?? [];
    data['userProjectPermissions'] =
        userProjectPermissions?.map((v) => v.toJson()).toList() ?? [];
    data['userProjects'] = userProjects?.map((v) => v.toJson()).toList() ?? [];
    data['listIdPlanning'] = listIdPlannings;
    return data;
  }
}

class ActivityProjects {
  int? id;
  String? startDate;
  String? endDate;
  int? defectId;
  int? projectId;
  int? activityId;
  ActivityModel? activity;

  ActivityProjects(
      {this.id,
      this.startDate,
      this.endDate,
      this.defectId,
      this.projectId,
      this.activityId,
      this.activity});

  ActivityProjects.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    startDate =
        _stringFromJsonValue(json['startDate'], 'Lot.Activity.startDate');
    endDate = _stringFromJsonValue(json['endDate'], 'Lot.Activity.endDate');
    defectId = safeNullableInt(json['defectId']);
    projectId = safeInt(json['projectId']);
    activityId = safeInt(json['activityId']);
    activity = json['activity'] != null
        ? ActivityModel.fromJson(json['activity'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['startDate'] = startDate;
    data['endDate'] = endDate;
    data['defectId'] = defectId;
    data['projectId'] = projectId;
    data['activityId'] = activityId;
    if (activity != null) {
      data['activity'] = activity!.toJson();
    }
    return data;
  }
}

class UserProjectPermissions {
  int? projectId;
  int? userId;
  List<String>? permissionSlugs;

  UserProjectPermissions({
    this.projectId,
    this.userId,
    this.permissionSlugs,
  });

  UserProjectPermissions.fromJson(Map<String, dynamic> json) {
    projectId = safeInt(json['projectId']);
    userId = safeInt(json['userId']);
    final rawPermissionSlugs =
        json['permissionSlugs'] ?? json['permissions'] ?? json['roles'];
    print(
      '[JSON DEBUG] Lot.UserProjectPermissions.permissionSlugs '
      'runtimeType=${rawPermissionSlugs.runtimeType} value=$rawPermissionSlugs',
    );
    permissionSlugs = _stringListFromJsonValue(rawPermissionSlugs);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['projectId'] = projectId;
    data['userId'] = userId;
    data['permissionSlugs'] = permissionSlugs;
    return data;
  }
}

class UserProjects {
  int? id;
  int? userId;
  String? role;
  int? projectId;
  User? user;

  UserProjects({this.id, this.userId, this.projectId, this.user, this.role});

  UserProjects.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    userId = safeInt(json['userId']);
    final rawRole = json['role'];
    print(
      '[JSON DEBUG] Lot.UserProjects.role '
      'runtimeType=${rawRole.runtimeType} value=$rawRole',
    );
    role = _stringFromJsonValue(rawRole, 'Lot.UserProjects.role');
    projectId = safeInt(json['projectId']);
    user = json['user'] != null ? User.fromJson(json['user']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['userId'] = userId;
    data['role'] = role;
    data['projectId'] = projectId;
    if (user != null) {
      data['user'] = user!.toJson();
    }

    return data;
  }
}

class Role {
  int? id;
  String? name;
  String? slug;

  Role({this.id, this.name, this.slug});

  Role.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Lot.Role.name');
    slug = _stringFromJsonValue(json['slug'], 'Lot.Role.slug');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['slug'] = slug;
    return data;
  }
}
