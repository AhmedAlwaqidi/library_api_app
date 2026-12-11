import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/constants/storage_keys.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/core/storage/token_storage_service.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/app_database.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/drift_book_local_source.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_result.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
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
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:mocktail/mocktail.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _MockBooksRepository extends Mock implements BooksRepository {}

class _MockGetStorage extends Mock implements GetStorage {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(
      const Book(title: '', author: '', publicationYear: 2024),
    );
  });

  group('BookModel', () {
    test('serializes create and update JSON payloads accurately', () {
      const model = BookModel(
        id: 7,
        title: 'Clean Code',
        author: 'Robert Martin',
        publicationYear: 2008,
      );

      expect(model.toCreateJson(), {
        'title': 'Clean Code',
        'author': 'Robert Martin',
        'publicationYear': 2008,
      });
      expect(model.toUpdateJson(), {
        'id': 7,
        'title': 'Clean Code',
        'author': 'Robert Martin',
        'publicationYear': 2008,
      });

      final parsed = BookModel.fromJson({
        'id': 7,
        'title': 'Clean Code',
        'author': 'Robert Martin',
        'publicationYear': 2008,
      });
      expect(parsed.id, 7);
      expect(parsed.title, 'Clean Code');
      expect(parsed.author, 'Robert Martin');
      expect(parsed.publicationYear, 2008);
    });
  });

  group('BooksRemoteDataSource & BooksRepositoryImpl HTTP contracts', () {
    late Dio dio;
    late BooksRemoteDataSource remoteDataSource;
    late DriftBookLocalSource localSource;
    late BooksRepositoryImpl repository;

    setUp(() async {
      dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
      remoteDataSource = BooksRemoteDataSource(dio);
      localSource = DriftBookLocalSource(
        database: AppDatabase(NativeDatabase.memory()),
      );
      await localSource.init();

      final box = _MockGetStorage();
      when(() => box.read<String>(any())).thenAnswer((inv) {
        final key = inv.positionalArguments[0] as String;
        if (key == StorageKeys.accessToken) return 'jwt-token';
        if (key == StorageKeys.username) return 'ahmed';
        return null;
      });
      repository = BooksRepositoryImpl(
        localSource: localSource,
        remoteDataSource: remoteDataSource,
        tokenStorage: TokenStorageService(storage: box),
      );
    });

    tearDown(() async {
      await localSource.dispose();
    });

    test('getBooks returns populated list and empty list', () async {
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, ApiConstants.books);
        return ResponseBody.fromString(
          '[{"id":1,"title":"Dune","author":"Frank Herbert","publicationYear":1965}]',
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      });

      final books = await remoteDataSource.getBooks();
      expect(books, hasLength(1));
      expect(books.first.title, 'Dune');

      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (options) async => ResponseBody.fromString(
          '[]',
          200,
          headers: {
            'content-type': ['application/json'],
          },
        ),
      );
      expect(await remoteDataSource.getBooks(), isEmpty);
    });

    test(
      'createBook handles HTTP 201 and update/delete handle HTTP 204',
      () async {
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.method == 'POST') {
            return ResponseBody.fromString(
              '{"id":10,"title":"Refactoring","author":"Martin Fowler","publicationYear":2018}',
              201,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
          if (options.method == 'PUT') {
            expect(options.path, ApiConstants.bookById(10));
            return ResponseBody.fromString('', 204);
          }
          if (options.method == 'DELETE') {
            expect(options.path, ApiConstants.bookById(10));
            return ResponseBody.fromString('', 204);
          }
          return ResponseBody.fromString('', 404);
        });

        final created = await remoteDataSource.createBook(
          const BookModel(
            title: 'Refactoring',
            author: 'Martin Fowler',
            publicationYear: 2018,
          ),
        );
        expect(created.id, 10);

        await remoteDataSource.updateBook(
          BookModel.fromEntity(created.copyWith(title: 'Refactoring 2nd Ed')),
        );
        await remoteDataSource.deleteBook(10);
      },
    );

    test('propagates ApiException on 401 unauthorized', () async {
      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (options) async => ResponseBody.fromString('', 401),
      );

      await expectLater(
        () => remoteDataSource.getBooks(),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );

      // Repository sync aborts safely on 401 without crashing.
      final syncResult = await repository.syncWithResult();
      expect(syncResult.abortedDueToAuth, isTrue);
    });
  });

  group('BooksController', () {
    late _MockBooksRepository repo;
    late BooksController controller;
    late List<Book> store;

    setUp(() {
      repo = _MockBooksRepository();
      store = [
        const Book(
          id: 1,
          localId: 'srv-1',
          title: 'Clean Code',
          author: 'Robert Martin',
          publicationYear: 2008,
          syncStatus: SyncStatus.synced,
        ),
      ];

      when(() => repo.getBooks()).thenAnswer((_) async => List.of(store));
      when(() => repo.getAllLocalRecords())
          .thenAnswer((_) async => List.of(store));
      when(() => repo.getSyncStats()).thenAnswer(
        (_) async => SyncStats(
          total: store.length,
          synced: store.where((b) => b.syncStatus == SyncStatus.synced).length,
          pendingCreate: store
              .where((b) => b.syncStatus == SyncStatus.pendingCreate)
              .length,
          pendingUpdate: store
              .where((b) => b.syncStatus == SyncStatus.pendingUpdate)
              .length,
        ),
      );
      when(
        () => repo.syncWithResult(),
      ).thenAnswer((_) async => SyncResult(timestamp: DateTime.now().toUtc()));

      controller = BooksController(
        getBooksUseCase: GetBooksUseCase(repo),
        getBookByIdUseCase: GetBookByIdUseCase(repo),
        createBookUseCase: CreateBookUseCase(repo),
        updateBookUseCase: UpdateBookUseCase(repo),
        deleteBookUseCase: DeleteBookUseCase(repo),
        getAllLocalBooksUseCase: GetAllLocalBooksUseCase(repo),
        getSyncStatsUseCase: GetSyncStatsUseCase(repo),
        syncBooksUseCase: SyncBooksUseCase(repo),
        removeBookLocallyUseCase: RemoveBookLocallyUseCase(repo),
        deleteBookPermanentlyUseCase: DeleteBookPermanentlyUseCase(repo),
      );
    });

    test(
      'loads, filters, creates, updates, and dual-deletes books reactively',
      () async {
        await controller.loadBooks();
        expect(controller.books, hasLength(1));
        expect(controller.syncStats.value.total, 1);
        expect(controller.errorMessage.value, isNull);

        controller.searchQuery.value = 'martin';
        expect(controller.filteredBooks, hasLength(1));
        controller.searchQuery.value = 'nonexistent';
        expect(controller.filteredBooks, isEmpty);
        controller.searchQuery.value = '';

        when(() => repo.createBook(any())).thenAnswer((inv) async {
          final input = inv.positionalArguments[0] as Book;
          final created = Book(
            id: 2,
            localId: 'loc-2',
            title: input.title,
            author: input.author,
            publicationYear: input.publicationYear,
            syncStatus: SyncStatus.pendingCreate,
          );
          store.insert(0, created);
          return created;
        });

        final created = await controller.createBook(
          title: 'The Pragmatic Programmer',
          author: 'Hunt & Thomas',
          publicationYear: 1999,
        );
        expect(created, isTrue);
        expect(controller.books, hasLength(2));
        expect(controller.books.first.id, 2);

        when(() => repo.updateBook(any())).thenAnswer((inv) async {
          final input = inv.positionalArguments[0] as Book;
          final idx = store.indexWhere((b) => b.id == input.id);
          store[idx] = input.copyWith(syncStatus: SyncStatus.pendingUpdate);
          return store[idx];
        });
        final updated = await controller.updateBook(
          id: 2,
          localId: 'loc-2',
          title: 'The Pragmatic Programmer 20th',
          author: 'Hunt & Thomas',
          publicationYear: 2019,
        );
        expect(updated, isTrue);
        expect(controller.books.first.title, 'The Pragmatic Programmer 20th');

        when(() => repo.deleteBookPermanently(any())).thenAnswer((inv) async {
          final target = inv.positionalArguments[0] as Book;
          store.removeWhere((b) => b.localId == target.localId);
        });
        final deleted = await controller.deleteBookPermanently(
          controller.books.first,
        );
        expect(deleted, isTrue);
        expect(controller.books, hasLength(1));

        when(() => repo.removeBookLocally(any())).thenAnswer((inv) async {
          final target = inv.positionalArguments[0] as Book;
          store.removeWhere((b) => b.localId == target.localId);
        });
        final removedLocal = await controller.removeBookLocally(
          controller.books.first,
        );
        expect(removedLocal, isTrue);
        expect(controller.books, isEmpty);
      },
    );

    test(
      'sets errorMessage when loadBooks fails and local store is empty',
      () async {
        when(() => repo.getBooks()).thenThrow(
          const ApiException(
            message: 'Server unreachable',
            isNetworkError: true,
          ),
        );

        await controller.loadBooks();
        expect(controller.errorMessage.value, 'Server unreachable');
        expect(controller.books, isEmpty);
      },
    );
  });
}
