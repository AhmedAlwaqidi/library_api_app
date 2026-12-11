import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';

/// Contract for Offline-First Books CRUD and two-stage synchronization.
abstract class BooksRepository {
  /// Returns visible local books (excluding `pendingDelete`).
  Future<List<Book>> getBooks();

  /// Returns all local records including `pendingDelete` for queue inspection.
  Future<List<Book>> getAllLocalRecords();

  Future<Book> getBookById(int id);

  /// Local-first create (`pendingCreate`).
  Future<Book> createBook(Book book);

  /// Local-first update (`pendingUpdate`, or retains `pendingCreate`).
  Future<Book> updateBook(Book book);

  /// Marks a server-backed book as `pendingDelete` (or deletes an unsynced
  /// `pendingCreate` locally).
  Future<void> deleteBook(int id);

  /// Permanently marks [book] for server deletion (dual-delete Option 2).
  Future<void> deleteBookPermanently(Book book);

  /// Removes [book] from this device only without sending a remote DELETE
  /// (dual-delete Option 1).
  Future<void> removeBookLocally(Book book);

  Future<SyncStats> getSyncStats();

  /// Executes Push Pending followed by Pull & Merge.
  Future<void> sync();

  /// Executes [sync] and returns the detailed [SyncResult] summary.
  Future<SyncResult> syncWithResult();

  SyncResult? get lastSyncResult;
}
