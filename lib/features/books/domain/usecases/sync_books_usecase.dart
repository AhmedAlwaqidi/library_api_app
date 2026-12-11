import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

/// Dedicated two-stage synchronization use case (`Push Pending` -> `Pull & Merge`).
class SyncBooksUseCase {
  const SyncBooksUseCase(this._repository);

  final BooksRepository _repository;

  Future<void> call() => _repository.sync();

  Future<SyncResult> syncWithResult() => _repository.syncWithResult();
}
