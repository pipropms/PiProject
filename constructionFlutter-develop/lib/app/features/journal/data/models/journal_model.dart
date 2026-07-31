import '../../../login/data/models/user.dart';

class JournalModelMapper {
  static List<JournalModel>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return entity
            .map((e) => JournalModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}

String? _apiText(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  return value.toString();
}

String normalizeJournalTechnicalStatus(String? status) {
  return (status ?? '').trim().toUpperCase() == 'LOCKED'
      ? 'LOCKED'
      : 'ACTIVE';
}

String translateJournalStatus(String? status) {
  return normalizeJournalTechnicalStatus(status) == 'LOCKED'
      ? 'Verrouillé'
      : 'Actif';
}

String translateJournalAccess(String? status) {
  return normalizeJournalTechnicalStatus(status) == 'LOCKED'
      ? 'Lecture seule'
      : 'Modifiable';
}

class JournalModel {
  JournalModel({
    this.id,
    this.projectId,
    this.userId,
    this.organizationId,
    this.organismeType,
    this.status,
    this.jour,
    this.mois,
    this.annee,
    this.meteo,
    this.accidents,
    this.materiaux,
    this.essaisControle,
    this.experience,
    this.observations,
    this.ressources,
    this.approvisionnement,
    this.travaux,
    this.sentAt,
    this.reminderSentAt,
    this.createdAt,
    this.updatedAt,
    this.user,

    // computed by backend
    this.isEditable,
    this.lockedReason,
  });

  final String? id;

  // 🔽 read-only useful fields
  final int? projectId;
  final int? userId;
  final int? organizationId;
  final String?
      organismeType; // 'bureau_controle' / 'bureau_etude' / 'entreprise_execution'
  final String? status;

  final int? jour;
  final int? mois;
  final int? annee;

  final String? meteo;
  final String? accidents;
  final String? materiaux;
  final String? essaisControle;
  final String? experience;
  final String? observations;

  final String? ressources;
  final String? approvisionnement;
  final String? travaux;

  final DateTime? sentAt;
  final DateTime? reminderSentAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final User? user;

  // computed
  final bool? isEditable;
  final String? lockedReason;
  String get technicalStatus => normalizeJournalTechnicalStatus(status);
  String get statusLabel => translateJournalStatus(status);
  String get accessLabel => translateJournalAccess(status);
  bool get isLocked => technicalStatus == 'LOCKED';

  bool get canEditMobile {
    if (isLocked) return false;
    if (isEditable != null) return isEditable!;
    return true;
  }

  String get mobileLockedReason {
    if (canEditMobile) return accessLabel;
    return 'Lecture seule';
  }

  factory JournalModel.fromJson(Map<String, dynamic> json) => JournalModel(
        id: json['id']?.toString(),
        projectId: json['projectId'],
        userId: json['userId'],
        organizationId: json['organizationId'],
        organismeType: json['organismeType'],
        status: json['status'],
        jour: json['jour'],
        mois: json['mois'],
        annee: json['annee'],
        meteo: _apiText(json['meteo']),
        ressources: _apiText(json['ressources']),
        approvisionnement: _apiText(json['approvisionnement']),
        materiaux: _apiText(json['materiaux']),
        travaux: _apiText(json['travaux']),
        essaisControle: _apiText(json['essaisControle']),
        accidents: _apiText(json['accidents']),
        experience: _apiText(json['experience']),
        observations: _apiText(json['observations']),
        sentAt: json['sentAt'] != null ? DateTime.parse(json['sentAt']) : null,
        reminderSentAt: json['reminderSentAt'] != null
            ? DateTime.parse(json['reminderSentAt'])
            : null,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'])
            : null,
        user: json['user'] == null
            ? null
            : User.fromJson(Map<String, dynamic>.from(json['user'])),
        isEditable: json['isEditable'],
        lockedReason: json['lockedReason'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'userId': userId,
        'organizationId': organizationId,
        'organismeType': organismeType,
        'status': status,
        'jour': jour,
        'mois': mois,
        'annee': annee,
        'meteo': meteo,
        'ressources': ressources,
        'approvisionnement': approvisionnement,
        'materiaux': materiaux,
        'travaux': travaux,
        'essaisControle': essaisControle,
        'accidents': accidents,
        'experience': experience,
        'observations': observations,
        'sentAt': sentAt?.toIso8601String(),
        'reminderSentAt': reminderSentAt?.toIso8601String(),
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'user': user?.toJson(),
        'isEditable': isEditable,
        'lockedReason': lockedReason,
      }..removeWhere((k, v) => v == null);

  /// ✅ Only send editable fields. Do NOT send userId/projectId/orgId from Flutter.
  Map<String, dynamic> toUpdateJson() => {
        'meteo': meteo,
        'accidents': accidents,
        'materiaux': materiaux,
        'essaisControle': essaisControle,
        'experience': experience,
        'observations': observations,
        'ressources': ressources,
        'approvisionnement': approvisionnement,
        'travaux': travaux,
      }..removeWhere((k, v) => v == null);

  /// ✅ Create payload: date parts + editable fields only
  Map<String, dynamic> toCreateJson() => {
        'jour': jour,
        'mois': mois,
        'annee': annee,
        'meteo': meteo,
        'accidents': accidents,
        'materiaux': materiaux,
        'essaisControle': essaisControle,
        'experience': experience,
        'observations': observations,
        'ressources': ressources,
        'approvisionnement': approvisionnement,
        'travaux': travaux,
      }..removeWhere((k, v) => v == null);
}
