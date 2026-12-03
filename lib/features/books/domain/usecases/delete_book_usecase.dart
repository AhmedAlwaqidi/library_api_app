import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class DeleteBookUseCase {
  const DeleteBookUseCase(this._repository);

  final BooksRepository _repository;

  Future<void> call(int id) => _repository.deleteBook(id);
}
