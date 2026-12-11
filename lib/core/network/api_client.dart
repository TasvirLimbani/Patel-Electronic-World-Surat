import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import 'api_exception.dart';

/// The single Dio-based client used by every service.
///
/// Every endpoint answers with `{ "success": bool, "message": String, "data": ... }`.
/// [ApiClient] unwraps that envelope: it returns `data` on success and throws an
/// [ApiException] carrying the server's `message` otherwise.
class ApiClient {
  ApiClient({Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        responseType: ResponseType.plain,
        // Status codes are handled by [_unwrap] so the server message is kept.
        validateStatus: (_) => true,
        headers: const {'Accept': 'application/json'},
      ),
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _send(() => _dio.get<String>(path, queryParameters: _clean(query)));
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) {
    return _send(() => _dio.post<String>(path, data: jsonEncode(body), options: _json));
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) {
    return _send(() => _dio.put<String>(path, data: jsonEncode(body), options: _json));
  }

  Future<dynamic> delete(String path, Map<String, dynamic> body) {
    return _send(() => _dio.delete<String>(path, data: jsonEncode(body), options: _json));
  }

  static final Options _json = Options(contentType: 'application/json');

  static Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    final result = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.trim().isEmpty) return;
      result[key] = value;
    });
    return result;
  }

  Future<dynamic> _send(Future<Response<String>> Function() request) async {
    final Response<String> response;
    try {
      response = await request();
    } on DioException catch (e) {
      throw _fromDio(e);
    } catch (_) {
      throw const ApiException('Could not reach the server.', type: ApiErrorType.network);
    }
    return _unwrap(response);
  }

  dynamic _unwrap(Response<String> response) {
    final status = response.statusCode ?? 0;
    final raw = response.data ?? '';

    Map<String, dynamic>? body;
    try {
      final decoded = raw.isEmpty ? null : jsonDecode(raw);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {
      body = null;
    }

    if (body == null) {
      if (raw.toLowerCase().contains('modsecurity')) {
        throw ApiException(
          'The server firewall blocked this request (HTTP $status).',
          type: ApiErrorType.blocked,
          statusCode: status,
        );
      }
      if (status >= 500) {
        throw ApiException(
          'The server had a problem (HTTP $status). Please try again.',
          type: ApiErrorType.server,
          statusCode: status,
        );
      }
      throw ApiException(
        'Unexpected response from the server (HTTP $status).',
        type: ApiErrorType.parse,
        statusCode: status,
      );
    }

    final success = body['success'] == true;
    final message = (body['message'] ?? '').toString();
    if (success && status < 400) return body['data'];

    throw ApiException(
      message.isNotEmpty ? message : 'Request failed (HTTP $status).',
      type: switch (status) {
        404 => ApiErrorType.notFound,
        400 || 409 || 422 => ApiErrorType.validation,
        >= 500 => ApiErrorType.server,
        _ => ApiErrorType.unknown,
      },
      statusCode: status,
    );
  }

  ApiException _fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          'The server is taking too long to respond. Check your connection and try again.',
          type: ApiErrorType.timeout,
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return const ApiException(
          'Could not reach the server. Check your internet connection.',
          type: ApiErrorType.network,
        );
      default:
        return ApiException(e.message ?? 'Request failed.', type: ApiErrorType.unknown);
    }
  }
}
