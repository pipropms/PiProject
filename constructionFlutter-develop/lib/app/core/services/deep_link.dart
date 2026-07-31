import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

class DeepLinkService {
  DeepLinkService();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscription;

  Future<void> init() async {
    try {
      final Uri? initialUri = await _appLinks.getInitialLink();

      if (initialUri != null) {
        _handleUri(initialUri);
      }

      _subscription = _appLinks.uriLinkStream.listen(
        _handleUri,
        onError: (Object error) {
          debugPrint('Deep link error: $error');
        },
      );
    } catch (error) {
      debugPrint('Deep link init error: $error');
    }
  }

  void _handleUri(Uri uri) {
    debugPrint('Deep link received: $uri');
  }

  void dispose() {
    _subscription?.cancel();
  }
}