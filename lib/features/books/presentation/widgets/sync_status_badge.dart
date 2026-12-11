// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Accessible sync-status chip combining color, icon, and text label.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final _BadgeVisual visual = _visualFor(status, isDark);

    return Semantics(
      label: 'Sync status: ${visual.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: visual.foreground.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(visual.icon, size: 13, color: visual.foreground),
            const SizedBox(width: 5),
            Text(
              visual.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: visual.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _BadgeVisual _visualFor(SyncStatus status, bool isDark) {
    switch (status) {
      case SyncStatus.synced:
        return _BadgeVisual(
          label: 'Synced',
          icon: Icons.cloud_done_outlined,
          foreground: isDark
              ? const Color(0xFF81C784)
              : const Color(0xFF1B5E20),
          background: isDark
              ? const Color(0xFF1B3B22)
              : const Color(0xFFE8F5E9),
        );
      case SyncStatus.pendingCreate:
        return _BadgeVisual(
          label: 'Pending Create',
          icon: Icons.cloud_upload_outlined,
          foreground: isDark
              ? const Color(0xFFFFD54F)
              : const Color(0xFF8D5600),
          background: isDark
              ? const Color(0xFF3E2B09)
              : const Color(0xFFFFF8E1),
        );
      case SyncStatus.pendingUpdate:
        return _BadgeVisual(
          label: 'Pending Update',
          icon: Icons.sync_rounded,
          foreground: isDark
              ? const Color(0xFFFFD54F)
              : const Color(0xFF8D5600),
          background: isDark
              ? const Color(0xFF3E2B09)
              : const Color(0xFFFFF8E1),
        );
      case SyncStatus.pendingDelete:
        return _BadgeVisual(
          label: 'Pending Delete',
          icon: Icons.delete_sweep_outlined,
          foreground: isDark
              ? const Color(0xFF90CAF9)
              : const Color(0xFF0D47A1),
          background: isDark
              ? const Color(0xFF132F4C)
              : const Color(0xFFE3F2FD),
        );
    }
  }
}

class _BadgeVisual {
  const _BadgeVisual({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
}
