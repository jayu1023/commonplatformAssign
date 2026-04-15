import 'package:assign_123/app/services/network_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.apiKey,
    this.defaultHeaders,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        headers: defaultHeaders,
      ),
    );

    dio.interceptors.addAll([
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final trimmedKey = apiKey?.trim() ?? '';
          if (trimmedKey.isNotEmpty) {
            options.headers['x-api-key'] = trimmedKey;
          }
          handler.next(options);
        },
      ),
      RandomFailInterceptor(),
      RetryInterceptor(dio),
      LogInterceptor(requestBody: true, responseBody: false),
    ]);

    if ((apiKey?.trim() ?? '').isEmpty) {
      debugPrint('REQRES_API_KEY is empty. Pass it with --dart-define or --dart-define-from-file.');
    }
  }

  late final Dio dio;
  final String baseUrl;
  final String? apiKey;
  final Map<String, dynamic>? defaultHeaders;
}
