import 'package:dio/dio.dart';

import 'config.dart';
import 'remote_config.dart';

/// Asks the server once at startup, without signing in. A failure is for [UpdateGate] to ignore.
Future<Object?> fetchRemoteConfig({HttpClientAdapter? adapter}) async {
  final dio = Dio(BaseOptions(baseUrl: Config.apiBase, connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
  if (adapter != null) dio.httpClientAdapter = adapter;
  try {
    return (await dio.get<Object?>('/v1/app-config', queryParameters: {'app': Config.product, 'platform': clientPlatform})).data;
  } finally {
    dio.close();
  }
}
