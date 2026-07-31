import '../../../../core/helpers/safe_number.dart';
import '../../../home/data/models/project.dart';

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

class UserModelMapper {
  static List<User>? transformToModel(final entity) {
    try {
      if (entity != null && entity is List) {
        return entity.map((e) => User.fromJson(e)).toList();
      } else {
        return null;
      }
    } catch (e) {
      rethrow;
    }
  }
}

class UserModel {
  User? user;
  String? token;

  UserModel({this.user, this.token});

  UserModel.fromJson(Map<String, dynamic> json) {
    user = json['user'] != null ? User.fromJson(json['user']) : null;
    token = _stringFromJsonValue(json['token'], 'Login.UserModel.token');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (user != null) {
      data['user'] = user!.toJson();
    }
    data['token'] = token;
    return data;
  }
}

class User {
  int? id;
  String? firstname;
  String? lastname;
  String? email;
  String? phone;
  String? password;
  String? resetToken;
  String? function;
  int? imageId;
  Image? image;
  bool? isActive;
  bool? isAdmin;
  int? organizationId;
  Organization? organization;
  List<UserCompany>? userCompanies;
  List<UserProjectPermissions>? userProjectPermissions;

  User({
    this.id,
    this.firstname,
    this.lastname,
    this.email,
    this.phone,
    this.password,
    this.resetToken,
    this.imageId,
    this.image,
    this.userCompanies,
    this.userProjectPermissions,
    this.function,
    this.isActive,
    this.isAdmin,
    this.organizationId,
    this.organization,
  });

  User.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    firstname = _stringFromJsonValue(json['firstname'], 'Login.User.firstname');
    lastname = _stringFromJsonValue(json['lastname'], 'Login.User.lastname');
    email = _stringFromJsonValue(json['email'], 'Login.User.email');
    phone = _stringFromJsonValue(json['phone'], 'Login.User.phone');
    password = _stringFromJsonValue(json['password'], 'Login.User.password');
    resetToken =
        _stringFromJsonValue(json['resetToken'], 'Login.User.resetToken');
    imageId = safeNullableInt(json['imageId']);
    function = _stringFromJsonValue(json['function'], 'Login.User.function');
    isActive = json['isActive'];
    isAdmin = json['isAdmin'];
    organizationId = safeNullableInt(json['organizationId']);

    organization = json['organization'] != null
        ? Organization.fromJson(
            Map<String, dynamic>.from(json['organization']),
          )
        : null;
    image = json['image'] != null
        ? Image.fromJson(Map<String, dynamic>.from(json['image']))
        : null;

    if (json['userCompanies'] != null && json['userCompanies'] is List) {
      userCompanies = (json['userCompanies'] as List)
          .map((v) => UserCompany.fromJson(Map<String, dynamic>.from(v)))
          .toList();
    }

    if (json['userProjectPermissions'] != null &&
        json['userProjectPermissions'] is List) {
      userProjectPermissions = (json['userProjectPermissions'] as List)
          .map((v) =>
              UserProjectPermissions.fromJson(Map<String, dynamic>.from(v)))
          .toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};

    data['id'] = id;
    data['firstname'] = firstname;
    data['lastname'] = lastname;
    data['email'] = email;
    data['phone'] = phone;
    data['password'] = password;
    data['resetToken'] = resetToken;
    data['imageId'] = imageId;
    data['function'] = function;
    data['isActive'] = isActive;
    data['isAdmin'] = isAdmin;

    data['organizationId'] = organizationId;

    if (organization != null) {
      data['organization'] = organization!.toJson();
    }

    if (image != null) {
      data['image'] = image!.toJson();
    }

    if (userCompanies != null) {
      data['userCompanies'] = userCompanies!.map((v) => v.toJson()).toList();
    }

    if (userProjectPermissions != null) {
      data['userProjectPermissions'] =
          userProjectPermissions!.map((v) => v.toJson()).toList();
    }

    return data;
  }
}

class Image {
  int? id;
  String? path;

  Image({this.id, this.path});

  Image.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    path = _stringFromJsonValue(json['path'], 'Login.Image.path');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['path'] = path;
    return data;
  }
}

class Organization {
  Organization({
    this.id,
    this.name,
    this.organismeType,
  });

  final int? id;
  final String? name;

  /// DB column: organismeType
  final String? organismeType;

  factory Organization.fromJson(Map<String, dynamic> json) {
    // ✅ tolerate multiple backend keys (very common issue)
    final dynamic rawType = json['organismeType'] ??
        json['organismType'] ??
        json['type'] ??
        json['organisme_type'];

    return Organization(
      id: safeInt(json['id']),
      name: _stringFromJsonValue(json['name'], 'Login.Organization.name'),
      organismeType:
          _stringFromJsonValue(rawType, 'Login.Organization.organismeType'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'organismeType': organismeType,
      };

  @override
  String toString() => '$id, $name, $organismeType';
}

class Company {
  int? id;
  String? name;
  String? organismeType;
  String? plan;
  String? subscriptionStatus;

  Company({
    this.id,
    this.name,
    this.organismeType,
    this.plan,
    this.subscriptionStatus,
  });

  Company.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Login.Company.name');
    organismeType = _stringFromJsonValue(
        json['organismeType'], 'Login.Company.organismeType');
    plan = _stringFromJsonValue(json['plan'], 'Login.Company.plan');
    subscriptionStatus = _stringFromJsonValue(
      json['subscriptionStatus'],
      'Login.Company.subscriptionStatus',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'organismeType': organismeType,
      'plan': plan,
      'subscriptionStatus': subscriptionStatus,
    };
  }
}

class UserCompany {
  int? id;
  String? role;
  String? status;
  Company? company;

  UserCompany({
    this.id,
    this.role,
    this.status,
    this.company,
  });

  UserCompany.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    final rawRole = json['role'];
    print(
      '[JSON DEBUG] Login.UserCompany.role '
      'runtimeType=${rawRole.runtimeType} value=$rawRole',
    );
    role = _stringFromJsonValue(rawRole, 'Login.UserCompany.role');
    status = _stringFromJsonValue(json['status'], 'Login.UserCompany.status');
    company = json['company'] != null
        ? Company.fromJson(Map<String, dynamic>.from(json['company']))
        : null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role,
      'status': status,
      if (company != null) 'company': company!.toJson(),
    };
  }
}
