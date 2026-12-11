import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class RemoveBookLocallyUseCase {
  const RemoveBookLocallyUseCase(this._repository);

  final BooksRepository _repository;

  Future<void> call(Book book) => _repository.removeBookLocally(book);
}
