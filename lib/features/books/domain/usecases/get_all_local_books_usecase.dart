import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class GetAllLocalBooksUseCase {
  const GetAllLocalBooksUseCase(this._repository);

  final BooksRepository _repository;

  Future<List<Book>> call() => _repository.getAllLocalRecords();
}
