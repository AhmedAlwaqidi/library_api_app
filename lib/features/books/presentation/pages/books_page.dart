// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:library_api_app/app/routes/app_routes.dart';
import 'package:library_api_app/core/widgets/empty_widget.dart';
import 'package:library_api_app/core/widgets/error_widget.dart';
import 'package:library_api_app/core/widgets/loading_widget.dart';
import 'package:library_api_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/presentation/controllers/books_controller.dart';
import 'package:library_api_app/features/books/presentation/widgets/book_card.dart';
import 'package:library_api_app/features/books/presentation/widgets/delete_book_dialog.dart';
import 'package:library_api_app/features/books/presentation/widgets/pending_queue_sheet.dart';
import 'package:library_api_app/features/books/presentation/widgets/sync_stats_bar.dart';

class BooksPage extends StatelessWidget {
  const BooksPage({super.key});

  BooksController get _booksController => Get.find<BooksController>();
  AuthController get _authController => Get.find<AuthController>();

  Future<void> _confirmLogout(BuildContext context) async {
    final pendingCount = _booksController.syncStats.value.pendingTotal;
    final message = pendingCount > 0
        ? 'You have $pendingCount unsynchronized change(s). Signing out will '
              'keep them safely on this device for when you sign back in.'
        : 'Do you want to sign out of your account?';

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authController.logout();
    }
  }

  Future<void> _handleDelete(BuildContext context, Book book) async {
    final action = await showDeleteBookDialog(context, book);
    if (action == DeleteBookAction.cancel) return;
    if (action == DeleteBookAction.removeLocalOnly) {
      await _booksController.removeBookLocally(book);
    } else {
      await _booksController.deleteBookPermanently(book);
    }
  }

  void _openCreate() {
    _booksController.clearFormError();
    Get.toNamed(AppRoutes.bookCreate);
  }

  void _openEdit(Book book) {
    _booksController.clearFormError();
    Get.toNamed(AppRoutes.bookEdit, arguments: book);
  }

  void _openDetail(Book book) {
    Get.toNamed(AppRoutes.bookDetail, arguments: book);
  }

  void _openPendingQueue(BuildContext context) {
    showPendingQueueSheet(
      context: context,
      allLocalBooks: _booksController.allLocalBooks.toList(),
      onSyncPressed: () => _booksController.syncNow(showFeedback: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Library Books'),
            Obx(() {
              final username = _authController.currentUser.value?.username;
              if (username == null || username.isEmpty) {
                return const SizedBox.shrink();
              }
              return Text(
                'Signed in as $username',
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              );
            }),
          ],
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Sync now',
              onPressed: _booksController.isSyncing.value
                  ? null
                  : () => _booksController.syncNow(showFeedback: true),
              icon: _booksController.isSyncing.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            ),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () =>
                Get.changeThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Book'),
      ),
      body: SafeArea(
        child: Obx(() {
          if (_booksController.isLoading.value &&
              _booksController.books.isEmpty) {
            return const LoadingWidget(message: 'Loading library books...');
          }

          final error = _booksController.errorMessage.value;
          if (error != null && _booksController.books.isEmpty) {
            return AppErrorWidget(
              message: error,
              onRetry: _booksController.loadBooks,
            );
          }

          final syncError = _booksController.syncErrorMessage.value;
          final filtered = _booksController.filteredBooks;

          return Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: SyncStatsBar(
                  stats: _booksController.syncStats.value,
                  isSyncing: _booksController.isSyncing.value,
                  onSyncPressed: () =>
                      _booksController.syncNow(showFeedback: true),
                  onViewPendingPressed: () => _openPendingQueue(context),
                ),
              ),
              if (syncError != null && syncError.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Material(
                      color: theme.colorScheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: theme.colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                syncError,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _booksController.syncNow(showFeedback: true),
                              child: const Text('Retry'),
                            ),
                            IconButton(
                              tooltip: 'Dismiss',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: _booksController.dismissSyncError,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_booksController.books.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: TextField(
                      onChanged: (value) =>
                          _booksController.searchQuery.value = value,
                      decoration: const InputDecoration(
                        hintText: 'Search by title, author, or year...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _booksController.refreshBooks,
                  child: _booksController.books.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.52,
                              child: AppEmptyWidget(
                                title: 'No Books Yet',
                                subtitle: 'Add your first book to start building your library.',
                                actionLabel: 'Add Book',
                                onAction: _openCreate,
                              ),
                            ),
                          ],
                        )
                      : filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 80),
                            AppEmptyWidget(
                              title: 'No Matching Books',
                              subtitle: 'Try a different search term.',
                              icon: Icons.search_off_rounded,
                            ),
                          ],
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 720;
                            if (isWide) {
                              return GridView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  96,
                                ),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 460,
                                      mainAxisExtent: 176,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                    ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final book = filtered[index];
                                  return BookCard(
                                    book: book,
                                    onTap: () => _openDetail(book),
                                    onEdit: () => _openEdit(book),
                                    onDelete: () =>
                                        _handleDelete(context, book),
                                  );
                                },
                              );
                            }

                            return ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final book = filtered[index];
                                return BookCard(
                                  book: book,
                                  onTap: () => _openDetail(book),
                                  onEdit: () => _openEdit(book),
                                  onDelete: () => _handleDelete(context, book),
                                );
                              },
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
