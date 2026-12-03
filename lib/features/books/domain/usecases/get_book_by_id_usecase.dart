import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class GetBookByIdUseCase {
  const GetBookByIdUseCase(this._repository);

  final BooksRepository _repository;

  Future<Book> call(int id) => _repository.getBookById(id);
}
