import 'package:library_api_app/features/auth/domain/entities/auth_user.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call({required String username, required String password}) {
    return _repository.login(username: username, password: password);
  }
}
