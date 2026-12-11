// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/widgets/app_button.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:library_api_app/features/books/presentation/widgets/delete_book_dialog.dart';
import 'package:library_api_app/features/books/presentation/widgets/sync_status_badge.dart';

/// Displays detailed metadata for a selected [Book] with refresh, edit, and dual-delete actions.
class BookDetailPage extends StatefulWidget {
  const BookDetailPage({super.key});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  Book? _book;
  bool _isRefreshing = false;

  BooksController get _booksController => Get.find<BooksController>();

  @override
  void initState() {
    super.initState();
    _book = Get.arguments is Book ? Get.arguments as Book : null;
    if (_book?.id != null) {
      _refreshFromApi();
    }
  }

  Future<void> _refreshFromApi() async {
    final id = _book?.id;
    if (id == null) return;
    setState(() => _isRefreshing = true);
    final updated = await _booksController.fetchBookById(id);
    if (mounted) {
      setState(() {
        if (updated != null) {
          _book = updated;
        }
        _isRefreshing = false;
      });
    }
  }

  Future<void> _editBook(Book book) async {
    _booksController.clearFormError();
    final updated = await Get.toNamed(AppRoutes.bookEdit, arguments: book);
    if (updated == true) {
      final local = _booksController.books.firstWhereOrNull((b) {
        if (book.localId != null && b.localId != null) {
          return b.localId == book.localId;
        }
        return book.id != null && b.id == book.id;
      });
      if (mounted && local != null) {
        setState(() => _book = local);
      }
    }
  }

  Future<void> _deleteBook(Book book) async {
    final action = await showDeleteBookDialog(context, book);
    if (action == DeleteBookAction.cancel) return;

    final bool removed;
    if (action == DeleteBookAction.removeLocalOnly) {
      removed = await _booksController.removeBookLocally(book);
    } else {
      removed = await _booksController.deleteBookPermanently(book);
    }

    if (removed && mounted) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (book == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Details')),
        body: const Center(child: Text('No book selected.')),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Details'),
        actions: [
          if (book.id != null)
            IconButton(
              tooltip: 'Refresh from server',
              onPressed: _isRefreshing ? null : _refreshFromApi,
              icon: _isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                            child: Icon(
                              Icons.menu_book_rounded,
                              size: 28,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  book.title,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 6),
                                SyncStatusBadge(status: book.syncStatus),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (book.lastSyncError != null &&
                          book.lastSyncError!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.error.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Last sync note: ${book.lastSyncError}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      _DetailRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Author',
                        value: book.author,
                      ),
                      const Divider(height: 24),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Publication Year',
                        value: '${book.publicationYear}',
                      ),
                      if (book.id != null) ...[
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.tag_rounded,
                          label: 'Server Book ID',
                          value: '${book.id}',
                        ),
                      ],
                      if (book.localId != null) ...[
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.storage_rounded,
                          label: 'Local Record ID',
                          value: book.localId!,
                        ),
                      ],
                      const SizedBox(height: 28),
                      AppButton(
                        label: 'Edit Book',
                        icon: Icons.edit_outlined,
                        onPressed: () => _editBook(book),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Delete Book',
                        icon: Icons.delete_outline_rounded,
                        isOutlined: true,
                        onPressed: () => _deleteBook(book),
                      ),
                    ],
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 2),
              Text(value, style: theme.textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}
