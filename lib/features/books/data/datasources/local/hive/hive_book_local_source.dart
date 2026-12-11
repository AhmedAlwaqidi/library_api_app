import 'package:hive_flutter/hive_flutter.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/hive/hive_book_record.dart';
import 'package:library_api_app/features/books/data/datasources/local/local_book_sync_helper.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_stats.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Hive implementation of [BookLocalSource].
class HiveBookLocalSource implements BookLocalSource {
  HiveBookLocalSource({
    this._box,
    this.boxName = defaultBoxName,
    this.storageDirectory,
  });

  static const String defaultBoxName = 'local_books_box';

  final String boxName;
  final String? storageDirectory;
  Box<HiveBookRecord>? _box;

  Box<HiveBookRecord> get _openedBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('HiveBookLocalSource has not been initialized.');
    }
    return box;
  }

  static void ensureAdapterRegistered() {
    if (!Hive.isAdapterRegistered(HiveBookRecordAdapter.adapterTypeId)) {
      Hive.registerAdapter<HiveBookRecord>(HiveBookRecordAdapter());
    }
  }

  @override
  Future<void> init() async {
    if (_box != null && _box!.isOpen) return;

    if (storageDirectory != null) {
      Hive.init(storageDirectory);
    } else {
      await Hive.initFlutter();
    }

    ensureAdapterRegistered();
    _box = Hive.isBoxOpen(boxName)
        ? Hive.box<HiveBookRecord>(boxName)
        : await Hive.openBox<HiveBookRecord>(boxName);
  }

  @override
  Future<void> dispose() async {
    final box = _box;
    if (box != null && box.isOpen) {
      await box.close();
    }
    _box = null;
  }

  String _storageKey(String ownerId, String localId) => '$ownerId::$localId';

  Iterable<LocalBookRecord> _ownerRecords(String ownerId) {
    return _openedBox.values
        .where((item) => item.ownerId == ownerId)
        .map((item) => item.toRecord());
  }

  @override
  Future<List<LocalBookRecord>> getVisibleBooks(String ownerId) async {
    final records =
        _ownerRecords(ownerId)
            .where((r) => r.syncStatus != SyncStatus.pendingDelete)
            .toList()
          ..sort(LocalBookSyncHelper.sortVisibleComparator);
    return records;
  }

  @override
  Future<List<LocalBookRecord>> getAllRecords(String ownerId) async {
    final records = _ownerRecords(ownerId).toList()
      ..sort(LocalBookSyncHelper.sortVisibleComparator);
    return records;
  }

  @override
  Future<LocalBookRecord?> getByLocalId(String ownerId, String localId) async {
    final direct = _openedBox.get(_storageKey(ownerId, localId));
    if (direct != null) return direct.toRecord();

    for (final item in _openedBox.values) {
      if (item.ownerId == ownerId && item.localId == localId) {
        return item.toRecord();
      }
    }
    return null;
  }

  @override
  Future<LocalBookRecord?> getByServerId(String ownerId, int serverId) async {
    for (final item in _openedBox.values) {
      if (item.ownerId == ownerId && item.serverId == serverId) {
        return item.toRecord();
      }
    }
    return null;
  }

  @override
  Future<LocalBookRecord> insertBook(LocalBookRecord record) async {
    await _openedBox.put(
      _storageKey(record.ownerId, record.localId),
      HiveBookRecord.fromRecord(record),
    );
    return record;
  }

  @override
  Future<LocalBookRecord> updateBook(LocalBookRecord record) async {
    final existing = await getByLocalId(record.ownerId, record.localId);
    final updated = existing == null
        ? record
        : LocalBookSyncHelper.prepareUpdate(existing, record);
    await _openedBox.put(
      _storageKey(updated.ownerId, updated.localId),
      HiveBookRecord.fromRecord(updated),
    );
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
    await _openedBox.put(
      _storageKey(ownerId, localId),
      HiveBookRecord.fromRecord(marked),
    );
    return marked;
  }

  @override
  Future<List<LocalBookRecord>> getPendingRecords(
    String ownerId, {
    SyncStatus? status,
  }) async {
    final list = _ownerRecords(ownerId).where((record) {
      if (status != null) return record.syncStatus == status;
      return record.syncStatus.isPending;
    }).toList()..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    return list;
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
    await _openedBox.put(
      _storageKey(ownerId, localId),
      HiveBookRecord.fromRecord(updated),
    );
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
    await _openedBox.put(
      _storageKey(ownerId, localId),
      HiveBookRecord.fromRecord(updated),
    );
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
    await _openedBox.put(
      _storageKey(ownerId, localId),
      HiveBookRecord.fromRecord(updated),
    );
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

    await _openedBox.put(
      _storageKey(ownerId, localId),
      HiveBookRecord.fromRecord(rolledBack),
    );
    return rolledBack;
  }

  @override
  Future<void> mergeRemoteBooks(
    String ownerId,
    List<BookModel> remoteBooks,
  ) async {
    final localRecords = await getAllRecords(ownerId);
    final plan = LocalBookSyncHelper.computeMergePlan(
      ownerId: ownerId,
      localRecords: localRecords,
      remoteBooks: remoteBooks,
    );

    if (plan.toDeleteLocalIds.isNotEmpty) {
      final keysToDelete = plan.toDeleteLocalIds
          .map((id) => _storageKey(ownerId, id))
          .toList();
      await _openedBox.deleteAll(keysToDelete);
    }

    if (plan.toUpsert.isNotEmpty) {
      final entries = <String, HiveBookRecord>{
        for (final record in plan.toUpsert)
          _storageKey(record.ownerId, record.localId):
              HiveBookRecord.fromRecord(record),
      };
      await _openedBox.putAll(entries);
    }
  }

  @override
  Future<void> deletePermanently(String ownerId, String localId) async {
    await _openedBox.delete(_storageKey(ownerId, localId));
  }

  @override
  Future<SyncStats> getSyncStats(String ownerId) async {
    return LocalBookSyncHelper.computeStats(_ownerRecords(ownerId));
  }
}
