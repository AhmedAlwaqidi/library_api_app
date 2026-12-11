// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// User selection from the Week 7 dual-delete confirmation dialog.
enum DeleteBookAction { cancel, removeLocalOnly, deletePermanently }

/// Prompts the user to choose between removing only the local copy or
/// permanently deleting the book from both local storage and the server.
Future<DeleteBookAction> showDeleteBookDialog(
  BuildContext context,
  Book book,
) async {
  final isUnsyncedCreate =
      book.syncStatus == SyncStatus.pendingCreate && book.id == null;

  final result = await showDialog<DeleteBookAction>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        title: const Text('Delete Book'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose how to remove "${book.title}" by ${book.author}:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            _ChoiceExplanation(
              icon: Icons.phone_android_rounded,
              title: 'Remove from this device only',
              description:
                  'Deletes only the local copy on this device. The server copy '
                  'remains and may return after a future sync.',
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 10),
            _ChoiceExplanation(
              icon: Icons.delete_forever_rounded,
              title: 'Delete permanently',
              description: isUnsyncedCreate
                  ? 'This book has not been uploaded to the server yet and will '
                        'be removed immediately.'
                  : 'Hides the book immediately, marks it Pending Delete, and '
                        'deletes it from the server during synchronization.',
              color: theme.colorScheme.error,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(DeleteBookAction.cancel),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(dialogContext)
                    .pop(DeleteBookAction.removeLocalOnly),
            child: const Text('Remove from this device'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () =>
                Navigator.of(dialogContext)
                    .pop(DeleteBookAction.deletePermanently),
            child: const Text('Delete permanently'),
          ),
        ],
      );
    },
  );
  return result ?? DeleteBookAction.cancel;
}

class _ChoiceExplanation extends StatelessWidget {
  const _ChoiceExplanation({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(description, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
