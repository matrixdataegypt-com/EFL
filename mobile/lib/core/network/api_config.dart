import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String productionBaseUrl =
      'https://efl-production-1a0caa59.up.railway.app/api/v1';

  /// Override via `--dart-define=API_BASE_URL=https://api.your-domain.com/api/v1`
  static const String envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (envBaseUrl.isNotEmpty) return envBaseUrl;
    if (kReleaseMode) return productionBaseUrl;
    if (kIsWeb) return 'http://localhost:4000/api/v1';
    // Android emulator routes localhost to host via 10.0.2.2
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000/api/v1';
    }
    return 'http://localhost:4000/api/v1';
  }

  /// Resolves relative media paths (e.g. `/uploads/abc.png`) from the Admin Panel
  static String? resolveMediaUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final origin = baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    return url.startsWith('/') ? '$origin$url' : '$origin/$url';
  }
}
