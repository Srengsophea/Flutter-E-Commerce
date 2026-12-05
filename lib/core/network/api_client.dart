import 'dart:math';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.errors});

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  @override
  String toString() => message;
}

/// Shared Dio HTTP client configured for PhoneHub's Laravel Sanctum + Guest Cart API.
class ApiClient {
  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.baseUrl = AppConfig.apiBaseUrl;
          if (_authToken != null && _authToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          } else {
            options.headers.remove('Authorization');
          }
          if (_guestSessionId != null && _guestSessionId!.isNotEmpty) {
            options.headers['X-Guest-Session-Id'] = _guestSessionId;
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401 && _authToken != null) {
            _authToken = null;
            SharedPreferences.getInstance().then(
              (prefs) => prefs.remove(_prefTokenKey),
            );
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._internal();

  static const String _prefTokenKey = 'phonehub_token';
  static const String _prefGuestKey = 'phonehub_guest_session';

  late final Dio _dio;
  String? _authToken;
  String? _guestSessionId;

  void Function()? onUnauthorized;

  Dio get dio => _dio;
  String? get authToken => _authToken;
  String? get guestSessionId => _guestSessionId;
  bool get hasToken => _authToken != null && _authToken!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString(_prefTokenKey);
    var guestId = prefs.getString(_prefGuestKey);
    if (guestId == null || guestId.isEmpty) {
      guestId = _generateGuestId();
      await prefs.setString(_prefGuestKey, guestId);
    }
    _guestSessionId = guestId;
  }

  Future<void> setAuthToken(String? token) async {
    _authToken = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_prefTokenKey);
    } else {
      await prefs.setString(_prefTokenKey, token);
    }
  }

  void refreshBaseUrl() {
    _dio.options.baseUrl = AppConfig.apiBaseUrl;
  }

  String _generateGuestId() {
    final rng = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = List.generate(10, (_) => chars[rng.nextInt(chars.length)]).join();
    final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return 'guest_$rand$ts';
  }

  /// Extracts a human-readable message from Laravel validation or Dio network errors.
  static ApiException parseError(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is ApiException) return error;

    if (error is DioException) {
      final res = error.response;
      final data = res?.data;
      if (data is Map<String, dynamic>) {
        final errors = data['errors'];
        if (errors is Map<String, dynamic> && errors.isNotEmpty) {
          final firstVal = errors.values.first;
          if (firstVal is List && firstVal.isNotEmpty) {
            return ApiException(
              firstVal.first.toString(),
              statusCode: res?.statusCode,
              errors: errors,
            );
          }
        }
        if (data['message'] is String && (data['message'] as String).isNotEmpty) {
          return ApiException(
            data['message'] as String,
            statusCode: res?.statusCode,
          );
        }
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return ApiException(
          'Cannot reach PhoneHub API at ${AppConfig.serverBaseUrl}. Make sure the Laravel server is running.',
          statusCode: res?.statusCode,
        );
      }

      return ApiException(
        error.message ?? fallback,
        statusCode: res?.statusCode,
      );
    }

    return ApiException(error.toString().isNotEmpty ? error.toString() : fallback);
  }
}
