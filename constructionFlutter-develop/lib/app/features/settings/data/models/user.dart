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
    token = _stringFromJsonValue(json['token'], 'Settings.UserModel.token');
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

  // ✅ LEGACY ORGANIZATION SYSTEM
  int? organizationId;
  Organization? organization;

  // ✅ NEW COMPANY SYSTEM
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
    this.organizationId,
    this.organization,
    this.userCompanies,
    this.userProjectPermissions,
    this.function,
  });

  User.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    firstname =
        _stringFromJsonValue(json['firstname'], 'Settings.User.firstname');
    lastname = _stringFromJsonValue(json['lastname'], 'Settings.User.lastname');
    email = _stringFromJsonValue(json['email'], 'Settings.User.email');
    phone = _stringFromJsonValue(json['phone'], 'Settings.User.phone');
    password = _stringFromJsonValue(json['password'], 'Settings.User.password');
    resetToken =
        _stringFromJsonValue(json['resetToken'], 'Settings.User.resetToken');
    imageId = safeNullableInt(json['imageId']);
    function = _stringFromJsonValue(json['function'], 'Settings.User.function');

    image = json['image'] != null ? Image.fromJson(json['image']) : null;

    // ✅ ORGANIZATION
    organizationId = safeNullableInt(json['organizationId']);

    organization = json['organization'] != null
        ? Organization.fromJson(
            Map<String, dynamic>.from(json['organization']),
          )
        : null;

    // ✅ COMPANIES
    if (json['userCompanies'] != null) {
      userCompanies = <UserCompany>[];

      json['userCompanies'].forEach((v) {
        userCompanies!.add(UserCompany.fromJson(v));
      });
    }

    // ✅ PROJECT PERMISSIONS
    if (json['userProjectPermissions'] != null) {
      userProjectPermissions = <UserProjectPermissions>[];

      json['userProjectPermissions'].forEach((v) {
        userProjectPermissions!.add(
          UserProjectPermissions.fromJson(v),
        );
      });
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

    // ✅ ORGANIZATION
    data['organizationId'] = organizationId;

    if (organization != null) {
      data['organization'] = organization!.toJson();
    }

    // ✅ IMAGE
    if (image != null) {
      data['image'] = image!.toJson();
    }

    // ✅ COMPANIES
    if (userCompanies != null) {
      data['userCompanies'] = userCompanies!.map((v) => v.toJson()).toList();
    }

    // ✅ PERMISSIONS
    if (userProjectPermissions != null) {
      data['userProjectPermissions'] =
          userProjectPermissions!.map((v) => v.toJson()).toList();
    }

    return data;
  }
}

class Organization {
  int? id;
  String? name;
  String? organismeType;

  Organization({
    this.id,
    this.name,
    this.organismeType,
  });

  Organization.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    name = _stringFromJsonValue(json['name'], 'Settings.Organization.name');
    organismeType = _stringFromJsonValue(
      json['organismeType'],
      'Settings.Organization.organismeType',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'organismeType': organismeType,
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
      '[JSON DEBUG] Settings.UserCompany.role '
      'runtimeType=${rawRole.runtimeType} value=$rawRole',
    );
    role = _stringFromJsonValue(rawRole, 'Settings.UserCompany.role');
    status =
        _stringFromJsonValue(json['status'], 'Settings.UserCompany.status');

    company =
        json['company'] != null ? Company.fromJson(json['company']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};

    data['id'] = id;
    data['role'] = role;
    data['status'] = status;

    if (company != null) {
      data['company'] = company!.toJson();
    }

    return data;
  }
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
    name = _stringFromJsonValue(json['name'], 'Settings.Company.name');
    organismeType = _stringFromJsonValue(
      json['organismeType'],
      'Settings.Company.organismeType',
    );
    plan = _stringFromJsonValue(json['plan'], 'Settings.Company.plan');
    subscriptionStatus = _stringFromJsonValue(
      json['subscriptionStatus'],
      'Settings.Company.subscriptionStatus',
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};

    data['id'] = id;
    data['name'] = name;
    data['organismeType'] = organismeType;
    data['plan'] = plan;
    data['subscriptionStatus'] = subscriptionStatus;

    return data;
  }
}

class Image {
  int? id;
  String? path;

  Image({
    this.id,
    this.path,
  });

  Image.fromJson(Map<String, dynamic> json) {
    id = safeInt(json['id']);
    path = _stringFromJsonValue(json['path'], 'Settings.Image.path');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};

    data['id'] = id;
    data['path'] = path;

    return data;
  }
}
