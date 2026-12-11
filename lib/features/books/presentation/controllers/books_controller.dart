// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/network/network_service.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_permanently_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_all_local_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_sync_stats_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/remove_book_locally_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/sync_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';
import 'package:library_api_app/features/books/presentation/controllers/sync_service.dart';

/// Reactive GetX controller managing Offline-First Books CRUD and sync state.
class BooksController extends GetxController {
  BooksController({
    required this._getBooksUseCase,
    required this._getBookByIdUseCase,
    required this._createBookUseCase,
    required this._updateBookUseCase,
    required this._deleteBookUseCase,
    this._getAllLocalBooksUseCase,
    this._getSyncStatsUseCase,
    this._syncBooksUseCase,
    this._removeBookLocallyUseCase,
    this._deleteBookPermanentlyUseCase,
    this._networkService,
    this._syncService,
  });

  final GetBooksUseCase _getBooksUseCase;
  final GetBookByIdUseCase _getBookByIdUseCase;
  final CreateBookUseCase _createBookUseCase;
  final UpdateBookUseCase _updateBookUseCase;
  final DeleteBookUseCase _deleteBookUseCase;
  final GetAllLocalBooksUseCase? _getAllLocalBooksUseCase;
  final GetSyncStatsUseCase? _getSyncStatsUseCase;
  final SyncBooksUseCase? _syncBooksUseCase;
  final RemoveBookLocallyUseCase? _removeBookLocallyUseCase;
  final DeleteBookPermanentlyUseCase? _deleteBookPermanentlyUseCase;
  final NetworkService? _networkService;
  final SyncService? _syncService;

  final RxList<Book> books = <Book>[].obs;
  final RxList<Book> allLocalBooks = <Book>[].obs;
  final Rx<SyncStats> syncStats = const SyncStats().obs;
  final RxBool isLoading = false.obs;
  final RxBool isRefreshing = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isSyncing = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString syncErrorMessage = RxnString();
  final RxnString formErrorMessage = RxnString();
  final RxString searchQuery = ''.obs;

  Worker? _syncResultWorker;
  Worker? _syncingStateWorker;
  Worker? _authUserWorker;

  List<Book> get filteredBooks {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return books;
    return books.where((book) {
      return book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.publicationYear.toString().contains(query);
    }).toList();
  }

  bool get _isOnline => _networkService?.isOnline.value ?? true;

  @override
  void onInit() {
    super.onInit();
    final syncService = _syncService;
    if (syncService != null) {
      isSyncing.value = syncService.isSyncing.value;
      _syncingStateWorker = ever<bool>(
        syncService.isSyncing,
        (syncing) => isSyncing.value = syncing,
      );
      _syncResultWorker = ever<SyncResult?>(syncService.lastSyncResult, (
        result,
      ) async {
        if (result == null) return;
        await _reloadLocalState();
        _applySyncFeedback(result, showToast: result.hasRollbacks);
      });
    }

    if (Get.isRegistered<AuthController>()) {
      final auth = Get.find<AuthController>();
      _authUserWorker = ever(auth.currentUser, (user) {
        if (user == null) {
          books.clear();
          allLocalBooks.clear();
          syncStats.value = const SyncStats();
          errorMessage.value = null;
          syncErrorMessage.value = null;
        } else {
          loadBooks();
        }
      });
    }

    loadBooks();
  }

  @override
  void onClose() {
    _syncResultWorker?.dispose();
    _syncingStateWorker?.dispose();
    _authUserWorker?.dispose();
    super.onClose();
  }

  Future<void> _reloadLocalState() async {
    final visible = await _getBooksUseCase();
    books.assignAll(visible);

    if (_getAllLocalBooksUseCase != null) {
      final all = await _getAllLocalBooksUseCase();
      allLocalBooks.assignAll(all);
    } else {
      allLocalBooks.assignAll(visible);
    }

    if (_getSyncStatsUseCase != null) {
      syncStats.value = await _getSyncStatsUseCase();
    } else {
      syncStats.value = SyncStats(
        total: visible.length,
        synced: visible.where((b) => !b.isPendingSync).length,
      );
    }
  }

  Future<void> loadBooks() async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      await _reloadLocalState();
      if (_isOnline && (_syncService != null || _syncBooksUseCase != null)) {
        await syncNow(silentIfOffline: true);
      }
    } on ApiException catch (e) {
      if (books.isEmpty) {
        errorMessage.value = e.message;
      } else {
        syncErrorMessage.value = e.message;
      }
    } catch (_) {
      if (books.isEmpty) {
        errorMessage.value = 'Failed to load books. Please try again.';
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshBooks() async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;

    try {
      await _reloadLocalState();
      errorMessage.value = null;

      if (_syncService != null || _syncBooksUseCase != null) {
        final online = _networkService != null
            ? await _networkService.checkReachability(force: true)
            : true;
        if (!online) {
          _showSnackbar(
            'Offline Mode',
            'Showing locally cached books. Changes will sync when online.',
            isError: false,
          );
          return;
        }
        await syncNow(showFeedback: true);
      }
    } on ApiException catch (e) {
      if (books.isEmpty) {
        errorMessage.value = e.message;
      } else {
        _showSnackbar('Refresh Failed', e.message, isError: true);
      }
    } catch (_) {
      if (books.isEmpty) {
        errorMessage.value = 'Failed to refresh books.';
      } else {
        _showSnackbar(
          'Refresh Failed',
          'Could not refresh books.',
          isError: true,
        );
      }
    } finally {
      isRefreshing.value = false;
    }
  }

  Future<void> syncNow({
    bool showFeedback = false,
    bool silentIfOffline = false,
  }) async {
    if (_syncService == null && _syncBooksUseCase == null) return;
    if (isSyncing.value) return;

    if (_networkService != null && !_networkService.isOnline.value) {
      final online = await _networkService.checkReachability(force: true);
      if (!online) {
        if (!silentIfOffline) {
          _showSnackbar(
            'Offline',
            'Cannot sync while offline. Pending changes remain safely stored.',
            isError: true,
          );
        }
        return;
      }
    }

    isSyncing.value = true;
    try {
      final SyncResult result;
      if (_syncService != null) {
        result = await _syncService.syncWithResult();
      } else {
        result = await _syncBooksUseCase!.syncWithResult();
      }
      await _reloadLocalState();
      _applySyncFeedback(
        result,
        showToast: showFeedback || result.hasRollbacks,
      );
    } on ApiException catch (e) {
      syncErrorMessage.value = e.message;
      if (showFeedback) {
        _showSnackbar('Sync Failed', e.message, isError: true);
      }
    } catch (_) {
      syncErrorMessage.value = 'Synchronization failed. Pending changes kept.';
      if (showFeedback) {
        _showSnackbar(
          'Sync Failed',
          'Could not synchronize with the server.',
          isError: true,
        );
      }
    } finally {
      isSyncing.value = _syncService?.isSyncing.value ?? false;
    }
  }

  void _applySyncFeedback(SyncResult result, {required bool showToast}) {
    if (result.skippedBecauseOffline || result.abortedDueToAuth) {
      return;
    }

    if (result.hasErrors) {
      syncErrorMessage.value = result.errors.join('\n');
      if (showToast) {
        _showSnackbar(
          result.hasRollbacks ? 'Sync Rolled Back' : 'Sync Incomplete',
          result.errors.first,
          isError: true,
        );
      }
    } else {
      syncErrorMessage.value = null;
      if (showToast) {
        _showSnackbar(
          'Synchronized',
          result.totalPushed > 0
              ? 'Synced ${result.totalPushed} pending change(s).'
              : 'Library is up to date.',
          isError: false,
        );
      }
    }
  }

  Future<Book?> fetchBookById(int id) async {
    try {
      final book = await _getBookByIdUseCase(id);
      await _reloadLocalState();
      return book;
    } on ApiException catch (e) {
      _showSnackbar('Error', e.message, isError: true);
      return null;
    } catch (_) {
      _showSnackbar('Error', 'Unable to load book details.', isError: true);
      return null;
    }
  }

  Future<bool> createBook({
    required String title,
    required String author,
    required int publicationYear,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    formErrorMessage.value = null;

    try {
      final created = await _createBookUseCase(
        Book(
          title: title.trim(),
          author: author.trim(),
          publicationYear: publicationYear,
        ),
      );

      if (_syncService == null && _syncBooksUseCase == null) {
        // Fallback compatibility for minimal mocked tests.
        if (created.id != null) {
          books.insert(0, created);
        } else {
          await _reloadLocalState();
        }
      } else {
        await _reloadLocalState();
      }

      if (_isOnline && (_syncService != null || _syncBooksUseCase != null)) {
        await syncNow(silentIfOffline: true);
        _showSnackbar(
          'Book Added',
          '"${created.title}" was saved.',
          isError: false,
        );
      } else {
        _showSnackbar(
          'Saved Offline',
          '"${created.title}" queued to sync when online.',
          isError: false,
        );
      }
      return true;
    } on ApiException catch (e) {
      formErrorMessage.value = e.message;
      return false;
    } catch (_) {
      formErrorMessage.value = 'Failed to create book. Please try again.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateBook({
    int? id,
    String? localId,
    required String title,
    required String author,
    required int publicationYear,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    formErrorMessage.value = null;

    final updated = Book(
      id: id,
      localId: localId,
      title: title.trim(),
      author: author.trim(),
      publicationYear: publicationYear,
    );

    try {
      await _updateBookUseCase(updated);

      if (_syncService == null && _syncBooksUseCase == null) {
        final index = books.indexWhere(
          (b) =>
              (localId != null && b.localId == localId) ||
              (id != null && b.id == id),
        );
        if (index != -1) {
          books[index] = updated;
        } else {
          books.add(updated);
        }
      } else {
        await _reloadLocalState();
      }

      if (_isOnline && (_syncService != null || _syncBooksUseCase != null)) {
        await syncNow(silentIfOffline: true);
        _showSnackbar(
          'Book Updated',
          '"${updated.title}" was updated.',
          isError: false,
        );
      } else {
        _showSnackbar(
          'Updated Offline',
          '"${updated.title}" queued to sync when online.',
          isError: false,
        );
      }
      return true;
    } on ApiException catch (e) {
      formErrorMessage.value = e.message;
      return false;
    } catch (_) {
      formErrorMessage.value = 'Failed to update book. Please try again.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> removeBookLocally(Book book) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      if (_removeBookLocallyUseCase != null) {
        await _removeBookLocallyUseCase(book);
        await _reloadLocalState();
      } else {
        books.removeWhere(
          (item) =>
              (book.localId != null && item.localId == book.localId) ||
              (book.id != null && item.id == book.id),
        );
      }
      _showSnackbar(
        'Removed Locally',
        '"${book.title}" was removed from this device.',
        isError: false,
      );
      return true;
    } on ApiException catch (e) {
      _showSnackbar('Remove Failed', e.message, isError: true);
      return false;
    } catch (_) {
      _showSnackbar(
        'Remove Failed',
        'Unable to remove book locally.',
        isError: true,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteBookPermanently(Book book) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      if (_deleteBookPermanentlyUseCase != null) {
        await _deleteBookPermanentlyUseCase(book);
        await _reloadLocalState();
      } else if (book.id != null) {
        await _deleteBookUseCase(book.id!);
        books.removeWhere((item) => item.id == book.id);
      }

      if (_isOnline && (_syncService != null || _syncBooksUseCase != null)) {
        await syncNow(silentIfOffline: true);
        _showSnackbar(
          'Book Deleted',
          '"${book.title}" was deleted permanently.',
          isError: false,
        );
      } else {
        _showSnackbar(
          'Deletion Queued',
          '"${book.title}" will be deleted from the server when online.',
          isError: false,
        );
      }
      return true;
    } on ApiException catch (e) {
      _showSnackbar('Delete Failed', e.message, isError: true);
      return false;
    } catch (_) {
      _showSnackbar('Delete Failed', 'Unable to delete book.', isError: true);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Kept for backwards compatibility; delegates to [deleteBookPermanently].
  Future<bool> deleteBook(Book book) => deleteBookPermanently(book);

  void clearFormError() {
    formErrorMessage.value = null;
  }

  void dismissSyncError() {
    syncErrorMessage.value = null;
  }

  void _showSnackbar(String title, String message, {required bool isError}) {
    try {
      if (Get.overlayContext == null) return;
      Get.snackbar(
        title,
        message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        colorText: Colors.white,
      );
    } catch (_) {
      // Ignore overlay errors when running headless unit tests.
    }
  }
}
