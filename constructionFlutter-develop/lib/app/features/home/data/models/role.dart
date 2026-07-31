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

class RoleModelMapper {
  static List<RoleModel>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return entity.map((e) => RoleModel.fromJson(e)).toList();
      } else {
        return null; // or handle it accordingly based on your requirements
      }
    } catch (e) {
      rethrow;
    }
  }
}

class RoleModel {
  int? id;
  String? name;
  String? slug;

  RoleModel({
    this.name,
    this.slug,
    this.id,
  });

  RoleModel.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Role.name');
    slug = _stringFromJsonValue(json['slug'], 'Role.slug');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['name'] = name;
    data['slug'] = slug;
    return data;
  }
}
