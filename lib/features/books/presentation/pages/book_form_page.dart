// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:library_api_app/features/books/presentation/widgets/book_form.dart';

/// Screen for creating a new [Book] or editing an existing one.
class BookFormPage extends StatelessWidget {
  const BookFormPage({super.key});

  BooksController get _booksController => Get.find<BooksController>();

  @override
  Widget build(BuildContext context) {
    final Book? existingBook = Get.arguments is Book
        ? Get.arguments as Book
        : null;
    final isEdit = existingBook != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Book' : 'Add Book')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Obx(
                    () => BookForm(
                      initialTitle: existingBook?.title ?? '',
                      initialAuthor: existingBook?.author ?? '',
                      initialYear: existingBook?.publicationYear,
                      submitLabel: isEdit ? 'Save Changes' : 'Create Book',
                      isSubmitting: _booksController.isSubmitting.value,
                      errorMessage: _booksController.formErrorMessage.value,
                      onCancel: () => Get.back(),
                      onSubmit:
                          ({
                            required String title,
                            required String author,
                            required int publicationYear,
                          }) async {
                            final bool success;
                            if (isEdit) {
                              success = await _booksController.updateBook(
                                id: existingBook.id,
                                localId: existingBook.localId,
                                title: title,
                                author: author,
                                publicationYear: publicationYear,
                              );
                            } else {
                              success = await _booksController.createBook(
                                title: title,
                                author: author,
                                publicationYear: publicationYear,
                              );
                            }

                            if (success) {
                              Get.back(result: true);
                            }
                          },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
