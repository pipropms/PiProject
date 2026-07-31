import 'package:flutter/foundation.dart';

import '../../domain/models/marker_model.dart';

String _stringFromJsonValue(dynamic value) {
  if (value is String) return value;

  if (value is List) {
    return value
        .map(_stringFromJsonValue)
        .where((item) => item.isNotEmpty)
        .join(', ');
  }

  if (value is Map) {
    return _stringFromJsonValue(
      value['name'] ?? value['label'] ?? value['path'] ?? value['value'],
    );
  }

  return value?.toString() ?? '';
}

double? _doubleFromJsonValue(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();

  if (value is List && value.isNotEmpty) {
    return _doubleFromJsonValue(value.first);
  }

  if (value is Map) {
    return _doubleFromJsonValue(
      value['confidence'] ??
          value['score'] ??
          value['probability'] ??
          value['value'],
    );
  }

  return double.tryParse(value.toString());
}

int? _intFromJsonValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

List<dynamic> _listFromJsonValue(dynamic value) =>
    value is List ? value : const <dynamic>[];

Map<String, dynamic>? _mapFromJsonValue(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

class ReserveModelMapper {
  static List<ReserveModel>? transformToModel(final Object? entity) {
    if (entity is! List) return null;

    final reserves = <ReserveModel>[];
    for (final item in entity) {
      final json = _mapFromJsonValue(item);
      if (json == null) continue;
      try {
        reserves.add(ReserveModel.fromJson(json));
      } catch (error, stackTrace) {
        debugPrint('[RESERVE] Donnée ignorée car invalide: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
    return reserves;
  }
}

class ReserveModel {
  ReserveModel({
    this.id,
    this.nom,
    this.idFilePlan,
    this.userId,
    this.projectId,
    this.declaration,
    this.priority,
    this.status,
    this.imagesId,
    this.imagesPath,
    this.markers,
    this.filePlan,
    this.localisation,
    this.aiDefectLabel,
    this.aiConfidence,
    this.aiResolution,
  });

  final int? id;
  final String? nom;
  final int? idFilePlan;
  final int? projectId;
  final int? userId;
  final String? declaration;
  final String? priority;
  final String? status;
  final List<int>? imagesId;
  final List<String>? imagesPath;
  final List<MarkerModel>? markers;
  final FilePlan? filePlan;
  final String? localisation;

  final String? aiDefectLabel;
  final double? aiConfidence;
  final AiResolutionModel? aiResolution;

  factory ReserveModel.fromJson(Map<String, dynamic> json) => ReserveModel(
    id: _intFromJsonValue(json['id']),
    nom: _stringFromJsonValue(json['nom']),
    idFilePlan: _intFromJsonValue(json['idFilePlan']),
    userId: _intFromJsonValue(json['userId']),
    projectId: _intFromJsonValue(json['projectId']),
    declaration: _stringFromJsonValue(json['declaration']),
    priority: _stringFromJsonValue(json['priority']),
    status: _stringFromJsonValue(json['status']),
    localisation: _stringFromJsonValue(json['localisation']),
    imagesPath: _listFromJsonValue(
      json['images'],
    ).map(_stringFromJsonValue).where((path) => path.isNotEmpty).toList(),
    markers: _listFromJsonValue(json['markers'])
        .map(_mapFromJsonValue)
        .whereType<Map<String, dynamic>>()
        .map(MarkerModel.fromJson)
        .toList(),
    filePlan: _mapFromJsonValue(json['filePlan']) == null
        ? null
        : FilePlan.fromJson(_mapFromJsonValue(json['filePlan'])!),
    aiDefectLabel: _stringFromJsonValue(json['aiDefectLabel']),
    aiConfidence: _doubleFromJsonValue(json['aiConfidence']),
    aiResolution: _mapFromJsonValue(json['aiResolution']) == null
        ? null
        : AiResolutionModel.fromJson(_mapFromJsonValue(json['aiResolution'])!),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nom': nom,
    'projectId': projectId,
    'idFilePlan': idFilePlan,
    'userId': userId,
    'declaration': declaration,
    'priority': priority,
    'status': status,
    'localisation': localisation,
    'images': imagesId?.map((x) => x.toString()).toList(),
    'markers': markers?.map((x) => x.toJson()).toList(),
    'aiDefectLabel': aiDefectLabel,
    'aiConfidence': aiConfidence,
  };

  ReserveModel copyWith({
    int? id,
    String? nom,
    int? idFilePlan,
    int? userId,
    int? projectId,
    String? declaration,
    String? priority,
    String? status,
    List<int>? imagesId,
    List<String>? imagesPath,
    List<MarkerModel>? markers,
    FilePlan? filePlan,
    String? localisation,
    String? aiDefectLabel,
    double? aiConfidence,
    AiResolutionModel? aiResolution,
  }) => ReserveModel(
    id: id ?? this.id,
    nom: nom ?? this.nom,
    idFilePlan: idFilePlan ?? this.idFilePlan,
    userId: userId ?? this.userId,
    projectId: projectId ?? this.projectId,
    declaration: declaration ?? this.declaration,
    priority: priority ?? this.priority,
    status: status ?? this.status,
    imagesId: imagesId ?? this.imagesId,
    imagesPath: imagesPath ?? this.imagesPath,
    markers: markers ?? this.markers,
    filePlan: filePlan ?? this.filePlan,
    localisation: localisation ?? this.localisation,
    aiDefectLabel: aiDefectLabel ?? this.aiDefectLabel,
    aiConfidence: aiConfidence ?? this.aiConfidence,
    aiResolution: aiResolution ?? this.aiResolution,
  );

  @override
  String toString() =>
      '$id, $nom, $projectId, $declaration, '
      '$priority, $status, $imagesPath, $markers, '
      '$aiDefectLabel, $aiConfidence, $aiResolution';
}

class AiResolutionModel {
  AiResolutionModel({required this.steps, this.pdf});

  final List<String> steps;
  final String? pdf;

  factory AiResolutionModel.fromJson(Map<String, dynamic> json) {
    return AiResolutionModel(
      steps: _listFromJsonValue(
        json['steps'],
      ).map((x) => x.toString()).toList(),
      pdf: _stringFromJsonValue(json['pdf']),
    );
  }

  @override
  String toString() => 'steps: $steps, pdf: $pdf';
}

class FilePlan {
  FilePlan({required this.id, required this.path, required this.name});

  final int? id;
  final String? path;
  final String? name;

  factory FilePlan.fromJson(Map<String, dynamic> json) {
    return FilePlan(
      id: _intFromJsonValue(json['id']),
      path: json['path']?.toString(),
      name: json['name']?.toString(),
    );
  }
}
