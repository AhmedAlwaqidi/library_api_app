import 'dart:async';

import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/core/utils/validators.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

/// Offline-first repository backed by [BookLocalSource] (Drift or Hive)
/// and synchronized with [BooksRemoteDataSource] via a two-stage engine.
class BooksRepositoryImpl implements BooksRepository {
  BooksRepositoryImpl({
    required this._localSource,
    required this._remoteDataSource,
    required this._tokenStorage,
    this._networkService,
  });

  final BookLocalSource _localSource;
  final BooksRemoteDataSource _remoteDataSource;
  final TokenStorageService _tokenStorage;
  final NetworkService? _networkService;

  int _localIdCounter = 0;
  Future<SyncResult>? _inFlightSync;
  SyncResult? _lastSyncResult;

  @override
  SyncResult? get lastSyncResult => _lastSyncResult;

  String get _ownerId {
    final username = _tokenStorage.username?.trim().toLowerCase();
    if (username != null && username.isNotEmpty) {
      return username;
    }
    return '_default_';
  }

  String _nextLocalId() {
    _localIdCounter++;
    return 'loc_${DateTime.now().microsecondsSinceEpoch}_$_localIdCounter';
  }

  @override
  Future<List<Book>> getBooks() async {
    final records = await _localSource.getVisibleBooks(_ownerId);
    return records.map((r) => r.toEntity()).toList();
  }

  @override
  Future<List<Book>> getAllLocalRecords() async {
    final records = await _localSource.getAllRecords(_ownerId);
    return records.map((r) => r.toEntity()).toList();
  }

  @override
  Future<Book> getBookById(int id) async {
    final owner = _ownerId;
    final local = await _localSource.getByServerId(owner, id);

    final isOnline = _networkService?.isOnline.value ?? true;
    final isAuthenticated =
        _tokenStorage.hasToken && !_tokenStorage.isTokenExpired;

    if (isOnline && isAuthenticated) {
      try {
        final remote = await _remoteDataSource.getBookById(id);
        if (local == null) {
          final inserted = LocalBookRecord(
            localId: 'srv_${owner}_$id',
            ownerId: owner,
            serverId: remote.id ?? id,
            title: remote.title,
            author: remote.author,
            publicationYear: remote.publicationYear,
            syncStatus: SyncStatus.synced,
            updatedAt: DateTime.now().toUtc(),
          );
          await _localSource.insertBook(inserted);
          return inserted.toEntity();
        }
        if (local.syncStatus == SyncStatus.synced) {
          final updated = await _localSource.applySyncSuccess(
            owner,
            local.localId,
            serverBook: remote,
          );
          return updated.toEntity();
        }
        return local.toEntity();
      } on ApiException {
        if (local != null) return local.toEntity();
        rethrow;
      }
    }

    if (local != null) return local.toEntity();
    throw const ApiException(
      message: 'Book details are unavailable while offline.',
      isNetworkError: true,
    );
  }

  @override
  Future<Book> createBook(Book book) async {
    _validateBookInput(book);
    final owner = _ownerId;
    final record = LocalBookRecord(
      localId: _nextLocalId(),
      ownerId: owner,
      serverId: null,
      title: book.title.trim(),
      author: book.author.trim(),
      publicationYear: book.publicationYear,
      syncStatus: SyncStatus.pendingCreate,
      updatedAt: DateTime.now().toUtc(),
    );
    final inserted = await _localSource.insertBook(record);
    return inserted.toEntity();
  }

  @override
  Future<Book> updateBook(Book book) async {
    _validateBookInput(book);
    final owner = _ownerId;
    final existing = await _findLocalRecord(owner, book);
    if (existing == null) {
      throw const ApiException(message: 'Book was not found in local storage.');
    }

    final incoming = existing.copyWith(
      title: book.title.trim(),
      author: book.author.trim(),
      publicationYear: book.publicationYear,
      updatedAt: DateTime.now().toUtc(),
    );
    final updated = await _localSource.updateBook(incoming);
    return updated.toEntity();
  }

  @override
  Future<void> deleteBook(int id) async {
    final owner = _ownerId;
    final existing = await _localSource.getByServerId(owner, id);
    if (existing == null) return;
    await _markOrRemoveUnsynced(owner, existing);
  }

  @override
  Future<void> deleteBookPermanently(Book book) async {
    final owner = _ownerId;
    final existing = await _findLocalRecord(owner, book);
    if (existing == null) return;
    await _markOrRemoveUnsynced(owner, existing);
  }

  @override
  Future<void> removeBookLocally(Book book) async {
    final owner = _ownerId;
    final existing = await _findLocalRecord(owner, book);
    if (existing == null) return;
    await _localSource.deletePermanently(owner, existing.localId);
  }

  @override
  Future<SyncStats> getSyncStats() {
    return _localSource.getSyncStats(_ownerId);
  }

  @override
  Future<void> sync() async {
    await syncWithResult();
  }

  @override
  Future<SyncResult> syncWithResult() {
    final existing = _inFlightSync;
    if (existing != null) {
      return existing;
    }

    final future = _executeSync().whenComplete(() {
      _inFlightSync = null;
    });
    _inFlightSync = future;
    return future;
  }

  Future<SyncResult> _executeSync() async {
    final now = DateTime.now().toUtc();

    if (!_tokenStorage.hasToken || _tokenStorage.isTokenExpired) {
      final result = SyncResult(abortedDueToAuth: true, timestamp: now);
      _lastSyncResult = result;
      return result;
    }

    if (_networkService != null && !_networkService.isOnline.value) {
      final reachable = await _networkService.checkReachability();
      if (!reachable) {
        final result = SyncResult(skippedBecauseOffline: true, timestamp: now);
        _lastSyncResult = result;
        return result;
      }
    }

    final owner = _ownerId;
    int pushedCreates = 0;
    int pushedUpdates = 0;
    int pushedDeletes = 0;
    int rolledBackCount = 0;
    int transientFailureCount = 0;
    int pulledCount = 0;
    bool abortedDueToAuth = false;
    final errors = <String>[];

    // Stage A: Push Pending in deterministic order:
    // 1. pendingCreate -> POST
    // 2. pendingUpdate -> PUT
    // 3. pendingDelete -> DELETE
    List<BookModel>? cachedRemoteSnapshot;

    final pendingCreates = await _localSource.getPendingRecords(
      owner,
      status: SyncStatus.pendingCreate,
    );

    for (final record in pendingCreates) {
      if (abortedDueToAuth) break;
      try {
        if (record.createAttempted) {
          // Best-effort duplicate guard when a previous POST may have reached
          // the server before a timeout/network drop. Note: the backend has no
          // idempotency-key support.
          cachedRemoteSnapshot ??= await _remoteDataSource.getBooks();
          final allLocal = await _localSource.getAllRecords(owner);
          final existingServerIds = allLocal
              .map((r) => r.serverId)
              .whereType<int>()
              .toSet();
          final matched = _findMatchingUnboundRemote(
            record,
            cachedRemoteSnapshot,
            existingServerIds,
          );
          if (matched != null) {
            await _localSource.applySyncSuccess(
              owner,
              record.localId,
              serverBook: matched,
            );
            pushedCreates++;
            continue;
          }
        }

        final created = await _remoteDataSource.createBook(
          record.toRemoteModel(),
        );
        await _localSource.applySyncSuccess(
          owner,
          record.localId,
          serverBook: created,
        );
        pushedCreates++;
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          abortedDueToAuth = true;
          errors.add(e.message);
          break;
        }
        if (_isRollbackClientError(e)) {
          await _localSource.rollbackFailedSync(
            owner,
            record.localId,
            e.message,
          );
          rolledBackCount++;
          errors.add('Create "${record.title}" rejected: ${e.message}');
        } else {
          await _localSource.markCreateAttempted(
            owner,
            record.localId,
            errorMessage: e.message,
          );
          transientFailureCount++;
          errors.add('Create "${record.title}" pending retry: ${e.message}');
        }
      } catch (e) {
        await _localSource.markCreateAttempted(
          owner,
          record.localId,
          errorMessage: e.toString(),
        );
        transientFailureCount++;
        errors.add('Create "${record.title}" failed unexpectedly.');
      }
    }

    if (!abortedDueToAuth) {
      final pendingUpdates = await _localSource.getPendingRecords(
        owner,
        status: SyncStatus.pendingUpdate,
      );
      for (final record in pendingUpdates) {
        if (abortedDueToAuth) break;
        if (record.serverId == null) {
          await _localSource.rollbackFailedSync(
            owner,
            record.localId,
            'Missing server ID for update.',
          );
          rolledBackCount++;
          errors.add(
            'Update "${record.title}" rolled back: missing server ID.',
          );
          continue;
        }
        try {
          await _remoteDataSource.updateBook(record.toRemoteModel());
          await _localSource.applySyncSuccess(owner, record.localId);
          pushedUpdates++;
        } on ApiException catch (e) {
          if (e.isUnauthorized) {
            abortedDueToAuth = true;
            errors.add(e.message);
            break;
          }
          if (_isRollbackClientError(e)) {
            await _localSource.rollbackFailedSync(
              owner,
              record.localId,
              e.message,
            );
            rolledBackCount++;
            errors.add('Update "${record.title}" rejected: ${e.message}');
          } else {
            await _localSource.markSyncError(owner, record.localId, e.message);
            transientFailureCount++;
            errors.add('Update "${record.title}" pending retry: ${e.message}');
          }
        } catch (_) {
          await _localSource.markSyncError(
            owner,
            record.localId,
            'Update failed unexpectedly.',
          );
          transientFailureCount++;
          errors.add('Update "${record.title}" failed unexpectedly.');
        }
      }
    }

    if (!abortedDueToAuth) {
      final pendingDeletes = await _localSource.getPendingRecords(
        owner,
        status: SyncStatus.pendingDelete,
      );
      for (final record in pendingDeletes) {
        if (abortedDueToAuth) break;
        final serverId = record.serverId;
        if (serverId == null) {
          await _localSource.deletePermanently(owner, record.localId);
          pushedDeletes++;
          continue;
        }
        try {
          await _remoteDataSource.deleteBook(serverId);
          await _localSource.deletePermanently(owner, record.localId);
          pushedDeletes++;
        } on ApiException catch (e) {
          if (e.isUnauthorized) {
            abortedDueToAuth = true;
            errors.add(e.message);
            break;
          }
          if (_isRollbackClientError(e)) {
            await _localSource.rollbackFailedSync(
              owner,
              record.localId,
              e.message,
            );
            rolledBackCount++;
            errors.add('Delete "${record.title}" rejected: ${e.message}');
          } else {
            await _localSource.markSyncError(owner, record.localId, e.message);
            transientFailureCount++;
            errors.add('Delete "${record.title}" pending retry: ${e.message}');
          }
        } catch (_) {
          await _localSource.markSyncError(
            owner,
            record.localId,
            'Delete failed unexpectedly.',
          );
          transientFailureCount++;
          errors.add('Delete "${record.title}" failed unexpectedly.');
        }
      }
    }

    // Stage B: Pull & Merge
    if (!abortedDueToAuth) {
      try {
        final remoteBooks = await _remoteDataSource.getBooks();
        await _localSource.mergeRemoteBooks(owner, remoteBooks);
        pulledCount = remoteBooks.length;
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          abortedDueToAuth = true;
        } else {
          transientFailureCount++;
        }
        errors.add(e.message);
      } catch (_) {
        transientFailureCount++;
        errors.add('Failed to refresh books from server.');
      }
    }

    final result = SyncResult(
      pushedCreates: pushedCreates,
      pushedUpdates: pushedUpdates,
      pushedDeletes: pushedDeletes,
      rolledBackCount: rolledBackCount,
      transientFailureCount: transientFailureCount,
      pulledCount: pulledCount,
      errors: errors,
      abortedDueToAuth: abortedDueToAuth,
      timestamp: DateTime.now().toUtc(),
    );
    _lastSyncResult = result;
    return result;
  }

  Future<LocalBookRecord?> _findLocalRecord(String owner, Book book) async {
    if (book.localId != null && book.localId!.isNotEmpty) {
      final byLocal = await _localSource.getByLocalId(owner, book.localId!);
      if (byLocal != null) return byLocal;
    }
    if (book.id != null) {
      return _localSource.getByServerId(owner, book.id!);
    }
    return null;
  }

  Future<void> _markOrRemoveUnsynced(
    String owner,
    LocalBookRecord existing,
  ) async {
    if (existing.syncStatus == SyncStatus.pendingCreate &&
        existing.serverId == null) {
      await _localSource.deletePermanently(owner, existing.localId);
      return;
    }
    await _localSource.markForDeletion(owner, existing.localId);
  }

  void _validateBookInput(Book book) {
    final titleError = Validators.bookTitle(book.title);
    if (titleError != null) {
      throw ApiException(message: titleError, statusCode: 400);
    }
    final authorError = Validators.bookAuthor(book.author);
    if (authorError != null) {
      throw ApiException(message: authorError, statusCode: 400);
    }
    final yearError = Validators.publicationYear(
      book.publicationYear.toString(),
    );
    if (yearError != null) {
      throw ApiException(message: yearError, statusCode: 400);
    }
  }

  bool _isRollbackClientError(ApiException exception) {
    final code = exception.statusCode;
    if (code == null || exception.isNetworkError) return false;
    // 401 is handled via session policy; 408 Request Timeout is transient.
    if (code == 401 || code == 408 || code == 429) return false;
    return code >= 400 && code < 500;
  }

  BookModel? _findMatchingUnboundRemote(
    LocalBookRecord local,
    List<BookModel> remoteBooks,
    Set<int> boundServerIds,
  ) {
    for (final remote in remoteBooks) {
      final remoteId = remote.id;
      if (remoteId == null || boundServerIds.contains(remoteId)) continue;
      if (remote.title.trim() == local.title.trim() &&
          remote.author.trim() == local.author.trim() &&
          remote.publicationYear == local.publicationYear) {
        return remote;
      }
    }
    return null;
  }
}
