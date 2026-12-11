import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Deterministic state transitions, rollback, merge, and statistics helpers
/// shared between Drift and Hive [BookLocalSource] implementations.
abstract final class LocalBookSyncHelper {
  static LocalBookRecord prepareUpdate(
    LocalBookRecord existing,
    LocalBookRecord incoming,
  ) {
    final bool keepPendingCreate =
        existing.syncStatus == SyncStatus.pendingCreate;
    final bool hasRollback = existing.rollbackTitle != null;

    final String? rollbackTitle;
    final String? rollbackAuthor;
    final int? rollbackYear;
    final SyncStatus? rollbackStatus;

    if (keepPendingCreate) {
      rollbackTitle = null;
      rollbackAuthor = null;
      rollbackYear = null;
      rollbackStatus = null;
    } else if (existing.syncStatus == SyncStatus.synced || !hasRollback) {
      rollbackTitle = existing.title;
      rollbackAuthor = existing.author;
      rollbackYear = existing.publicationYear;
      rollbackStatus = existing.syncStatus == SyncStatus.synced
          ? SyncStatus.synced
          : (existing.rollbackSyncStatus ?? SyncStatus.synced);
    } else {
      rollbackTitle = existing.rollbackTitle;
      rollbackAuthor = existing.rollbackAuthor;
      rollbackYear = existing.rollbackPublicationYear;
      rollbackStatus = existing.rollbackSyncStatus;
    }

    return existing.copyWith(
      serverId: incoming.serverId ?? existing.serverId,
      title: incoming.title.trim(),
      author: incoming.author.trim(),
      publicationYear: incoming.publicationYear,
      syncStatus: keepPendingCreate
          ? SyncStatus.pendingCreate
          : SyncStatus.pendingUpdate,
      updatedAt: incoming.updatedAt,
      clearLastSyncError: true,
      rollbackTitle: rollbackTitle,
      rollbackAuthor: rollbackAuthor,
      rollbackPublicationYear: rollbackYear,
      rollbackSyncStatus: rollbackStatus,
    );
  }

  static LocalBookRecord prepareMarkForDeletion(LocalBookRecord existing) {
    final bool hasRollback = existing.rollbackTitle != null;
    return existing.copyWith(
      syncStatus: SyncStatus.pendingDelete,
      updatedAt: DateTime.now().toUtc(),
      clearLastSyncError: true,
      rollbackTitle: hasRollback ? existing.rollbackTitle : existing.title,
      rollbackAuthor: hasRollback ? existing.rollbackAuthor : existing.author,
      rollbackPublicationYear: hasRollback
          ? existing.rollbackPublicationYear
          : existing.publicationYear,
      rollbackSyncStatus: hasRollback
          ? existing.rollbackSyncStatus
          : existing.syncStatus,
    );
  }

  static LocalBookRecord prepareSyncSuccess(
    LocalBookRecord existing, {
    BookModel? serverBook,
  }) {
    return existing.copyWith(
      serverId: serverBook?.id ?? existing.serverId,
      title: serverBook?.title.trim() ?? existing.title,
      author: serverBook?.author.trim() ?? existing.author,
      publicationYear: serverBook?.publicationYear ?? existing.publicationYear,
      syncStatus: SyncStatus.synced,
      updatedAt: DateTime.now().toUtc(),
      createAttempted: false,
      clearLastSyncError: true,
      clearRollback: true,
    );
  }

  /// Returns `null` if a `pendingCreate` record should be removed on 4xx.
  static LocalBookRecord? prepareRollback(
    LocalBookRecord existing,
    String errorMessage,
  ) {
    if (existing.syncStatus == SyncStatus.pendingCreate) {
      return null;
    }

    final restoredTitle = existing.rollbackTitle ?? existing.title;
    final restoredAuthor = existing.rollbackAuthor ?? existing.author;
    final restoredYear =
        existing.rollbackPublicationYear ?? existing.publicationYear;
    final restoredStatus = existing.rollbackSyncStatus ?? SyncStatus.synced;

    return existing.copyWith(
      title: restoredTitle,
      author: restoredAuthor,
      publicationYear: restoredYear,
      syncStatus: restoredStatus,
      updatedAt: DateTime.now().toUtc(),
      lastSyncError: errorMessage,
      clearRollback: true,
    );
  }

  static ({List<LocalBookRecord> toUpsert, List<String> toDeleteLocalIds})
  computeMergePlan({
    required String ownerId,
    required List<LocalBookRecord> localRecords,
    required List<BookModel> remoteBooks,
  }) {
    final now = DateTime.now().toUtc();
    final byServerId = <int, LocalBookRecord>{};
    for (final record in localRecords) {
      if (record.serverId != null) {
        byServerId[record.serverId!] = record;
      }
    }

    final remoteIds = <int>{};
    final toUpsert = <LocalBookRecord>[];

    for (final remote in remoteBooks) {
      final serverId = remote.id;
      if (serverId == null) continue;
      remoteIds.add(serverId);

      final existing = byServerId[serverId];
      if (existing == null) {
        toUpsert.add(
          LocalBookRecord(
            localId: 'srv_${ownerId}_$serverId',
            ownerId: ownerId,
            serverId: serverId,
            title: remote.title.trim(),
            author: remote.author.trim(),
            publicationYear: remote.publicationYear,
            syncStatus: SyncStatus.synced,
            updatedAt: now,
          ),
        );
        continue;
      }

      if (existing.syncStatus == SyncStatus.synced) {
        toUpsert.add(
          existing.copyWith(
            title: remote.title.trim(),
            author: remote.author.trim(),
            publicationYear: remote.publicationYear,
            syncStatus: SyncStatus.synced,
            updatedAt: now,
            clearLastSyncError: true,
            clearRollback: true,
          ),
        );
      } else if (existing.syncStatus == SyncStatus.pendingUpdate) {
        // Preserve unsynchronized local edits, while keeping the rollback
        // snapshot aligned with the latest confirmed server state.
        toUpsert.add(
          existing.copyWith(
            rollbackTitle: remote.title.trim(),
            rollbackAuthor: remote.author.trim(),
            rollbackPublicationYear: remote.publicationYear,
            rollbackSyncStatus: SyncStatus.synced,
          ),
        );
      }
      // pendingDelete is preserved until its remote delete confirms or server
      // no longer has the record (handled below).
    }

    final toDeleteLocalIds = <String>[];
    for (final local in localRecords) {
      final serverId = local.serverId;
      if (serverId == null) continue;
      if (!remoteIds.contains(serverId) &&
          (local.syncStatus == SyncStatus.synced ||
              local.syncStatus == SyncStatus.pendingDelete)) {
        toDeleteLocalIds.add(local.localId);
      }
    }

    return (toUpsert: toUpsert, toDeleteLocalIds: toDeleteLocalIds);
  }

  static SyncStats computeStats(Iterable<LocalBookRecord> records) {
    int total = 0;
    int synced = 0;
    int pendingCreate = 0;
    int pendingUpdate = 0;
    int pendingDelete = 0;

    for (final record in records) {
      total++;
      switch (record.syncStatus) {
        case SyncStatus.synced:
          synced++;
        case SyncStatus.pendingCreate:
          pendingCreate++;
        case SyncStatus.pendingUpdate:
          pendingUpdate++;
        case SyncStatus.pendingDelete:
          pendingDelete++;
      }
    }

    return SyncStats(
      total: total,
      synced: synced,
      pendingCreate: pendingCreate,
      pendingUpdate: pendingUpdate,
      pendingDelete: pendingDelete,
    );
  }

  static int sortVisibleComparator(LocalBookRecord a, LocalBookRecord b) {
    if (a.syncStatus.isPending != b.syncStatus.isPending) {
      return a.syncStatus.isPending ? -1 : 1;
    }
    final byDate = b.updatedAt.compareTo(a.updatedAt);
    if (byDate != 0) return byDate;
    return (b.serverId ?? 0).compareTo(a.serverId ?? 0);
  }
}
