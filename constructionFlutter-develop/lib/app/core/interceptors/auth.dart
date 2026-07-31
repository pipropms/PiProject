import 'package:dio/dio.dart';

import '../helpers/hive_helper.dart';
import '../services/injector.dart';

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers["Accept"] = "application/json";

    final token = injector<HiveHelper>().getToken();

    print('TOKEN =====> $token');

    if (token != null && token.trim().isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
      print('AUTH HEADER ADDED');
    } else {
      print('TOKEN IS NULL');
    }

    return handler.next(options);
  }
}