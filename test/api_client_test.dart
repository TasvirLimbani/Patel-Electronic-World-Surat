import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patelelectronicworld/core/network/api_client.dart';
import 'package:patelelectronicworld/core/network/api_exception.dart';

/// Answers every request with a fixed status and body.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body, {this.contentType = 'application/json'});

  final int status;
  final String body;
  final String contentType;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? _, Future<void>? _) async {
    last = options;
    return ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: [contentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _client(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(
    baseUrl: 'http://example.test/api/',
    responseType: ResponseType.plain,
    validateStatus: (_) => true,
  ))
    ..httpClientAdapter = adapter;
  return ApiClient(dio: dio);
}

void main() {
  test('returns data on success', () async {
    final a = _FakeAdapter(200, jsonEncode({'success': true, 'message': 'ok', 'data': {'x': 1}}));
    expect(await _client(a).get('get.php', query: {'page': 1, 'search': ''}), {'x': 1});
    expect(a.last!.queryParameters.containsKey('search'), isFalse, reason: 'empty params dropped');
  });

  test('surfaces the server message on failure', () async {
    final a = _FakeAdapter(404, jsonEncode({'success': false, 'message': 'Job not found', 'data': null}));
    await expectLater(
      _client(a).get('get_one.php'),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'Job not found')
          .having((e) => e.type, 'type', ApiErrorType.notFound)),
    );
  });

  test('recognises firewall blocks', () async {
    final a = _FakeAdapter(412, 'denied by modsecurity', contentType: 'text/html');
    await expectLater(
      _client(a).put('settings/update.php', {}),
      throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.blocked)),
    );
  });

  test('empty 500 body becomes a server error', () async {
    final a = _FakeAdapter(500, '', contentType: 'text/html');
    await expectLater(
      _client(a).get('customers/get.php'),
      throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.server)),
    );
  });
}
