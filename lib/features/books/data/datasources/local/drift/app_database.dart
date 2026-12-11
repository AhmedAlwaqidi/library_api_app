import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

part 'app_database.g.dart';

/// Drift table persisting books, user scoping, sync status, and rollback state.
@TableIndex(name: 'idx_local_books_owner', columns: {#ownerId})
@TableIndex(
  name: 'idx_local_books_owner_status',
  columns: {#ownerId, #syncStatus},
)
@TableIndex(
  name: 'idx_local_books_owner_server',
  columns: {#ownerId, #serverId},
  unique: true,
)
class LocalBooks extends Table {
  TextColumn get localId => text()();
  TextColumn get ownerId => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get title => text().withLength(min: 1, max: 150)();
  TextColumn get author => text().withLength(min: 1, max: 100)();
  IntColumn get publicationYear => integer()();
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get lastSyncError => text().nullable()();
  BoolColumn get createAttempted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get rollbackTitle => text().nullable()();
  TextColumn get rollbackAuthor => text().nullable()();
  IntColumn get rollbackPublicationYear => integer().nullable()();
  TextColumn get rollbackSyncStatus => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

/// Application SQLite database powered by Drift.
@DriftDatabase(tables: [LocalBooks])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Versioned migration hook for future schema increments.
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'library_books_db');
  }
}

/// Mapping helpers between Drift rows and storage-agnostic [LocalBookRecord].
extension LocalBookRowMapper on LocalBook {
  LocalBookRecord toRecord() {
    return LocalBookRecord(
      localId: localId,
      ownerId: ownerId,
      serverId: serverId,
      title: title,
      author: author,
      publicationYear: publicationYear,
      syncStatus: SyncStatus.fromStorageValue(syncStatus),
      updatedAt: updatedAt.toUtc(),
      lastSyncError: lastSyncError,
      createAttempted: createAttempted,
      rollbackTitle: rollbackTitle,
      rollbackAuthor: rollbackAuthor,
      rollbackPublicationYear: rollbackPublicationYear,
      rollbackSyncStatus: rollbackSyncStatus != null
          ? SyncStatus.fromStorageValue(rollbackSyncStatus)
          : null,
    );
  }
}

extension LocalBookCompanionMapper on LocalBookRecord {
  LocalBooksCompanion toCompanion() {
    return LocalBooksCompanion(
      localId: Value(localId),
      ownerId: Value(ownerId),
      serverId: Value(serverId),
      title: Value(title),
      author: Value(author),
      publicationYear: Value(publicationYear),
      syncStatus: Value(syncStatus.storageValue),
      updatedAt: Value(updatedAt.toUtc()),
      lastSyncError: Value(lastSyncError),
      createAttempted: Value(createAttempted),
      rollbackTitle: Value(rollbackTitle),
      rollbackAuthor: Value(rollbackAuthor),
      rollbackPublicationYear: Value(rollbackPublicationYear),
      rollbackSyncStatus: Value(rollbackSyncStatus?.storageValue),
    );
  }
}
