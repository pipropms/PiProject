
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

class NotificationModelMapper {
  static List<NotificationModel>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return (entity).map((e) => NotificationModel.fromJson(e)).toList();
      } else {
        return null; // or handle it accordingly based on your requirements
      }
    } catch (e) {
      rethrow;
    }
  }
}

class NotificationModel {
  NotificationModel({
    required this.id,
    required this.userId,
    required this.entityId,
    required this.entity,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.read,
  });

  final int? id;
  final int? userId;
  final int? entityId;
  final String? entity;
  final String? message;
  final String? status;

  final DateTime? createdAt;
  final bool? read;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json["status"];
    print(
      '[JSON DEBUG] NotificationModel.status '
      'runtimeType=${rawStatus.runtimeType} value=$rawStatus',
    );

    return NotificationModel(
      id: json["id"],
      userId: json["userId"],
      entityId: json["entityId"],
      entity: _stringFromJsonValue(json["entity"], 'Notification.entity'),
      message: _stringFromJsonValue(json["message"], 'Notification.message'),
      status: _stringFromJsonValue(rawStatus, 'Notification.status'),
      createdAt: DateTime.tryParse(json["createdAt"] ?? ""),
      read: json["read"],
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "userId": userId,
        "entityId": entityId,
        "entity": entity,
        "message": message,
        "createdAt": createdAt?.toIso8601String(),
        "read": read,
      };

  @override
  String toString() {
    return "$id, $userId, $entity, $message, $createdAt, $read, $entityId";
  }
}
