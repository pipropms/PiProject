import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../services/injector.dart';
import '../services/subscription_access_service.dart';
import 'app_routes.dart';

class SubscriptionRouteGuard extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final accessService = injector<SubscriptionAccessService>();

    if (accessService.shouldRedirectRoute(route)) {
      return const RouteSettings(name: AppRoutes.SUBSCRIPTION);
    }

    return null;
  }
}
