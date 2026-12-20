import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;

  ApiException(this.message, {this.code = 'UNKNOWN', this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage(),
        dio = Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 15),
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: 'efl_jwt');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) {
          handler.next(err);
        },
      ),
    );
  }

  final Dio dio;
  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) => _storage.write(key: 'efl_jwt', value: token);
  Future<String?> readToken() => _storage.read(key: 'efl_jwt');
  Future<void> clearToken() => _storage.delete(key: 'efl_jwt');

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await dio.get(path, queryParameters: query);
      return _unwrap(res);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> post(String path, {dynamic body}) async {
    try {
      final res = await dio.post(path, data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> put(String path, {dynamic body}) async {
    try {
      final res = await dio.put(path, data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> patch(String path, {dynamic body}) async {
    try {
      final res = await dio.patch(path, data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> delete(String path, {dynamic body}) async {
    try {
      final res = await dio.delete(path, data: body);
      return _unwrap(res);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  dynamic _unwrap(Response res) {
    final body = res.data;
    if (body is Map<String, dynamic> && body.containsKey('success')) {
      if (body['success'] == true) {
        return body['data'];
      }
      final err = body['error'];
      throw ApiException(
        err?['message']?.toString() ?? 'Request failed',
        code: err?['code']?.toString() ?? 'API_ERROR',
        statusCode: res.statusCode,
      );
    }
    return body;
  }

  ApiException _mapError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['error'] is Map) {
      final err = data['error'] as Map;
      return ApiException(
        err['message']?.toString() ?? 'Server error',
        code: err['code']?.toString() ?? 'SERVER_ERROR',
        statusCode: e.response?.statusCode,
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return ApiException(
        'Cannot reach EFL server. Ensure the backend is running at ${ApiConfig.baseUrl}.',
        code: 'NETWORK_ERROR',
      );
    }
    return ApiException(e.message ?? 'Unexpected network error', statusCode: e.response?.statusCode);
  }
}
