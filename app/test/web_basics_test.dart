import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/base_url.dart';
import 'package:scolaris/core/errors.dart';

void main() {
  test('relative addresses are resolved against the page', () {
    final page = Uri.parse('http://scolaris.localhost:8080/#/classes');
    expect(resolveBase('/api', page: page), 'http://scolaris.localhost:8080/api');
    expect(resolveBase('/', page: page), 'http://scolaris.localhost:8080');
    expect(resolveBase('https://scolaris-api.regisse.com', page: page), 'https://scolaris-api.regisse.com');
    expect(resolveBase('', page: page), '');
  });

  test('a socket failure still reads as no connection', () {
    final e = DioException(requestOptions: RequestOptions(path: '/x'), error: const SocketException('x'));
    expect(userMessage(e), contains('connexion'));
  });
}
