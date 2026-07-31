import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/login/data/models/user.dart';

class HiveHelper {
  Future initHiveBoxes() async {
    await Hive.initFlutter();

    await Future.forEach(_HiveKeys.values, (_HiveKeys element) async {
      await Hive.openBox(element.name);
    });
  }

  Future<void> setIsFirst(bool isFirst) async {
    await Hive.box(_HiveKeys.isFirst.name).put(_HiveKeys.isFirst.name, isFirst);
  }

  bool getIsFirst() {
    final box = Hive.box(_HiveKeys.isFirst.name);
    return box.isNotEmpty ? box.get(_HiveKeys.isFirst.name) : true;
  }

  Future<void> setToken(String token) async {
    await Hive.box(_HiveKeys.token.name).put(_HiveKeys.token.name, token);
    await Hive.box(_HiveKeys.isLoggedIn.name)
        .put(_HiveKeys.isLoggedIn.name, true);
  }

  String? getToken() {
    final box = Hive.box(_HiveKeys.token.name);
    return box.isNotEmpty ? box.get(_HiveKeys.token.name) as String? : null;
  }

  Future<void> setUser(User user) async {
    await Hive.box(_HiveKeys.user.name).put(
      _HiveKeys.user.name,
      Map<String, dynamic>.from(user.toJson()),
    );

    if (user.id != null) {
      await Hive.box(_HiveKeys.userId.name).put(_HiveKeys.userId.name, user.id);
    }

    if (user.organizationId != null) {
      await Hive.box(_HiveKeys.organizationId.name)
          .put(_HiveKeys.organizationId.name, user.organizationId);
    }

    final companyIds = user.userCompanies
        ?.map((userCompany) => userCompany.company?.id)
        .whereType<int>()
        .toList();
    final companyId =
        companyIds == null || companyIds.isEmpty ? null : companyIds.first;

    if (companyId != null) {
      await Hive.box(_HiveKeys.companyId.name)
          .put(_HiveKeys.companyId.name, companyId);
    }
  }

  Future<void> setSubscriptionExpired(bool isExpired) async {
    await Hive.box(_HiveKeys.subscriptionExpired.name)
        .put(_HiveKeys.subscriptionExpired.name, isExpired);
  }

  bool getSubscriptionExpired() {
    final box = Hive.box(_HiveKeys.subscriptionExpired.name);
    return box.isNotEmpty
        ? box.get(_HiveKeys.subscriptionExpired.name) as bool? ?? false
        : false;
  }

  User? getUser() {
    final userData = Hive.box(_HiveKeys.user.name).get(_HiveKeys.user.name);

    if (userData == null) return null;

    try {
      final convertedData = Map<String, dynamic>.from(userData as Map);
      return User.fromJson(convertedData);
    } catch (e) {
      // Keep local auth parsing resilient; corrupted cached user data is cleared at logout.
      return null;
    }
  }

  Future<void> logout() async {
    const authKeys = [
      _HiveKeys.token,
      _HiveKeys.user,
      _HiveKeys.userId,
      _HiveKeys.companyId,
      _HiveKeys.organizationId,
      _HiveKeys.isLoggedIn,
      _HiveKeys.fcmToken,
      _HiveKeys.subscriptionExpired,
    ];

    for (final key in authKeys) {
      await Hive.box(key.name).clear();
    }

    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = prefs.getKeys().where((key) {
      final normalizedKey = key.toLowerCase();
      return normalizedKey == 'token' ||
          normalizedKey == 'user' ||
          normalizedKey == 'userid' ||
          normalizedKey == 'user_id' ||
          normalizedKey == 'companyid' ||
          normalizedKey == 'company_id' ||
          normalizedKey == 'organizationid' ||
          normalizedKey == 'organization_id' ||
          normalizedKey == 'isloggedin' ||
          normalizedKey == 'is_logged_in' ||
          normalizedKey == 'fcmtoken' ||
          normalizedKey == 'fcm_token' ||
          normalizedKey.contains('auth');
    }).toList();

    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }

  Future<void> setFcmToken(String token) async {
    await Hive.box(_HiveKeys.fcmToken.name).put(_HiveKeys.fcmToken.name, token);
  }

  String? getFcmToken() {
    final box = Hive.box(_HiveKeys.fcmToken.name);
    return box.isNotEmpty ? box.get(_HiveKeys.fcmToken.name) as String? : null;
  }

  Future<void> removeFcmToken() async {
    await Hive.box(_HiveKeys.fcmToken.name).clear();
  }
}

enum _HiveKeys {
  isFirst,
  token,
  user,
  userId,
  companyId,
  organizationId,
  isLoggedIn,
  fcmToken,
  subscriptionExpired,
}
