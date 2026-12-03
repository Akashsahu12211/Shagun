import 'dart:async';

import 'package:dio/dio.dart';
import 'package:shagun/core/config/env.dart';
import 'package:shagun/core/storage/token_storage.dart';

/// A user-presentable error produced from any network failure.
class ApiFailure implements Exception {
  ApiFailure(this.message, {this.code, this.status});

  final String message;
  final String? code;
  final int? status;

  bool get isNetwork => code == 'NETWORK';

  @override
  String toString() => message;

  static ApiFailure from(Object error) {
    if (error is ApiFailure) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return ApiFailure(data['message'] as String, code: data['code'] as String?, status: error.response?.statusCode);
      }
      const networkTypes = [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.connectionError,
      ];
      if (networkTypes.contains(error.type)) {
        return ApiFailure("Can't reach Shagun. Check your internet connection.", code: 'NETWORK');
      }
      return ApiFailure('Something went wrong. Please try again.', status: error.response?.statusCode);
    }
    return ApiFailure('Something went wrong. Please try again.');
  }
}

class ApiClient {
  ApiClient(this._storage, {required this.onSessionExpired}) {
    final options = BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      contentType: Headers.jsonContentType,
    );
    dio = Dio(options);
    _refreshDio = Dio(options);
    dio.interceptors.add(InterceptorsWrapper(onRequest: _onRequest, onError: _onError));
  }

  late final Dio dio;
  late final Dio _refreshDio;
  final TokenStorage _storage;
  final void Function() onSessionExpired;
  Future<bool?>? _refreshing;

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.accessToken();
    if (token != null && !options.path.startsWith('/auth/')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  static const _networkTypes = [
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  ];

  Future<void> _onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    // Flaky mobile networks: quietly retry reads (GET) twice with a short back-off before showing an error.
    final attempt = (request.extra['attempt'] as int?) ?? 0;
    if (request.method == 'GET' && _networkTypes.contains(error.type) && attempt < 2) {
      request.extra['attempt'] = attempt + 1;
      await Future<void>.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      try {
        return handler.resolve(await dio.fetch(request));
      } on DioException catch (retryError) {
        return handler.next(retryError);
      }
    }
    final isAuthCall = request.path.startsWith('/auth/');
    if (error.response?.statusCode == 401 && !isAuthCall && request.extra['retried'] != true) {
      final result = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
      if (result == true) {
        try {
          request.extra['retried'] = true;
          request.headers['Authorization'] = 'Bearer ${await _storage.accessToken()}';
          return handler.resolve(await dio.fetch(request));
        } on DioException catch (retryError) {
          return handler.next(retryError);
        }
      }
      if (result == false) onSessionExpired();
    }
    handler.next(error);
  }

  /// true = refreshed, false = refresh token rejected (log out), null = temporary network problem.
  Future<bool?> _refresh() async {
    final refresh = await _storage.refreshToken();
    if (refresh == null) return false;
    try {
      final res = await _refreshDio.post('/auth/refresh', data: {'refreshToken': refresh});
      await _storage.save(access: res.data['accessToken'] as String, refresh: res.data['refreshToken'] as String);
      return true;
    } on DioException catch (e) {
      if (e.response != null) {
        await _storage.clear();
        return false;
      }
      return null;
    }
  }
}
