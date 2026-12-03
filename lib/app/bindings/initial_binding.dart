import 'package:get/get.dart';
import 'package:library_api_app/core/network/dio_client.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:library_api_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';

/// Registers singleton core services and authentication dependencies at startup.
class InitialBinding extends Bindings {
  InitialBinding({this._tokenStorage});

  final TokenStorageService? _tokenStorage;

  @override
  void dependencies() {
    if (!Get.isRegistered<TokenStorageService>()) {
      Get.put<TokenStorageService>(
        _tokenStorage ?? TokenStorageService(),
        permanent: true,
      );
    }

    if (!Get.isRegistered<DioClient>()) {
      Get.put<DioClient>(
        DioClient(
          tokenStorage: Get.find<TokenStorageService>(),
          onUnauthorized: () async {
            if (Get.isRegistered<AuthController>()) {
              await Get.find<AuthController>().handleUnauthorizedSession();
            }
          },
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<AuthRemoteDataSource>()) {
      Get.put<AuthRemoteDataSource>(
        AuthRemoteDataSource(Get.find<DioClient>().dio),
        permanent: true,
      );
    }

    if (!Get.isRegistered<AuthRepository>()) {
      Get.put<AuthRepository>(
        AuthRepositoryImpl(
          remoteDataSource: Get.find<AuthRemoteDataSource>(),
          tokenStorage: Get.find<TokenStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<AuthController>()) {
      final repo = Get.find<AuthRepository>();
      Get.put<AuthController>(
        AuthController(
          loginUseCase: LoginUseCase(repo),
          registerUseCase: RegisterUseCase(repo),
          logoutUseCase: LogoutUseCase(repo),
          getCurrentUserUseCase: GetCurrentUserUseCase(repo),
        ),
        permanent: true,
      );
    }
  }
}
