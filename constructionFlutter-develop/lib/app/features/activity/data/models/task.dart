import '../../../../core/helpers/safe_number.dart';

class TaskModelMapper {
  static List<TaskModel>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return (entity).map((e) => TaskModel.fromJson(e)).toList();
      } else {
        return null; // or handle it accordingly based on your requirements
      }
    } catch (e) {
      rethrow;
    }
  }
}

class TaskModel {
  TaskModel({
    required this.id,
    required this.name,
    required this.description,
    required this.taskControls,
    this.lotId,
    this.lot,
  });

  final int? id;
  final String? name;
  final String? description;
  final int? lotId;
  final TaskLotModel? lot;
  final List<TaskControl> taskControls;

  String get lotName {
    final name = lot?.name?.trim();
    return name == null || name.isEmpty ? 'Sans lot' : name;
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
        id: safeInt(json['id']),
        name: json['name'],
        description: json['description'],
        lotId: safeNullableInt(json['lotId']),
        lot: json['lot'] == null ? null : TaskLotModel.fromJson(json['lot']),
        taskControls: json['taskControls'] == null
            ? []
            : List<TaskControl>.from(
                json['taskControls']!.map((x) => TaskControl.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'lotId': lotId,
        'lot': lot?.toJson(),
        'taskControls': taskControls.map((x) => x.toJson()).toList(),
      };

  @override
  String toString() =>
      '$id, $name, $description, $lotId, $lot, $taskControls, ';
}

class TaskLotModel {
  TaskLotModel({
    required this.id,
    required this.name,
    this.description,
  });

  final int? id;
  final String? name;
  final String? description;

  factory TaskLotModel.fromJson(Map<String, dynamic> json) => TaskLotModel(
        id: safeInt(json['id']),
        name: json['name'],
        description: json['description'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };

  @override
  String toString() => '$id, $name, $description';
}

class TaskControl {
  TaskControl({
    required this.id,
    required this.name,
    required this.description,
    required this.referencePath,
    required this.status,
    required this.taskId,
  });

  final int? id;
  final String? name;
  final String? description;
  final String? referencePath;
  final String? status;
  final int? taskId;

  factory TaskControl.fromJson(Map<String, dynamic> json) => TaskControl(
        id: safeInt(json['id']),
        name: json['name'],
        description: json['description'],
        referencePath: json['referencePath'],
        status: json['status'],
        taskId: safeInt(json['taskId']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'referencePath': referencePath,
        'status': status,
        'taskId': taskId,
      };

  @override
  String toString() =>
      '$id, $name, $description, $referencePath, $status, $taskId, ';
}

class TaskActivityControl {
  TaskActivityControl({
    this.id,
    this.name,
    this.description,
    this.referencePath,
    this.taskId,
  });

  final int? id;
  final String? name;
  final String? description;
  final String? referencePath;
  final int? taskId;

  factory TaskActivityControl.fromJson(Map<String, dynamic> json) =>
      TaskActivityControl(
        id: safeInt(json['id']),
        name: json['name'],
        description: json['description'],
        referencePath: json['referencePath'],
        taskId: safeInt(json['taskId']),
      );
}
