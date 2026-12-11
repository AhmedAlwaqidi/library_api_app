// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';

/// Compact synchronization statistics summary bar with manual Sync action
/// and optional access to the pending-operations queue.
class SyncStatsBar extends StatelessWidget {
  const SyncStatsBar({
    super.key,
    required this.stats,
    required this.isSyncing,
    required this.onSyncPressed,
    required this.onViewPendingPressed,
  });

  final SyncStats stats;
  final bool isSyncing;
  final VoidCallback onSyncPressed;
  final VoidCallback onViewPendingPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _StatPill(
                        label: 'Total',
                        count: stats.total,
                        color: theme.colorScheme.primary,
                      ),
                      _StatPill(
                        label: 'Synced',
                        count: stats.synced,
                        color: isDark
                            ? const Color(0xFF81C784)
                            : const Color(0xFF2E7D32),
                      ),
                      _StatPill(
                        label: 'Creates',
                        count: stats.pendingCreate,
                        color: isDark
                            ? const Color(0xFFFFD54F)
                            : const Color(0xFF9A5B00),
                      ),
                      _StatPill(
                        label: 'Updates',
                        count: stats.pendingUpdate,
                        color: isDark
                            ? const Color(0xFFFFD54F)
                            : const Color(0xFF9A5B00),
                      ),
                      _StatPill(
                        label: 'Deletes',
                        count: stats.pendingDelete,
                        color: isDark
                            ? const Color(0xFF90CAF9)
                            : const Color(0xFF1565C0),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: isSyncing ? null : onSyncPressed,
                      icon: isSyncing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded, size: 17),
                      label: Text(isSyncing ? 'Syncing' : 'Sync'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    if (stats.pendingTotal > 0) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: onViewPendingPressed,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Pending (${stats.pendingTotal})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
