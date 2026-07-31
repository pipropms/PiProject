int? _intFromJsonValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

class ZoneModelMapper {
  static List<ZoneModel>? transformToModel(final Object? entity) {
    if (entity == null || entity is! List) return null;

    return entity
        .whereType<Map>()
        .map((e) => ZoneModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}

class ZoneModel {
  ZoneModel({
    this.id,
    this.name,
    this.description,
    this.fileId,
    this.projectId,
    this.fileZone,
  });

  final int? id;
  final String? name;
  final String? description;
  final int? fileId;
  final int? projectId;
  final ZoneFile? fileZone;

  factory ZoneModel.fromJson(Map<String, dynamic> json) => ZoneModel(
    id: _intFromJsonValue(json['id']),
    name: json['name']?.toString(),
    description: json['description']?.toString(),
    fileId: _intFromJsonValue(json['fileId']),
    projectId: _intFromJsonValue(json['projectId']),
    fileZone: json['file'] is Map
        ? ZoneFile.fromJson(Map<String, dynamic>.from(json['file'] as Map))
        : null,
  );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
      'description': description,
      'projectId': projectId,
    };

    if (fileId != null) {
      data['fileId'] = fileId;
    }

    return data;
  }
}

class ZoneFile {
  ZoneFile({
    this.id,
    this.path,
    this.name,
    this.folderId,
    this.size,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String? path;
  final String? name;
  final dynamic folderId;
  final dynamic size;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ZoneFile.fromJson(Map<String, dynamic> json) => ZoneFile(
    id: _intFromJsonValue(json['id']),
    path: json['path']?.toString(),
    name: json['name']?.toString(),
    folderId: json['folderId'],
    size: json['size'],
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'path': path,
    'name': name,
    'folderId': folderId,
    'size': size,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}
