import '../../../../core/helpers/helpers.dart';
import '../../../../core/helpers/safe_number.dart';
import '../../../home/data/models/project.dart';

class SubscriptionModelMapper {
  static List<SubscriptionModel>? transformToModel(final entity) {
    try {
      if (entity == null) return null;

      if (entity is List) {
        return entity
            .map((e) => SubscriptionModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (entity is Map<String, dynamic> && entity['data'] is List) {
        return (entity['data'] as List)
            .map((e) => SubscriptionModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (entity is Map<String, dynamic> && entity['data'] is Map) {
        return [
          SubscriptionModel.fromJson(
            Map<String, dynamic>.from(entity['data'] as Map),
          ),
        ];
      }

      if (entity is Map<String, dynamic> && entity['id'] != null) {
        return [SubscriptionModel.fromJson(entity)];
      }

      return null;
    } catch (_) {
      rethrow;
    }
  }
}

class SubscriptionModel {
  SubscriptionModel({
    this.id,
    this.projectId,
    this.organizationId,
    this.companyId,
    this.konnectIdPaiment,
    this.month,
    this.year,
    this.price,
    this.priceTotal,
    this.status,
    this.paymentStatus,
    this.plan,
    this.type,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.amountPaid,
    this.seats,
    this.userIds = const [],
    this.project,
    this.company,
    this.organization,
    this.subscriptionUsers,
    this.monthName,
  });

  final int? id;
  final int? projectId;
  final int? organizationId;
  final int? companyId;
  final String? konnectIdPaiment;

  final int? month;
  final int? year;

  final double? price;
  final double? priceTotal;

  final String? status;
  final String? paymentStatus;
  final String? plan;
  final String? type;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  final double? amountPaid;
  final int? seats;
  final List<int> userIds;

  final ProjectModel? project;
  final SubscriptionCompanyModel? company;
  final SubscriptionOrganizationModel? organization;
  final List<SubscriptionUserItemModel>? subscriptionUsers;

  final String? monthName;

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: safeInt(json['id']),
      projectId: safeNullableInt(json['projectId']),
      organizationId: safeNullableInt(json['organizationId']),
      companyId: safeNullableInt(json['companyId']),
      konnectIdPaiment: json['konnectIdPaiment']?.toString(),
      month: safeInt(json['month']),
      year: safeInt(json['year']),
      price: safeDouble(json['price']),
      priceTotal: safeDouble(json['priceTotal']),
      status: json['status']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      plan: json['plan']?.toString(),
      type: json['type']?.toString(),
      currentPeriodStart: _toDateTime(json['currentPeriodStart']),
      currentPeriodEnd: _toDateTime(json['currentPeriodEnd']),
      amountPaid: safeDouble(json['amountPaid']),
      seats: safeInt(json['seats']),
      userIds: json['userIds'] is List
          ? (json['userIds'] as List).map(safeInt).toList()
          : [],
      project: json['project'] == null
          ? null
          : ProjectModel.fromJson(json['project']),
      company: json['company'] == null
          ? null
          : SubscriptionCompanyModel.fromJson(json['company']),
      organization: json['organization'] == null
          ? null
          : SubscriptionOrganizationModel.fromJson(json['organization']),
      subscriptionUsers: json['subscriptionUsers'] is List
          ? (json['subscriptionUsers'] as List)
              .map(
                (e) => SubscriptionUserItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList()
          : [],
      monthName: json['month'] != null
          ? Helper.getMonthName(safeInt(json['month']))
          : null,
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

class SubscriptionCompanyModel {
  SubscriptionCompanyModel({
    this.id,
    this.name,
    this.email,
    this.phone,
    this.plan,
    this.subscriptionStatus,
    this.userCompanies,
  });

  final int? id;
  final String? name;
  final String? email;
  final String? phone;
  final String? plan;
  final String? subscriptionStatus;
  final List<SubscriptionUserCompanyModel>? userCompanies;

  factory SubscriptionCompanyModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionCompanyModel(
      id: safeInt(json['id']),
      name: json['name']?.toString() ??
          json['companyName']?.toString() ??
          json['raisonSociale']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      plan: json['plan']?.toString(),
      subscriptionStatus: json['subscriptionStatus']?.toString(),
      userCompanies: json['userCompanies'] is List
          ? (json['userCompanies'] as List)
              .map(
                (e) => SubscriptionUserCompanyModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList()
          : [],
    );
  }
}

class SubscriptionUserCompanyModel {
  SubscriptionUserCompanyModel({
    this.id,
    this.userId,
    this.companyId,
    this.role,
    this.status,
  });

  final int? id;
  final int? userId;
  final int? companyId;
  final String? role;
  final String? status;

  factory SubscriptionUserCompanyModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionUserCompanyModel(
      id: safeInt(json['id']),
      userId: safeInt(json['userId']),
      companyId: safeNullableInt(json['companyId']),
      role: json['role']?.toString(),
      status: json['status']?.toString(),
    );
  }
}

class SubscriptionOrganizationModel {
  SubscriptionOrganizationModel({
    this.id,
    this.name,
    this.email,
    this.phone,
    this.organismeType,
  });

  final int? id;
  final String? name;
  final String? email;
  final String? phone;
  final String? organismeType;

  factory SubscriptionOrganizationModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionOrganizationModel(
      id: safeInt(json['id']),
      name: json['name']?.toString() ??
          json['organizationName']?.toString() ??
          json['raisonSociale']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      organismeType: json['organismeType']?.toString(),
    );
  }
}

class SubscriptionUserItemModel {
  SubscriptionUserItemModel({
    this.id,
    this.userId,
    this.subscriptionId,
    this.isPaid,
    this.user,
  });

  final int? id;
  final int? userId;
  final int? subscriptionId;
  final bool? isPaid;
  final SubscriptionUserInfoModel? user;

  factory SubscriptionUserItemModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionUserItemModel(
      id: safeInt(json['id']),
      userId: safeInt(json['userId']),
      subscriptionId: safeInt(json['subscriptionId']),
      isPaid: json['isPaid'] == true,
      user: json['user'] == null
          ? null
          : SubscriptionUserInfoModel.fromJson(json['user']),
    );
  }
}

class SubscriptionUserInfoModel {
  SubscriptionUserInfoModel({
    this.id,
    this.firstname,
    this.lastname,
    this.email,
  });

  final int? id;
  final String? firstname;
  final String? lastname;
  final String? email;

  String get fullName {
    final name = '${firstname ?? ''} ${lastname ?? ''}'.trim();
    return name.isEmpty ? email ?? 'Utilisateur' : name;
  }

  factory SubscriptionUserInfoModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionUserInfoModel(
      id: safeInt(json['id']),
      firstname: json['firstname']?.toString(),
      lastname: json['lastname']?.toString(),
      email: json['email']?.toString(),
    );
  }
}

class UserSubscriptionModel {
  UserSubscriptionModel({
    required this.userId,
    required this.projectId,
    this.organizationId,
    required this.month,
    required this.year,
    required this.isPaidComplete,
    required this.nbStakeholderPaid,
    required this.paymentMethod,
    required this.paymentRef,
    required this.notes,
  });

  final int? userId;
  final int? projectId;
  final int? organizationId;
  final int? month;
  final int? year;
  final bool? isPaidComplete;
  final int? nbStakeholderPaid;
  final String? paymentMethod;
  final String? paymentRef;
  final String? notes;

  factory UserSubscriptionModel.fromJson(Map<String, dynamic> json) {
    return UserSubscriptionModel(
      userId: safeInt(json['userId']),
      projectId: safeInt(json['projectId']),
      organizationId: safeNullableInt(json['organizationId']),
      month: safeInt(json['month']),
      year: safeInt(json['year']),
      isPaidComplete: json['isPaidComplete'] == true,
      nbStakeholderPaid: safeInt(json['nbStakeholderPaid']),
      paymentMethod: json['paymentMethod']?.toString(),
      paymentRef: json['paymentRef']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'projectId': projectId,
        'organizationId': organizationId,
        'month': month,
        'year': year,
        'isPaidComplete': isPaidComplete,
        'nbStakeholderPaid': nbStakeholderPaid,
        'paymentMethod': paymentMethod,
        'paymentRef': paymentRef,
        'notes': notes,
      };

  UserSubscriptionModel copyWith({
    int? userId,
    int? projectId,
    int? organizationId,
    int? month,
    int? year,
    bool? isPaidComplete,
    int? nbStakeholderPaid,
    String? paymentMethod,
    String? paymentRef,
    String? notes,
  }) {
    return UserSubscriptionModel(
      userId: userId ?? this.userId,
      projectId: projectId ?? this.projectId,
      organizationId: organizationId ?? this.organizationId,
      month: month ?? this.month,
      year: year ?? this.year,
      isPaidComplete: isPaidComplete ?? this.isPaidComplete,
      nbStakeholderPaid: nbStakeholderPaid ?? this.nbStakeholderPaid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentRef: paymentRef ?? this.paymentRef,
      notes: notes ?? this.notes,
    );
  }
}
