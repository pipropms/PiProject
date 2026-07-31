
String _stringFromJsonValue(dynamic value, [String fieldName = '']) {
  if (value is String) return value;
  if (value is List)
    return value.isNotEmpty ? _stringFromJsonValue(value.first) : '';
  if (value is Map)
    return _stringFromJsonValue(
        value['name'] ?? value['slug'] ?? value['role'] ?? value['label']);
  return value?.toString() ?? '';
}

class PredefinedLotModelMapper {
  static List<PredefinedLotModel>? transformToModel(final entity) {
    if (entity != null && entity is List) {
      return entity.map((e) => PredefinedLotModel.fromJson(e)).toList();
    }
    return null;
  }
}

class PredefinedLotModel {
  int? id;
  String? name;
  String? description;
  int? projectId;

  PredefinedLotModel({
    this.id,
    this.name,
    this.description,
    this.projectId,
  });

  factory PredefinedLotModel.fromJson(Map<String, dynamic> json) {
    return PredefinedLotModel(
      id: json['id'],
      name: _stringFromJsonValue(json['name'], 'Lot.name'),
      description: _stringFromJsonValue(json['description'], 'Lot.description'),
      projectId: json['projectId'],
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['description'] = description;
    data['projectId'] = projectId;
    return data;
  }
}
