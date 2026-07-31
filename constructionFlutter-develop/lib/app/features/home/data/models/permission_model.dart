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

List<String> _stringListFromJsonValue(dynamic value) {
  if (value is List) {
    return value
        .map((item) => _stringFromJsonValue(item))
        .where((item) => item.isNotEmpty)
        .toList();
  }
  if (value is Map) {
    final dynamic nested = value['permissionSlugs'] ??
        value['permissionSlug'] ??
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

class PermissionProjectModel {
  PermissionProjectModel({
    this.projectName,
    this.permissionSlugs,
    this.idOwner,
  });

  final String? projectName;
  final List<String>? permissionSlugs;
  final int? idOwner;

  factory PermissionProjectModel.fromJson(Map<String, dynamic> json) {
    final rawPermissionSlugs =
        json['permissionSlugs'] ?? json['permissions'] ?? json['roles'];
    print(
      '[JSON DEBUG] PermissionProjectModel.permissionSlugs '
      'runtimeType=${rawPermissionSlugs.runtimeType} value=$rawPermissionSlugs',
    );

    return PermissionProjectModel(
      projectName:
          _stringFromJsonValue(json['projectName'], 'Permission.projectName'),
      idOwner: safeInt(json['idOwner']),
      permissionSlugs: _stringListFromJsonValue(rawPermissionSlugs),
    );
  }

  Map<String, dynamic> toJson() => {
        'projectName': projectName,
        'idOwner': idOwner,
        'permissionSlugs': permissionSlugs?.map((x) => x).toList(),
      };
}
