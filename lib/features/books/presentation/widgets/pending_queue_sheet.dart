// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';
import 'package:library_api_app/features/books/presentation/widgets/sync_status_badge.dart';

/// Displays all queued pending operations (`pendingCreate`, `pendingUpdate`,
/// and hidden `pendingDelete` records) so users can inspect sync status and errors.
Future<void> showPendingQueueSheet({
  required BuildContext context,
  required List<Book> allLocalBooks,
  required VoidCallback onSyncPressed,
}) {
  final pending = allLocalBooks
      .where((book) => book.syncStatus != SyncStatus.synced)
      .toList();

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pending Sync Queue (${pending.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      onSyncPressed();
                    },
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync Now'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (pending.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('All local records are synchronized.'),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.5,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: pending.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final book = pending[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      book.title,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  SyncStatusBadge(status: book.syncStatus),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${book.author} • ${book.publicationYear}',
                                style: theme.textTheme.bodySmall,
                              ),
                              if (book.lastSyncError != null &&
                                  book.lastSyncError!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  book.lastSyncError!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
