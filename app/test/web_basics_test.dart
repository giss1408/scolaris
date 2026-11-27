import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/base_url.dart';
import 'package:scolaris/core/errors.dart';
import 'package:scolaris/core/image_type.dart';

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

  test('a logo type is read from the file content', () {
    Uint8List b(List<int> v) => Uint8List.fromList(v);
    expect(imageContentType(b([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00])), 'image/png');
    expect(imageContentType(b([0xFF, 0xD8, 0xFF])), 'image/jpeg');
    expect(imageContentType(b([])), 'image/jpeg');
  });
}
