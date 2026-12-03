import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/network/auth_interceptor.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/core/utils/app_logger.dart';

/// Centralized reusable Dio HTTP client with auth and redacted debug logging.
class DioClient {
  DioClient({
    required TokenStorageService tokenStorage,
    UnauthorizedCallback? onUnauthorized,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConstants.baseUrl,
               connectTimeout: ApiConstants.connectTimeout,
               receiveTimeout: ApiConstants.receiveTimeout,
               sendTimeout: ApiConstants.sendTimeout,
               headers: const {
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
               },
             ),
           ) {
    _dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: tokenStorage,
        onUnauthorized: onUnauthorized,
      ),
    );

    if (kDebugMode) {
      _dio.interceptors.add(_SafeLogInterceptor());
    }
  }

  final Dio _dio;

  Dio get dio => _dio;
}

/// Logs HTTP method, path, and status in debug builds without leaking secrets.
class _SafeLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    AppLogger.info('HTTP ${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    AppLogger.info(
      'HTTP ${response.statusCode} ${response.requestOptions.method} '
      '${response.requestOptions.path}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.warning(
      'HTTP ${err.response?.statusCode ?? err.type.name} '
      '${err.requestOptions.method} ${err.requestOptions.path}',
    );
    handler.next(err);
  }
}
