import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../config/base_url_config.dart';
import '../interceptors/auth.dart';
import '../interceptors/log.dart';

class DioHelper {
  late Dio _dio;

  DioHelper() {
    createDio();
  }

  Dio get dio => _dio;

  void createDio() {
    _dio = createConfiguredDio();
  }

  static Dio createConfiguredDio({
    String? baseUrl,
  }) {
    final dio = Dio(createNewBaseOptions(baseUrl: baseUrl));
    dio.interceptors.add(AuthInterceptor());
    dio.interceptors.add(LoggingInterceptor());
    _allowBadCertificates(dio);

    return dio;
  }

  static void _allowBadCertificates(Dio dio) {
    final adapter = dio.httpClientAdapter;

    if (adapter is! IOHttpClientAdapter) return;

    adapter.onHttpClientCreate = (HttpClient client) {
      client.badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
      return client;
    };
  }

  static BaseOptions createNewBaseOptions({
    String? baseUrl,
  }) =>
      BaseOptions(
        baseUrl: baseUrl ?? BaseUrlConfig.getBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 30),
        responseType: ResponseType.plain,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',

          // 'lang': instance<HiveHelper>().getLang()
        },
        validateStatus: (status) => true,
      );
}
