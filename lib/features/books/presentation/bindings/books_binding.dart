import 'package:get/get.dart';
import 'package:library_api_app/core/network/dio_client.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_permanently_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_all_local_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_sync_stats_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/remove_book_locally_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';

/// Feature-level GetX dependency registration for Offline-First Books CRUD.
class BooksBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<BooksRemoteDataSource>()) {
      Get.lazyPut<BooksRemoteDataSource>(
        () => BooksRemoteDataSource(Get.find<DioClient>().dio),
      );
    }

    if (!Get.isRegistered<BooksRepository>()) {
      Get.lazyPut<BooksRepository>(
        () => BooksRepositoryImpl(
          localSource: Get.find<BookLocalSource>(),
          remoteDataSource: Get.find<BooksRemoteDataSource>(),
          tokenStorage: Get.find<TokenStorageService>(),
          networkService: Get.isRegistered<NetworkService>()
              ? Get.find<NetworkService>()
              : null,
        ),
      );
    }

    if (!Get.isRegistered<BooksController>()) {
      Get.lazyPut<BooksController>(() {
        final repo = Get.find<BooksRepository>();
        return BooksController(
          getBooksUseCase: GetBooksUseCase(repo),
          getBookByIdUseCase: GetBookByIdUseCase(repo),
          createBookUseCase: CreateBookUseCase(repo),
          updateBookUseCase: UpdateBookUseCase(repo),
          deleteBookUseCase: DeleteBookUseCase(repo),
          getAllLocalBooksUseCase: GetAllLocalBooksUseCase(repo),
          getSyncStatsUseCase: GetSyncStatsUseCase(repo),
          syncBooksUseCase: SyncBooksUseCase(repo),
          removeBookLocallyUseCase: RemoveBookLocallyUseCase(repo),
          deleteBookPermanentlyUseCase: DeleteBookPermanentlyUseCase(repo),
          networkService: Get.isRegistered<NetworkService>()
              ? Get.find<NetworkService>()
              : null,
          syncService: Get.isRegistered<SyncService>()
              ? Get.find<SyncService>()
              : null,
        );
      });
    }
  }
}
