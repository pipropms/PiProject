import 'package:flutter/foundation.dart';

class BaseUrlConfig {
  static const String localBaseUrl = 'http://10.10.70.105:3000';
  static const String productionBaseUrl = 'https://pipropmsapi.onrender.com';

  static const String apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static const String appEnvironment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: '',
  );

  static String get getBaseUrl {
    final configuredBaseUrl = apiBaseUrlOverride.trim();
    final effectiveBaseUrl = _isProductionEnvironment
        ? (configuredBaseUrl.isEmpty ? productionBaseUrl : configuredBaseUrl)
        : localBaseUrl;

    return effectiveBaseUrl.replaceFirst(RegExp(r'/+$'), '');
  }

  static bool get _isProductionEnvironment =>
      appEnvironment.toLowerCase() == 'production' ||
      (appEnvironment.isEmpty && kReleaseMode);

  static String endpoint(String path) {
    final normalizedPath = path.trim();

    if (_isAbsoluteUrl(normalizedPath)) {
      return normalizedPath;
    }

    final pathWithoutLeadingSlashes =
        normalizedPath.replaceFirst(RegExp(r'^/+'), '');

    if (pathWithoutLeadingSlashes.isEmpty) {
      return '/';
    }

    return '/$pathWithoutLeadingSlashes';
  }

  static String resolve(String path) {
    final normalizedPath = path.trim();

    if (_isAbsoluteUrl(normalizedPath)) {
      return normalizedPath;
    }

    final endpointPath = endpoint(normalizedPath);

    if (endpointPath == '/') {
      return getBaseUrl;
    }

    return '$getBaseUrl$endpointPath';
  }

  static bool _isAbsoluteUrl(String url) =>
      url.startsWith('http://') || url.startsWith('https://');
}
