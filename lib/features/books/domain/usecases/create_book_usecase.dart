import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class CreateBookUseCase {
  const CreateBookUseCase(this._repository);

  final BooksRepository _repository;

  Future<Book> call(Book book) => _repository.createBook(book);
}
