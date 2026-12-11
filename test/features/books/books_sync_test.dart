import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/app_database.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/drift_book_local_source.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';
import 'package:mocktail/mocktail.dart';

class _MockBooksRemoteDataSource extends Mock
    implements BooksRemoteDataSource {}

class _MockGetStorage extends Mock implements GetStorage {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(
      const BookModel(
        title: 'Fallback',
        author: 'Author',
        publicationYear: 2024,
      ),
    );
  });

  late _MockBooksRemoteDataSource remote;
  late _MockGetStorage mockBox;
  late Map<String, dynamic> tokenStore;
  late TokenStorageService tokenStorage;
  late DriftBookLocalSource localSource;
  late BooksRepositoryImpl repository;

  setUp(() async {
    remote = _MockBooksRemoteDataSource();
    mockBox = _MockGetStorage();
    tokenStore = {
      StorageKeys.accessToken: 'jwt-valid',
      StorageKeys.username: 'ahmed',
    };
    when(() => mockBox.read<String>(any())).thenAnswer((inv) {
      final value = tokenStore[inv.positionalArguments[0] as String];
      return value is String ? value : null;
    });
    when(() => mockBox.write(any(), any())).thenAnswer((inv) async {
      tokenStore[inv.positionalArguments[0] as String] =
          inv.positionalArguments[1];
    });
    when(() => mockBox.remove(any())).thenAnswer((inv) async {
      tokenStore.remove(inv.positionalArguments[0] as String);
    });

    tokenStorage = TokenStorageService(storage: mockBox);
    localSource = DriftBookLocalSource(
      database: AppDatabase(NativeDatabase.memory()),
    );
    await localSource.init();

    repository = BooksRepositoryImpl(
      localSource: localSource,
      remoteDataSource: remote,
      tokenStorage: tokenStorage,
    );
  });

  tearDown(() async {
    await localSource.dispose();
  });

  test('local-first create, update, and delete update local store immediately', () async {
    final created = await repository.createBook(
      const Book(
        title: 'Offline Book',
        author: 'Offline Author',
        publicationYear: 2025,
      ),
    );

    expect(created.id, isNull);
    expect(created.localId, isNotNull);
    expect(created.syncStatus, SyncStatus.pendingCreate);

    var books = await repository.getBooks();
    expect(books, hasLength(1));

    // Updating a pendingCreate stays pendingCreate.
    final updatedCreate = await repository.updateBook(
      created.copyWith(title: 'Offline Book Edited'),
    );
    expect(updatedCreate.syncStatus, SyncStatus.pendingCreate);
    expect(updatedCreate.title, 'Offline Book Edited');

    // Deleting an unsynced pendingCreate removes it immediately.
    await repository.deleteBookPermanently(updatedCreate);
    expect(await repository.getAllLocalRecords(), isEmpty);

    // Seed a synced book to verify pendingUpdate & pendingDelete offline flows.
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'srv_ahmed_10',
        ownerId: 'ahmed',
        serverId: 10,
        title: 'Synced Book',
        author: 'Author 10',
        publicationYear: 2020,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    final syncedBook = (await repository.getBooks()).first;
    final edited = await repository.updateBook(
      syncedBook.copyWith(title: 'Synced Book Modified'),
    );
    expect(edited.syncStatus, SyncStatus.pendingUpdate);

    await repository.deleteBookPermanently(edited);
    expect(await repository.getBooks(), isEmpty);
    final stats = await repository.getSyncStats();
    expect(stats.total, 1);
    expect(stats.pendingDelete, 1);

    verifyNever(() => remote.createBook(any()));
    verifyNever(() => remote.updateBook(any()));
    verifyNever(() => remote.deleteBook(any()));
  });

  test(
    'sync executes Push Pending (create, update, delete) before Pull & Merge',
    () async {
      final callOrder = <String>[];

      // Seed 1 pendingCreate, 1 pendingUpdate, 1 pendingDelete, 1 synced.
      await localSource.insertBook(
        LocalBookRecord(
          localId: 'loc-create',
          ownerId: 'ahmed',
          serverId: null,
          title: 'New Offline',
          author: 'Author C',
          publicationYear: 2024,
          syncStatus: SyncStatus.pendingCreate,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await localSource.insertBook(
        LocalBookRecord(
          localId: 'srv-2',
          ownerId: 'ahmed',
          serverId: 2,
          title: 'Updated Offline',
          author: 'Author U',
          publicationYear: 2021,
          syncStatus: SyncStatus.pendingUpdate,
          updatedAt: DateTime.now().toUtc(),
          rollbackTitle: 'Old Title',
          rollbackAuthor: 'Author U',
          rollbackPublicationYear: 2020,
          rollbackSyncStatus: SyncStatus.synced,
        ),
      );
      await localSource.insertBook(
        LocalBookRecord(
          localId: 'srv-3',
          ownerId: 'ahmed',
          serverId: 3,
          title: 'Deleted Offline',
          author: 'Author D',
          publicationYear: 2019,
          syncStatus: SyncStatus.pendingDelete,
          updatedAt: DateTime.now().toUtc(),
          rollbackTitle: 'Deleted Offline',
          rollbackAuthor: 'Author D',
          rollbackPublicationYear: 2019,
          rollbackSyncStatus: SyncStatus.synced,
        ),
      );

      when(() => remote.createBook(any())).thenAnswer((_) async {
        callOrder.add('POST');
        return const BookModel(
          id: 99,
          title: 'New Offline',
          author: 'Author C',
          publicationYear: 2024,
        );
      });
      when(() => remote.updateBook(any())).thenAnswer((_) async {
        callOrder.add('PUT');
      });
      when(() => remote.deleteBook(3)).thenAnswer((_) async {
        callOrder.add('DELETE');
      });
      when(() => remote.getBooks()).thenAnswer((_) async {
        callOrder.add('GET');
        return const [
          BookModel(
            id: 99,
            title: 'New Offline',
            author: 'Author C',
            publicationYear: 2024,
          ),
          BookModel(
            id: 2,
            title: 'Updated Offline',
            author: 'Author U',
            publicationYear: 2021,
          ),
          BookModel(
            id: 4,
            title: 'Server Only Book',
            author: 'Author S',
            publicationYear: 2023,
          ),
        ];
      });

      final result = await repository.syncWithResult();

      expect(callOrder, ['POST', 'PUT', 'DELETE', 'GET']);
      expect(result.pushedCreates, 1);
      expect(result.pushedUpdates, 1);
      expect(result.pushedDeletes, 1);
      expect(result.pulledCount, 3);
      expect(result.hasErrors, isFalse);

      final books = await repository.getBooks();
      expect(books, hasLength(3));
      expect(books.every((b) => b.syncStatus == SyncStatus.synced), isTrue);
      expect(books.firstWhere((b) => b.localId == 'loc-create').id, 99);
      expect(await localSource.getByServerId('ahmed', 3), isNull);
    },
  );

  test('rolls back create, update, and delete on 4xx client errors', () async {
    // 1. pendingCreate -> 400 rollback removes invalid create
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'bad-create',
        ownerId: 'ahmed',
        serverId: null,
        title: 'Invalid Create',
        author: 'Author',
        publicationYear: 2024,
        syncStatus: SyncStatus.pendingCreate,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    // 2. pendingUpdate -> 400 rollback restores old state
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'bad-update',
        ownerId: 'ahmed',
        serverId: 20,
        title: 'Invalid Edit',
        author: 'Edited Author',
        publicationYear: 2025,
        syncStatus: SyncStatus.pendingUpdate,
        updatedAt: DateTime.now().toUtc(),
        rollbackTitle: 'Valid Title',
        rollbackAuthor: 'Valid Author',
        rollbackPublicationYear: 2020,
        rollbackSyncStatus: SyncStatus.synced,
      ),
    );
    // 3. pendingDelete -> 403 rollback restores deleted book to visible list
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'bad-delete',
        ownerId: 'ahmed',
        serverId: 30,
        title: 'Protected Book',
        author: 'Author P',
        publicationYear: 2019,
        syncStatus: SyncStatus.pendingDelete,
        updatedAt: DateTime.now().toUtc(),
        rollbackTitle: 'Protected Book',
        rollbackAuthor: 'Author P',
        rollbackPublicationYear: 2019,
        rollbackSyncStatus: SyncStatus.synced,
      ),
    );

    when(
      () => remote.createBook(any()),
    ).thenThrow(const ApiException(message: 'Title invalid', statusCode: 400));
    when(() => remote.updateBook(any())).thenThrow(
      const ApiException(message: 'Validation rejected', statusCode: 422),
    );
    when(() => remote.deleteBook(30)).thenThrow(
      const ApiException(message: 'Forbidden delete', statusCode: 403),
    );
    when(() => remote.getBooks()).thenAnswer(
      (_) async => const [
        BookModel(
          id: 20,
          title: 'Valid Title',
          author: 'Valid Author',
          publicationYear: 2020,
        ),
        BookModel(
          id: 30,
          title: 'Protected Book',
          author: 'Author P',
          publicationYear: 2019,
        ),
      ],
    );

    final result = await repository.syncWithResult();

    expect(result.rolledBackCount, 3);
    expect(result.errors, hasLength(3));

    expect(await localSource.getByLocalId('ahmed', 'bad-create'), isNull);

    final restoredUpdate = await localSource.getByLocalId(
      'ahmed',
      'bad-update',
    );
    expect(restoredUpdate?.title, 'Valid Title');
    expect(restoredUpdate?.syncStatus, SyncStatus.synced);

    final restoredDelete = await localSource.getByLocalId(
      'ahmed',
      'bad-delete',
    );
    expect(restoredDelete?.syncStatus, SyncStatus.synced);
    expect(
      (await repository.getBooks()).map((b) => b.id),
      containsAll([20, 30]),
    );
  });

  test('retains pending operations on timeout/5xx and aborts safely on 401', () async {
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'loc-1',
        ownerId: 'ahmed',
        serverId: null,
        title: 'Offline Book',
        author: 'Author',
        publicationYear: 2024,
        syncStatus: SyncStatus.pendingCreate,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await localSource.insertBook(
      LocalBookRecord(
        localId: 'srv-5',
        ownerId: 'ahmed',
        serverId: 5,
        title: 'Updated Book',
        author: 'Author 5',
        publicationYear: 2022,
        syncStatus: SyncStatus.pendingUpdate,
        updatedAt: DateTime.now().toUtc(),
        rollbackTitle: 'Old 5',
        rollbackAuthor: 'Author 5',
        rollbackPublicationYear: 2021,
        rollbackSyncStatus: SyncStatus.synced,
      ),
    );

    when(
      () => remote.createBook(any()),
    ).thenThrow(const ApiException(message: 'Timeout', isNetworkError: true));
    when(
      () => remote.updateBook(any()),
    ).thenThrow(const ApiException(message: 'Server Error', statusCode: 503));
    when(
      () => remote.getBooks(),
    ).thenThrow(const ApiException(message: 'Server Error', statusCode: 503));

    final transientResult = await repository.syncWithResult();
    expect(transientResult.transientFailureCount, 3);
    expect(transientResult.rolledBackCount, 0);

    final pendingAfter5xx = await localSource.getPendingRecords('ahmed');
    expect(pendingAfter5xx, hasLength(2));
    expect(
      pendingAfter5xx.firstWhere((r) => r.localId == 'loc-1').createAttempted,
      isTrue,
    );

    // Now simulate 401 on GET/check -> must abort without losing pending writes
    when(
      () => remote.getBooks(),
    ).thenThrow(const ApiException(message: 'Unauthorized', statusCode: 401));

    final authResult = await repository.syncWithResult();
    expect(authResult.abortedDueToAuth, isTrue);
    expect(await localSource.getPendingRecords('ahmed'), hasLength(2));
  });

  test(
    'prevents duplicate concurrent syncs and avoids duplicate create on retry',
    () async {
      await localSource.insertBook(
        LocalBookRecord(
          localId: 'loc-retry',
          ownerId: 'ahmed',
          serverId: null,
          title: 'Timed Out Create',
          author: 'Author T',
          publicationYear: 2025,
          syncStatus: SyncStatus.pendingCreate,
          updatedAt: DateTime.now().toUtc(),
          createAttempted: true,
        ),
      );

      final completer = Completer<List<BookModel>>();
      when(() => remote.getBooks()).thenAnswer((_) => completer.future);

      final future1 = repository.syncWithResult();
      final future2 = repository.syncWithResult();

      completer.complete(const [
        BookModel(
          id: 77,
          title: 'Timed Out Create',
          author: 'Author T',
          publicationYear: 2025,
        ),
      ]);

      final results = await Future.wait([future1, future2]);
      expect(results[0].pushedCreates, 1);
      expect(results[1].pushedCreates, 1);

      // Matching remote book was found -> no duplicate POST called.
      verifyNever(() => remote.createBook(any()));

      final saved = await localSource.getByLocalId('ahmed', 'loc-retry');
      expect(saved?.serverId, 77);
      expect(saved?.syncStatus, SyncStatus.synced);
    },
  );

  test(
    'logout keeps pending records and different user cannot see them',
    () async {
      await repository.createBook(
        const Book(
          title: 'Ahmed Private Draft',
          author: 'Ahmed',
          publicationYear: 2025,
        ),
      );
      expect(await repository.getBooks(), hasLength(1));

      // Logout clears session token/username
      tokenStore.clear();

      // Switch to another user
      tokenStore[StorageKeys.accessToken] = 'jwt-bob';
      tokenStore[StorageKeys.username] = 'bob';
      expect(await repository.getBooks(), isEmpty);

      // Switch back to Ahmed
      tokenStore[StorageKeys.accessToken] = 'jwt-ahmed';
      tokenStore[StorageKeys.username] = 'ahmed';
      final restored = await repository.getBooks();
      expect(restored, hasLength(1));
      expect(restored.first.title, 'Ahmed Private Draft');
      expect(restored.first.syncStatus, SyncStatus.pendingCreate);
    },
  );
}
