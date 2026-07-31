import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../config/app_services.dart';
import '../../features/subscription/data/models/subscription_model.dart';
import '../helpers/dio_helper.dart';
import '../helpers/hive_helper.dart';
import '../routes/app_routes.dart';
import 'injector.dart';

class SubscriptionAccessService {
  static const expiredMessage =
      'Votre abonnement a expiré.\nRenouvelez votre abonnement pour continuer à utiliser PI Project.';

  final RxBool isExpired = false.obs;
  final RxBool isChecking = false.obs;

  SubscriptionAccessService() {
    hydrateFromCache();
  }

  void hydrateFromCache() {
    try {
      isExpired.value = injector<HiveHelper>().getSubscriptionExpired() ||
          _hasExpiredCompanyStatus();
    } catch (_) {
      isExpired.value = false;
    }
  }

  Future<bool> refresh({bool redirect = true}) async {
    final hiveHelper = injector<HiveHelper>();
    final token = hiveHelper.getToken();
    final userId = hiveHelper.getUser()?.id;

    if (token == null || token.isEmpty || userId == null) {
      await updateFromSubscription(null, forceExpired: false);
      return false;
    }

    try {
      isChecking.value = true;
      final response = await injector<DioHelper>().dio.get(
            AppServiceApi.getCurrentSubscriptionByUser(userId: userId),
            options: Options(responseType: ResponseType.plain),
          );

      if (response.statusCode == 403) {
        await markExpiredFromForbidden(response.data, redirect: redirect);
        return true;
      }

      if (response.statusCode == 401) {
        return isExpired.value;
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        return isExpired.value;
      }

      final payload = _decodeResponseBody(response.data);
      final data = payload?['data'];
      final subscription = data is Map
          ? SubscriptionModel.fromJson(Map<String, dynamic>.from(data))
          : null;

      await updateFromSubscription(subscription);

      if (redirect) {
        redirectToSubscriptionIfNeeded();
      }

      return isExpired.value;
    } catch (error) {
      debugPrint('Subscription access refresh failed: $error');
      hydrateFromCache();
      return isExpired.value;
    } finally {
      isChecking.value = false;
    }
  }

  Future<void> updateFromSubscription(
    SubscriptionModel? subscription, {
    bool? forceExpired,
  }) async {
    final expired = forceExpired ?? isSubscriptionExpired(subscription);

    isExpired.value = expired;
    await injector<HiveHelper>().setSubscriptionExpired(expired);
  }

  Future<bool> markExpiredFromForbidden(
    dynamic responseBody, {
    bool redirect = true,
  }) async {
    final message = _extractMessage(responseBody);

    if (!isSubscriptionForbiddenMessage(message)) {
      return false;
    }

    await updateFromSubscription(null, forceExpired: true);

    if (redirect) {
      Get.snackbar('Abonnement expiré', expiredMessage);
      redirectToSubscriptionIfNeeded();
    }

    return true;
  }

  bool isSubscriptionForbiddenMessage(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('abonnement') && normalized.contains('expir');
  }

  bool isSubscriptionExpired(SubscriptionModel? subscription) {
    if (subscription == null) {
      return true;
    }

    final status = _normalizeStatus(
      subscription.status ?? subscription.company?.subscriptionStatus,
    );
    final paymentStatus = _normalizeStatus(subscription.paymentStatus);

    if (_expiredStatuses.contains(status)) {
      return true;
    }

    final endDate = subscription.currentPeriodEnd ??
        DateTime.tryParse(subscription.project?.endDate ?? '');

    if (endDate != null) {
      return !endDate.isAfter(DateTime.now());
    }

    return !_activeStatuses.contains(status) && paymentStatus != 'paid';
  }

  bool shouldRedirectRoute(String? route) {
    if (!isExpired.value) {
      return false;
    }

    if (injector<HiveHelper>().getToken()?.isNotEmpty != true) {
      return false;
    }

    return !isRouteAllowedWhenExpired(route);
  }

  bool isRouteAllowedWhenExpired(String? route) {
    final normalizedRoute = _normalizeRoute(route);

    return _publicRoutes.contains(normalizedRoute) ||
        _allowedExpiredRoutes.contains(normalizedRoute);
  }

  void redirectToSubscriptionIfNeeded() {
    final currentRoute = Get.currentRoute;
    if (!shouldRedirectRoute(currentRoute)) {
      return;
    }

    Future.microtask(() => Get.offAllNamed(AppRoutes.SUBSCRIPTION));
  }

  Map<String, dynamic>? _decodeResponseBody(dynamic body) {
    if (body is Map<String, dynamic>) {
      return body;
    }

    if (body is String && body.trim().isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    }

    return null;
  }

  String _extractMessage(dynamic body) {
    final decoded = _decodeResponseBody(body);
    final message = decoded?['message'];

    if (message is List) {
      return message.join('\n');
    }

    if (message != null) {
      return message.toString();
    }

    return body?.toString() ?? '';
  }

  bool _hasExpiredCompanyStatus() {
    final user = injector<HiveHelper>().getUser();
    final companies = user?.userCompanies ?? [];

    return companies.any((userCompany) {
      final status = _normalizeStatus(userCompany.company?.subscriptionStatus);
      return _expiredStatuses.contains(status);
    });
  }

  String _normalizeRoute(String? route) {
    final cleanRoute = (route ?? '').split('?').first;
    if (cleanRoute.isEmpty) {
      return AppRoutes.HOME;
    }
    return cleanRoute.startsWith('/') ? cleanRoute : '/$cleanRoute';
  }

  String _normalizeStatus(String? status) => (status ?? '').trim().toLowerCase();

  static const _activeStatuses = {
    'active',
    'paid',
    'trialing',
  };

  static const _expiredStatuses = {
    'canceled',
    'cancelled',
    'expired',
    'inactive',
    'past_due',
    'unpaid',
  };

  static const _publicRoutes = {
    AppRoutes.FIRST,
    AppRoutes.LOGIN,
    AppRoutes.REGISTER,
    AppRoutes.FORGOT_PASSWORD,
    AppRoutes.COMPLETE_PROFILE,
  };

  static const _allowedExpiredRoutes = {
    AppRoutes.SUBSCRIPTION,
    AppRoutes.PAIMENT,
    AppRoutes.KONNECT_PAYMENT,
    AppRoutes.KONNECT_PAYMENT_WEBVIEW,
    AppRoutes.SETTINGS,
    AppRoutes.DETAILS,
  };
}
