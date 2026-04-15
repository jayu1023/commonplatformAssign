import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';

class RandomFailInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() == 'GET' && Random().nextDouble() < 0.30) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const SocketException('Simulated network failure'),
          type: DioExceptionType.connectionError,
        ),
      );
      return;
    }
    handler.next(options);
  }
}

class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.maxRetries = 3,
  });

  static const _retryCountKey = 'retry_count';

  final Dio _dio;
  final int maxRetries;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final retryCount = (err.requestOptions.extra[_retryCountKey] as int?) ?? 0;

    if (retryCount >= maxRetries || !_isRetriable(err)) {
      handler.next(err);
      return;
    }

    for (var attempt = retryCount + 1; attempt <= maxRetries; attempt++) {
      final delay = Duration(seconds: 1 << (attempt - 1));
      await Future<void>.delayed(delay);

      final retryOptions = err.requestOptions.copyWith(
        extra: <String, dynamic>{
          ...err.requestOptions.extra,
          _retryCountKey: attempt,
        },
      );

      try {
        final response = await _dio.fetch<dynamic>(retryOptions);
        handler.resolve(response);
        return;
      } on DioException catch (retryError) {
        if (attempt == maxRetries || !_isRetriable(retryError)) {
          handler.next(retryError);
          return;
        }
      }
    }

    handler.next(err);
  }

  bool _isRetriable(DioException exception) {
    if (exception.type == DioExceptionType.connectionError ||
        exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout) {
      return true;
    }

    final statusCode = exception.response?.statusCode;
    return statusCode != null && statusCode >= 500;
  }
}
