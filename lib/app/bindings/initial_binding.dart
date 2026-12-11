import 'package:get/get.dart';
import 'package:library_api_app/core/network/dio_client.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:library_api_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:library_api_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:library_api_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:library_api_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/drift_book_local_source.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';

/// Registers singleton core services, authentication, local storage,
/// network monitoring, and synchronization dependencies at startup.
class InitialBinding extends Bindings {
  InitialBinding({
    this._tokenStorage,
    this._bookLocalSource,
    this._networkService,
  });

  final TokenStorageService? _tokenStorage;
  final BookLocalSource? _bookLocalSource;
  final NetworkService? _networkService;

  @override
  void dependencies() {
    if (!Get.isRegistered<TokenStorageService>()) {
      Get.put<TokenStorageService>(
        _tokenStorage ?? TokenStorageService(),
        permanent: true,
      );
    }

    if (!Get.isRegistered<NetworkService>()) {
      Get.put<NetworkService>(
        _networkService ?? NetworkService(),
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

    if (!Get.isRegistered<BookLocalSource>()) {
      Get.put<BookLocalSource>(
        _bookLocalSource ?? DriftBookLocalSource(),
        permanent: true,
      );
    }

    if (!Get.isRegistered<BooksRemoteDataSource>()) {
      Get.put<BooksRemoteDataSource>(
        BooksRemoteDataSource(Get.find<DioClient>().dio),
        permanent: true,
      );
    }

    if (!Get.isRegistered<BooksRepository>()) {
      Get.put<BooksRepository>(
        BooksRepositoryImpl(
          localSource: Get.find<BookLocalSource>(),
          remoteDataSource: Get.find<BooksRemoteDataSource>(),
          tokenStorage: Get.find<TokenStorageService>(),
          networkService: Get.find<NetworkService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<SyncService>()) {
      Get.put<SyncService>(
        SyncService(
          syncBooksUseCase: SyncBooksUseCase(Get.find<BooksRepository>()),
          networkService: Get.find<NetworkService>(),
          tokenStorage: Get.find<TokenStorageService>(),
        ),
        permanent: true,
      );
    }
  }
}
