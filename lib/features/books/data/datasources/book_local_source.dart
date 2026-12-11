import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Storage-engine-independent local data-source abstraction for Books.
///
/// Note: The assignment references `CategoryLocalSource`, but live Swagger
/// verification confirmed the backend only exposes `/api/Books` (and returns
/// `404` for `/api/Categories`). Per the Week 7 compatibility rule, this
/// interface implements the Books-equivalent local-source contract.
abstract class BookLocalSource {
  Future<void> init();

  Future<void> dispose();

  /// Returns all local records for [ownerId] excluding `pendingDelete`.
  Future<List<LocalBookRecord>> getVisibleBooks(String ownerId);

  /// Returns every local record for [ownerId], including `pendingDelete`.
  Future<List<LocalBookRecord>> getAllRecords(String ownerId);

  Future<LocalBookRecord?> getByLocalId(String ownerId, String localId);

  Future<LocalBookRecord?> getByServerId(String ownerId, int serverId);

  Future<LocalBookRecord> insertBook(LocalBookRecord record);

  Future<LocalBookRecord> updateBook(LocalBookRecord record);

  Future<LocalBookRecord?> markForDeletion(String ownerId, String localId);

  Future<List<LocalBookRecord>> getPendingRecords(
    String ownerId, {
    SyncStatus? status,
  });

  Future<LocalBookRecord> markCreateAttempted(
    String ownerId,
    String localId, {
    String? errorMessage,
  });

  Future<LocalBookRecord> markSyncError(
    String ownerId,
    String localId,
    String errorMessage,
  );

  Future<LocalBookRecord> applySyncSuccess(
    String ownerId,
    String localId, {
    BookModel? serverBook,
  });

  /// Restores the last known valid local state after a 4xx server rejection.
  /// Returns `null` when a `pendingCreate` record was rolled back by removal.
  Future<LocalBookRecord?> rollbackFailedSync(
    String ownerId,
    String localId,
    String errorMessage,
  );

  Future<void> mergeRemoteBooks(String ownerId, List<BookModel> remoteBooks);

  Future<void> deletePermanently(String ownerId, String localId);

  Future<SyncStats> getSyncStats(String ownerId);
}
