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

class Planning {
  int? id;
  String? name;
  String? description;
  bool? isActive;
  int? parentId;
  int? fileId;
  int? projectId;

  Planning({
    this.id,
    this.name,
    this.description,
    this.isActive,
    this.parentId,
    this.fileId,
    this.projectId,
  });

  Planning.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Planning.name');
    description =
        _stringFromJsonValue(json['description'], 'Planning.description');
    isActive = json['isActive'];
    parentId = safeNullableInt(json['parentId']);
    fileId = safeNullableInt(json['fileId']);
    projectId = safeNullableInt(json['projectId']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['name'] = name;
    data['description'] = description;
    data['isActive'] = isActive;
    data['parentId'] = parentId;
    data['fileId'] = fileId;
    data['projectId'] = projectId;
    return data;
  }
}
