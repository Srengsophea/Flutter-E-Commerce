import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runtime & build-time configuration for the PhoneHub backend connection.
class AppConfig {
  AppConfig._();

  static const String _prefServerUrlKey = 'phonehub_server_url';
  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static String? _overrideServerUrl;

  /// Returns the platform-appropriate default Laravel backend base URL.
  /// - Android emulator reaches host localhost via 10.0.2.2
  /// - iOS simulator, Web, Windows, macOS reach localhost via 127.0.0.1
  static String get defaultServerUrl {
    if (_envApiUrl.isNotEmpty) {
      return _normalizeBaseUrl(_envApiUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  /// Active backend origin (without `/api/v1`).
  static String get serverBaseUrl => _overrideServerUrl ?? defaultServerUrl;

  /// Active versioned REST API base URL (`/api/v1`).
  static String get apiBaseUrl => '$serverBaseUrl/api/v1';

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefServerUrlKey);
    if (saved != null && saved.trim().isNotEmpty) {
      _overrideServerUrl = _normalizeBaseUrl(saved);
    }
  }

  static Future<void> setServerUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url == null || url.trim().isEmpty) {
      _overrideServerUrl = null;
      await prefs.remove(_prefServerUrlKey);
    } else {
      final normalized = _normalizeBaseUrl(url);
      _overrideServerUrl = normalized;
      await prefs.setString(_prefServerUrlKey, normalized);
    }
  }

  static String _normalizeBaseUrl(String raw) {
    var s = raw.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('/api/v1')) {
      s = s.substring(0, s.length - '/api/v1'.length);
    } else if (s.endsWith('/api')) {
      s = s.substring(0, s.length - '/api'.length);
    }
    return s;
  }

  /// Resolves relative `/images/...` or `/storage/...` paths from the Laravel API.
  static String resolveMediaUrl(String? path, {String? fallbackSlug}) {
    if (path == null || path.trim().isEmpty) {
      if (fallbackSlug != null && fallbackSlug.isNotEmpty) {
        return '$serverBaseUrl/images/products/$fallbackSlug.png';
      }
      return '';
    }
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:')) {
      // Rewrite localhost URLs when running on Android emulator
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return trimmed
            .replaceFirst('http://127.0.0.1:8000', serverBaseUrl)
            .replaceFirst('http://localhost:8000', serverBaseUrl);
      }
      return trimmed;
    }
    if (trimmed.startsWith('/images/') || trimmed.startsWith('/storage/')) {
      return '$serverBaseUrl$trimmed';
    }
    if (trimmed.startsWith('images/')) {
      return '$serverBaseUrl/$trimmed';
    }
    final cleaned = trimmed.replaceFirst(RegExp(r'^/?(storage/)?'), '');
    return '$serverBaseUrl/storage/$cleaned';
  }
}
