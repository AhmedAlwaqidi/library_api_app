import 'package:get/get.dart';
import 'package:library_api_app/core/network/dio_client.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';

/// Feature-level GetX dependency registration for Books CRUD.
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
        () => BooksRepositoryImpl(Get.find<BooksRemoteDataSource>()),
      );
    }

    if (!Get.isRegistered<BooksController>()) {
      Get.lazyPut<BooksController>(
        () => BooksController(
          getBooksUseCase: GetBooksUseCase(Get.find<BooksRepository>()),
          getBookByIdUseCase: GetBookByIdUseCase(Get.find<BooksRepository>()),
          createBookUseCase: CreateBookUseCase(Get.find<BooksRepository>()),
          updateBookUseCase: UpdateBookUseCase(Get.find<BooksRepository>()),
          deleteBookUseCase: DeleteBookUseCase(Get.find<BooksRepository>()),
        ),
      );
    }
  }
}
