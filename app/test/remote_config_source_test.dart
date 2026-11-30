import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/config.dart';
import 'package:scolaris/core/remote_config_source.dart';

void main() {
  test('the build number is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(Config.buildNumber, int.parse(line.split('+').last.trim()));
  });

  test('asks for this app and platform, without signing in', () async {
    final adapter = _Adapter('{"min_build": 4}');
    expect(await fetchRemoteConfig(adapter: adapter), {'min_build': 4});
    final sent = adapter.sent!;
    expect(sent.uri.path, endsWith('/v1/app-config'));
    expect(sent.uri.queryParameters, {'app': 'scolaris', 'platform': 'android'});
    expect(sent.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
  });

  test('an error status is a failure for the gate to ignore', () async {
    await expectLater(fetchRemoteConfig(adapter: _Adapter('{}', status: 404)), throwsA(isA<DioException>()));
  });
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.status = 200});

  final String body;
  final int status;
  RequestOptions? sent;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    sent = options;
    return ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}
