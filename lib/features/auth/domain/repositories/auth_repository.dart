import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';

/// Contract for authentication operations and session state retrieval.
abstract class AuthRepository {
  Future<AuthUser> login({required String username, required String password});

  Future<String> register({
    required String username,
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<AuthUser?> getCurrentUser();
}
