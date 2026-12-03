import 'package:library_api_app/features/books/data/datasources/books_remote_datasource.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/repositories/books_repository.dart';

/// Repository implementation mapping [BookModel] DTOs to [Book] domain entities.
class BooksRepositoryImpl implements BooksRepository {
  const BooksRepositoryImpl(this._remoteDataSource);

  final BooksRemoteDataSource _remoteDataSource;

  @override
  Future<List<Book>> getBooks() async {
    return _remoteDataSource.getBooks();
  }

  @override
  Future<Book> getBookById(int id) {
    return _remoteDataSource.getBookById(id);
  }

  @override
  Future<Book> createBook(Book book) {
    return _remoteDataSource.createBook(BookModel.fromEntity(book));
  }

  @override
  Future<void> updateBook(Book book) {
    return _remoteDataSource.updateBook(BookModel.fromEntity(book));
  }

  @override
  Future<void> deleteBook(int id) {
    return _remoteDataSource.deleteBook(id);
  }
}
