import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patelelectronicworld/core/network/api_exception.dart';
import 'package:patelelectronicworld/data/services/media_upload_service.dart';

/// Fake network: answers /upload-url like the real service, records the PUT.
class _Adapter implements HttpClientAdapter {
  _Adapter({this.ticketOk = true, this.putStatus = 200});

  final bool ticketOk;
  final int putStatus;
  final calls = <String>[];
  Map<String, dynamic>? ticketBody;
  int? putBytes;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? _) async {
    calls.add('${o.method} ${o.uri.path}');
    if (o.uri.path.endsWith('/upload-url')) {
      ticketBody = Map<String, dynamic>.from(
          o.data is String ? jsonDecode(o.data as String) as Map : o.data as Map);
      final res = ticketOk
          ? {
              'ok': true,
              'method': 'PUT',
              'uploadUrl': 'https://bucket.test/uploads/x-photo.jpg?sig=1',
              'objectKey': 'uploads/2026-12-11/x-photo.jpg',
              'headers': {'Content-Type': 'image/jpeg'},
            }
          : {'ok': false, 'error': 'Only image and video files are allowed'};
      return ResponseBody.fromString(jsonEncode(res), ticketOk ? 200 : 400, headers: {
        Headers.contentTypeHeader: ['application/json'],
      });
    }
    var n = 0;
    await for (final chunk in body!) {
      n += chunk.length;
    }
    putBytes = n;
    return ResponseBody.fromString('', putStatus);
  }

  @override
  void close({bool force = false}) {}
}

MediaUploadService _service(_Adapter a) =>
    MediaUploadService(dio: Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = a);

void main() {
  final bytes = Uint8List.fromList(List.filled(1234, 7));

  test('gets a signed URL, PUTs the bytes, returns the object key', () async {
    final a = _Adapter();
    final key = await _service(a).uploadImage(bytes: bytes, fileName: 'photo.jpg', contentType: 'image/jpeg');
    expect(key, 'uploads/2026-12-11/x-photo.jpg');
    expect(a.ticketBody, {'filename': 'photo.jpg', 'contentType': 'image/jpeg'});
    expect(a.calls, ['POST /upload-url', 'PUT /uploads/x-photo.jpg']);
    expect(a.putBytes, 1234);
  });

  test('reports the service error message', () async {
    await expectLater(
      _service(_Adapter(ticketOk: false))
          .uploadImage(bytes: bytes, fileName: 'a.txt', contentType: 'text/plain'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Only image'))),
    );
  });

  test('fails when the storage PUT fails', () async {
    await expectLater(
      _service(_Adapter(putStatus: 403))
          .uploadImage(bytes: bytes, fileName: 'p.jpg', contentType: 'image/jpeg'),
      throwsA(isA<ApiException>()),
    );
  });
}
