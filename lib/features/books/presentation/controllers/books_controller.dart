// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/core/network/api_exception.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/usecases/create_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/delete_book_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_book_by_id_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/get_books_usecase.dart';
import 'package:library_api_app/features/books/domain/usecases/update_book_usecase.dart';

/// Reactive GetX controller managing Books CRUD state and actions.
class BooksController extends GetxController {
  BooksController({
    required this._getBooksUseCase,
    required this._getBookByIdUseCase,
    required this._createBookUseCase,
    required this._updateBookUseCase,
    required this._deleteBookUseCase,
  });

  final GetBooksUseCase _getBooksUseCase;
  final GetBookByIdUseCase _getBookByIdUseCase;
  final CreateBookUseCase _createBookUseCase;
  final UpdateBookUseCase _updateBookUseCase;
  final DeleteBookUseCase _deleteBookUseCase;

  final RxList<Book> books = <Book>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isRefreshing = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString formErrorMessage = RxnString();
  final RxString searchQuery = ''.obs;

  List<Book> get filteredBooks {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return books;
    return books.where((book) {
      return book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.publicationYear.toString().contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    loadBooks();
  }

  Future<void> loadBooks() async {
    if (isLoading.value) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _getBooksUseCase();
      books.assignAll(result);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Failed to load books. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshBooks() async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;

    try {
      final result = await _getBooksUseCase();
      books.assignAll(result);
      errorMessage.value = null;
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

  Future<Book?> fetchBookById(int id) async {
    try {
      final book = await _getBookByIdUseCase(id);
      final index = books.indexWhere((b) => b.id == id);
      if (index != -1) {
        books[index] = book;
      }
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
      if (created.id != null) {
        books.insert(0, created);
      } else {
        await refreshBooks();
      }
      _showSnackbar(
        'Book Added',
        '"${created.title}" was added.',
        isError: false,
      );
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
    required int id,
    required String title,
    required String author,
    required int publicationYear,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    formErrorMessage.value = null;

    final updated = Book(
      id: id,
      title: title.trim(),
      author: author.trim(),
      publicationYear: publicationYear,
    );

    try {
      await _updateBookUseCase(updated);
      final index = books.indexWhere((b) => b.id == id);
      if (index != -1) {
        books[index] = updated;
      } else {
        books.add(updated);
      }
      _showSnackbar(
        'Book Updated',
        '"${updated.title}" was updated.',
        isError: false,
      );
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

  Future<bool> deleteBook(Book book) async {
    final id = book.id;
    if (id == null || isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      await _deleteBookUseCase(id);
      books.removeWhere((item) => item.id == id);
      _showSnackbar(
        'Book Deleted',
        '"${book.title}" was removed.',
        isError: false,
      );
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

  void clearFormError() {
    formErrorMessage.value = null;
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
