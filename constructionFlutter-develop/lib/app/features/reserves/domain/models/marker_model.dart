import 'package:flutter/material.dart';

class MarkerModel {
  final int id;
  final int pageNumber;
  final Offset position;

  MarkerModel({
    required this.id,
    required this.pageNumber,
    required this.position,
  });

  factory MarkerModel.fromJson(Map<String, dynamic> json) {
    return MarkerModel(
      id: json['id'],
      pageNumber: json['pageNumber'],
      position: Offset(
        json['positionX'],
        json['positionY'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pageNumber': pageNumber,
      'positionX': position.dx,
      'positionY': position.dy,
    };
  }

  @override
  String toString() {
    return 'MarkerModel(id: $id, pageNumber: $pageNumber, position: $position)';
  }
}
