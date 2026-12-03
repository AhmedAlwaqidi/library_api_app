import 'package:library_api_app/features/books/domain/entities/book.dart';

/// Contract for Books CRUD operations.
abstract class BooksRepository {
  Future<List<Book>> getBooks();
  Future<Book> getBookById(int id);
  Future<Book> createBook(Book book);
  Future<void> updateBook(Book book);
  Future<void> deleteBook(int id);
}
