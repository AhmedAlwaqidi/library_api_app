import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_api_app/core/constants/api_constants.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/repositories/books_repository_impl.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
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

  group('BooksRemoteDataSource & BooksRepositoryImpl', () {
    late Dio dio;
    late BooksRepositoryImpl repository;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
      repository = BooksRepositoryImpl(BooksRemoteDataSource(dio));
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

      final books = await repository.getBooks();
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
      expect(await repository.getBooks(), isEmpty);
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

        final created = await repository.createBook(
          const Book(
            title: 'Refactoring',
            author: 'Martin Fowler',
            publicationYear: 2018,
          ),
        );
        expect(created.id, 10);

        await repository.updateBook(
          created.copyWith(title: 'Refactoring 2nd Ed'),
        );
        await repository.deleteBook(10);
      },
    );

    test('propagates ApiException on 401 unauthorized', () async {
      dio.httpClientAdapter = _FakeHttpClientAdapter(
        (options) async => ResponseBody.fromString('', 401),
      );

      await expectLater(
        () => repository.getBooks(),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );
    });
  });

  group('BooksController', () {
    late _MockBooksRepository repo;
    late BooksController controller;

    setUp(() {
      repo = _MockBooksRepository();
      controller = BooksController(
        getBooksUseCase: GetBooksUseCase(repo),
        getBookByIdUseCase: GetBookByIdUseCase(repo),
        createBookUseCase: CreateBookUseCase(repo),
        updateBookUseCase: UpdateBookUseCase(repo),
        deleteBookUseCase: DeleteBookUseCase(repo),
      );
    });

    test(
      'loads, filters, creates, updates, and deletes books reactively',
      () async {
        when(() => repo.getBooks()).thenAnswer(
          (_) async => const [
            Book(
              id: 1,
              title: 'Clean Code',
              author: 'Robert Martin',
              publicationYear: 2008,
            ),
          ],
        );

        await controller.loadBooks();
        expect(controller.books, hasLength(1));
        expect(controller.errorMessage.value, isNull);

        controller.searchQuery.value = 'martin';
        expect(controller.filteredBooks, hasLength(1));
        controller.searchQuery.value = 'nonexistent';
        expect(controller.filteredBooks, isEmpty);
        controller.searchQuery.value = '';

        when(() => repo.createBook(any())).thenAnswer(
          (_) async => const Book(
            id: 2,
            title: 'The Pragmatic Programmer',
            author: 'Hunt & Thomas',
            publicationYear: 1999,
          ),
        );
        final created = await controller.createBook(
          title: 'The Pragmatic Programmer',
          author: 'Hunt & Thomas',
          publicationYear: 1999,
        );
        expect(created, isTrue);
        expect(controller.books, hasLength(2));
        expect(controller.books.first.id, 2);

        when(() => repo.updateBook(any())).thenAnswer((_) async {});
        final updated = await controller.updateBook(
          id: 2,
          title: 'The Pragmatic Programmer 20th',
          author: 'Hunt & Thomas',
          publicationYear: 2019,
        );
        expect(updated, isTrue);
        expect(controller.books.first.title, 'The Pragmatic Programmer 20th');

        when(() => repo.deleteBook(2)).thenAnswer((_) async {});
        final deleted = await controller.deleteBook(controller.books.first);
        expect(deleted, isTrue);
        expect(controller.books, hasLength(1));
      },
    );

    test('sets errorMessage when loadBooks fails', () async {
      when(() => repo.getBooks()).thenThrow(
        const ApiException(message: 'Server unreachable', isNetworkError: true),
      );

      await controller.loadBooks();
      expect(controller.errorMessage.value, 'Server unreachable');
      expect(controller.books, isEmpty);
    });
  });
}
