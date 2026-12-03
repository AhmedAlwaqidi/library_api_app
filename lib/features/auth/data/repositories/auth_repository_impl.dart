import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:library_api_app/features/auth/data/models/login_request.dart';
import 'package:library_api_app/features/auth/data/models/register_request.dart';
import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';

/// Repository coordinating remote authentication calls and persistent session storage.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this._remoteDataSource,
    required this._tokenStorage,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorageService _tokenStorage;

  @override
  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _remoteDataSource.login(
      LoginRequest(username: username, password: password),
    );
    final user = response.toEntity();

    await _tokenStorage.saveSession(
      accessToken: user.token,
      username: user.username,
      expiration: user.expiration,
    );

    return user;
  }

  @override
  Future<String> register({
    required String username,
    required String email,
    required String password,
  }) {
    return _remoteDataSource.register(
      RegisterRequest(username: username, email: email, password: password),
    );
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    if (!_tokenStorage.hasToken) {
      return null;
    }

    if (_tokenStorage.isTokenExpired) {
      await _tokenStorage.clearSession();
      return null;
    }

    final token = _tokenStorage.accessToken!;
    final username = _tokenStorage.username ?? '';
    return AuthUser(
      username: username,
      token: token,
      expiration: _tokenStorage.tokenExpiration,
    );
  }
}
