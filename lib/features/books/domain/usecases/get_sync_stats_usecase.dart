import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

class GetSyncStatsUseCase {
  const GetSyncStatsUseCase(this._repository);

  final BooksRepository _repository;

  Future<SyncStats> call() => _repository.getSyncStats();
}
