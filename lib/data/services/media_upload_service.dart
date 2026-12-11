import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';

/// Uploads an image in two steps:
/// 1. `POST /upload-url {filename, contentType}` → `{ok, uploadUrl, objectKey, headers}`
/// 2. `PUT uploadUrl` with the bytes.
/// Returns `objectKey` (e.g. "uploads/2026-12-11/…-photo.jpg"), which is what
/// gets saved in the job's `image` field.
class MediaUploadService {
  MediaUploadService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(minutes: 2),
              receiveTimeout: const Duration(seconds: 30),
              validateStatus: (_) => true,
            ));

  final Dio _dio;

  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final ticket = await _dio.post<Map<String, dynamic>>(
        '${ApiConstants.mediaBaseUrl}${ApiConstants.mediaUploadUrl}',
        data: {'filename': fileName, 'contentType': contentType},
        options: Options(contentType: Headers.jsonContentType, responseType: ResponseType.json),
      );
      final body = ticket.data ?? const <String, dynamic>{};
      final uploadUrl = body['uploadUrl'] as String?;
      final objectKey = body['objectKey'] as String?;
      if (body['ok'] != true || uploadUrl == null || objectKey == null) {
        throw ApiException(
          (body['error'] as String?) ?? 'Could not prepare the image upload.',
          type: ApiErrorType.server,
          statusCode: ticket.statusCode,
        );
      }

      final headers = <String, dynamic>{'Content-Type': contentType};
      final extra = body['headers'];
      if (extra is Map) headers.addAll(extra.map((k, v) => MapEntry('$k', v)));

      final put = await _dio.put<void>(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {...headers, Headers.contentLengthHeader: bytes.length}),
        onSendProgress: (sent, total) {
          if (onProgress != null && total > 0) onProgress(sent / total);
        },
      );
      final status = put.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        throw ApiException('Image upload failed (HTTP $status).',
            type: ApiErrorType.server, statusCode: status);
      }
      return objectKey;
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      final timeout = e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout;
      throw ApiException(
        timeout ? 'Image upload timed out. Try again.' : 'Could not upload the image. Check your connection.',
        type: timeout ? ApiErrorType.timeout : ApiErrorType.network,
      );
    }
  }
}
