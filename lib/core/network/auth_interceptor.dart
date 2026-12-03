import 'package:dio/dio.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';

typedef UnauthorizedCallback = Future<void> Function();

/// Injects Bearer JWT tokens and handles HTTP 401 session expiration safely.
///
/// The live backend has no refresh-token endpoint, so 401 responses on
/// protected routes clear the stored session and trigger [onUnauthorized]
/// once without retrying or spawning concurrent recovery calls.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this._tokenStorage, this._onUnauthorized});

  final TokenStorageService _tokenStorage;
  final UnauthorizedCallback? _onUnauthorized;

  Future<void>? _handlingUnauthorized;

  static const String _handledExtraKey = 'auth_401_handled';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_isPublicAuthRequest(options.path)) {
      final token = _tokenStorage.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyHandled = err.requestOptions.extra[_handledExtraKey] == true;

    if (statusCode == 401 && !_isPublicAuthRequest(path) && !alreadyHandled) {
      err.requestOptions.extra[_handledExtraKey] = true;
      await _clearAndNotifyUnauthorized();
    }

    handler.next(err);
  }

  bool _isPublicAuthRequest(String path) {
    return ApiConstants.publicAuthPaths.any(
      (publicPath) => path == publicPath || path.endsWith(publicPath),
    );
  }

  Future<void> _clearAndNotifyUnauthorized() {
    _handlingUnauthorized ??= _performUnauthorizedCleanup().whenComplete(() {
      _handlingUnauthorized = null;
    });
    return _handlingUnauthorized!;
  }

  Future<void> _performUnauthorizedCleanup() async {
    await _tokenStorage.clearSession();
    if (_onUnauthorized != null) {
      await _onUnauthorized();
    }
  }
}
