import 'package:drift/drift.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/app_database.dart';
import 'package:library_api_app/features/books/data/datasources/local/local_book_sync_helper.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Drift/SQLite implementation of [BookLocalSource].
class DriftBookLocalSource implements BookLocalSource {
  DriftBookLocalSource({AppDatabase? database})
    : _database = database ?? AppDatabase();

  final AppDatabase _database;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    // Trigger schema creation/opening eagerly so failures surface at startup.
    await _database.customSelect('SELECT 1').get();
    _initialized = true;
  }

  @override
  Future<void> dispose() async {
    await _database.close();
    _initialized = false;
  }

  @override
  Future<List<LocalBookRecord>> getVisibleBooks(String ownerId) async {
    final rows =
        await (_database.select(_database.localBooks)..where(
              (tbl) =>
                  tbl.ownerId.equals(ownerId) &
                  tbl.syncStatus.isNotValue(
                    SyncStatus.pendingDelete.storageValue,
                  ),
            ))
            .get();
    final records = rows.map((row) => row.toRecord()).toList()
      ..sort(LocalBookSyncHelper.sortVisibleComparator);
    return records;
  }

  @override
  Future<List<LocalBookRecord>> getAllRecords(String ownerId) async {
    final rows = await (_database.select(
      _database.localBooks,
    )..where((tbl) => tbl.ownerId.equals(ownerId))).get();
    final records = rows.map((row) => row.toRecord()).toList()
      ..sort(LocalBookSyncHelper.sortVisibleComparator);
    return records;
  }

  @override
  Future<LocalBookRecord?> getByLocalId(String ownerId, String localId) async {
    final row =
        await (_database.select(_database.localBooks)..where(
              (tbl) =>
                  tbl.ownerId.equals(ownerId) & tbl.localId.equals(localId),
            ))
            .getSingleOrNull();
    return row?.toRecord();
  }

  @override
  Future<LocalBookRecord?> getByServerId(String ownerId, int serverId) async {
    final row =
        await (_database.select(_database.localBooks)..where(
              (tbl) =>
                  tbl.ownerId.equals(ownerId) & tbl.serverId.equals(serverId),
            ))
            .getSingleOrNull();
    return row?.toRecord();
  }

  @override
  Future<LocalBookRecord> insertBook(LocalBookRecord record) async {
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(record.toCompanion());
    return record;
  }

  @override
  Future<LocalBookRecord> updateBook(LocalBookRecord record) async {
    final existing = await getByLocalId(record.ownerId, record.localId);
    final updated = existing == null
        ? record
        : LocalBookSyncHelper.prepareUpdate(existing, record);
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(updated.toCompanion());
    return updated;
  }

  @override
  Future<LocalBookRecord?> markForDeletion(
    String ownerId,
    String localId,
  ) async {
    final existing = await getByLocalId(ownerId, localId);
    if (existing == null) return null;
    final marked = LocalBookSyncHelper.prepareMarkForDeletion(existing);
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(marked.toCompanion());
    return marked;
  }

  @override
  Future<List<LocalBookRecord>> getPendingRecords(
    String ownerId, {
    SyncStatus? status,
  }) async {
    final rows =
        await (_database.select(_database.localBooks)
              ..where((tbl) {
                final base = tbl.ownerId.equals(ownerId);
                if (status != null) {
                  return base & tbl.syncStatus.equals(status.storageValue);
                }
                return base &
                    tbl.syncStatus.isNotValue(SyncStatus.synced.storageValue);
              })
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.updatedAt)]))
            .get();
    return rows.map((row) => row.toRecord()).toList();
  }

  @override
  Future<LocalBookRecord> markCreateAttempted(
    String ownerId,
    String localId, {
    String? errorMessage,
  }) async {
    final existing = await getByLocalId(ownerId, localId);
    if (existing == null) {
      throw StateError('Local book "$localId" not found for owner "$ownerId".');
    }
    final updated = existing.copyWith(
      createAttempted: true,
      lastSyncError: errorMessage,
    );
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(updated.toCompanion());
    return updated;
  }

  @override
  Future<LocalBookRecord> markSyncError(
    String ownerId,
    String localId,
    String errorMessage,
  ) async {
    final existing = await getByLocalId(ownerId, localId);
    if (existing == null) {
      throw StateError('Local book "$localId" not found for owner "$ownerId".');
    }
    final updated = existing.copyWith(lastSyncError: errorMessage);
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(updated.toCompanion());
    return updated;
  }

  @override
  Future<LocalBookRecord> applySyncSuccess(
    String ownerId,
    String localId, {
    BookModel? serverBook,
  }) async {
    final existing = await getByLocalId(ownerId, localId);
    if (existing == null) {
      throw StateError('Local book "$localId" not found for owner "$ownerId".');
    }
    final updated = LocalBookSyncHelper.prepareSyncSuccess(
      existing,
      serverBook: serverBook,
    );
    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(updated.toCompanion());
    return updated;
  }

  @override
  Future<LocalBookRecord?> rollbackFailedSync(
    String ownerId,
    String localId,
    String errorMessage,
  ) async {
    final existing = await getByLocalId(ownerId, localId);
    if (existing == null) return null;

    final rolledBack = LocalBookSyncHelper.prepareRollback(
      existing,
      errorMessage,
    );
    if (rolledBack == null) {
      await deletePermanently(ownerId, localId);
      return null;
    }

    await _database
        .into(_database.localBooks)
        .insertOnConflictUpdate(rolledBack.toCompanion());
    return rolledBack;
  }

  @override
  Future<void> mergeRemoteBooks(
    String ownerId,
    List<BookModel> remoteBooks,
  ) async {
    await _database.transaction(() async {
      final localRecords = await getAllRecords(ownerId);
      final plan = LocalBookSyncHelper.computeMergePlan(
        ownerId: ownerId,
        localRecords: localRecords,
        remoteBooks: remoteBooks,
      );

      for (final localId in plan.toDeleteLocalIds) {
        await (_database.delete(_database.localBooks)..where(
              (tbl) =>
                  tbl.ownerId.equals(ownerId) & tbl.localId.equals(localId),
            ))
            .go();
      }

      if (plan.toUpsert.isNotEmpty) {
        await _database.batch((batch) {
          batch.insertAllOnConflictUpdate(
            _database.localBooks,
            plan.toUpsert.map((r) => r.toCompanion()).toList(),
          );
        });
      }
    });
  }

  @override
  Future<void> deletePermanently(String ownerId, String localId) async {
    await (_database.delete(_database.localBooks)..where(
          (tbl) => tbl.ownerId.equals(ownerId) & tbl.localId.equals(localId),
        ))
        .go();
  }

  @override
  Future<SyncStats> getSyncStats(String ownerId) async {
    final records = await getAllRecords(ownerId);
    return LocalBookSyncHelper.computeStats(records);
  }
}
