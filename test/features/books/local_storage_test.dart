import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:library_api_app/features/books/data/datasources/book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/app_database.dart';
import 'package:library_api_app/features/books/data/datasources/local/drift/drift_book_local_source.dart';
import 'package:library_api_app/features/books/data/datasources/local/hive/hive_book_local_source.dart';
import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

typedef _SourceFactory = Future<BookLocalSource> Function(Directory tempDir);

void _runLocalSourceContractSuite({
  required String engineName,
  required _SourceFactory createSource,
  required _SourceFactory reopenSource,
}) {
  group('$engineName BookLocalSource Contract', () {
    late Directory tempDir;
    late BookLocalSource source;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('lib_local_test_');
      source = await createSource(tempDir);
    });

    tearDown(() async {
      await source.dispose();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('inserts, fetches visible books, and scopes by ownerId', () async {
      final now = DateTime.now().toUtc();
      await source.insertBook(
        LocalBookRecord(
          localId: 'loc-1',
          ownerId: 'alice',
          serverId: null,
          title: 'Clean Code',
          author: 'Robert Martin',
          publicationYear: 2008,
          syncStatus: SyncStatus.pendingCreate,
          updatedAt: now,
        ),
      );
      await source.insertBook(
        LocalBookRecord(
          localId: 'loc-2',
          ownerId: 'bob',
          serverId: 50,
          title: 'Secret Bob Book',
          author: 'Bob',
          publicationYear: 2020,
          syncStatus: SyncStatus.synced,
          updatedAt: now,
        ),
      );

      final aliceBooks = await source.getVisibleBooks('alice');
      expect(aliceBooks, hasLength(1));
      expect(aliceBooks.first.title, 'Clean Code');
      expect(aliceBooks.first.syncStatus, SyncStatus.pendingCreate);

      final bobBooks = await source.getVisibleBooks('bob');
      expect(bobBooks, hasLength(1));
      expect(bobBooks.first.serverId, 50);

      expect(await source.getByLocalId('alice', 'loc-2'), isNull);
      expect(await source.getByServerId('bob', 50), isNotNull);
    });

    test('updates synced record to pendingUpdate with rollback snapshot and preserves pendingCreate', () async {
      final now = DateTime.now().toUtc();
      await source.insertBook(
        LocalBookRecord(
          localId: 'srv-1',
          ownerId: 'alice',
          serverId: 10,
          title: 'Original Title',
          author: 'Original Author',
          publicationYear: 2010,
          syncStatus: SyncStatus.synced,
          updatedAt: now,
        ),
      );
      await source.insertBook(
        LocalBookRecord(
          localId: 'loc-new',
          ownerId: 'alice',
          serverId: null,
          title: 'Offline Draft',
          author: 'Alice',
          publicationYear: 2025,
          syncStatus: SyncStatus.pendingCreate,
          updatedAt: now,
        ),
      );

      final updatedSynced = await source.updateBook(
        LocalBookRecord(
          localId: 'srv-1',
          ownerId: 'alice',
          serverId: 10,
          title: 'Edited Title',
          author: 'Edited Author',
          publicationYear: 2015,
          syncStatus: SyncStatus.pendingUpdate,
          updatedAt: now.add(const Duration(seconds: 1)),
        ),
      );
      expect(updatedSynced.syncStatus, SyncStatus.pendingUpdate);
      expect(updatedSynced.rollbackTitle, 'Original Title');
      expect(updatedSynced.rollbackAuthor, 'Original Author');
      expect(updatedSynced.rollbackPublicationYear, 2010);

      final updatedCreate = await source.updateBook(
        LocalBookRecord(
          localId: 'loc-new',
          ownerId: 'alice',
          serverId: null,
          title: 'Offline Draft v2',
          author: 'Alice',
          publicationYear: 2026,
          syncStatus: SyncStatus.pendingUpdate,
          updatedAt: now.add(const Duration(seconds: 2)),
        ),
      );
      expect(updatedCreate.syncStatus, SyncStatus.pendingCreate);

      final rolledBack = await source.rollbackFailedSync(
        'alice',
        'srv-1',
        '400 Bad Request',
      );
      expect(rolledBack?.title, 'Original Title');
      expect(rolledBack?.syncStatus, SyncStatus.synced);
      expect(rolledBack?.lastSyncError, '400 Bad Request');
    });

    test(
      'handles pendingDelete, local-only removal, pending queries, and stats',
      () async {
        final now = DateTime.now().toUtc();
        await source.insertBook(
          LocalBookRecord(
            localId: 's1',
            ownerId: 'alice',
            serverId: 1,
            title: 'Synced Book',
            author: 'A',
            publicationYear: 2001,
            syncStatus: SyncStatus.synced,
            updatedAt: now,
          ),
        );
        await source.insertBook(
          LocalBookRecord(
            localId: 'c1',
            ownerId: 'alice',
            serverId: null,
            title: 'Created Book',
            author: 'B',
            publicationYear: 2002,
            syncStatus: SyncStatus.pendingCreate,
            updatedAt: now,
          ),
        );
        await source.insertBook(
          LocalBookRecord(
            localId: 'u1',
            ownerId: 'alice',
            serverId: 2,
            title: 'Updated Book',
            author: 'C',
            publicationYear: 2003,
            syncStatus: SyncStatus.pendingUpdate,
            updatedAt: now,
          ),
        );
        await source.insertBook(
          LocalBookRecord(
            localId: 'd1',
            ownerId: 'alice',
            serverId: 3,
            title: 'To Delete',
            author: 'D',
            publicationYear: 2004,
            syncStatus: SyncStatus.synced,
            updatedAt: now,
          ),
        );

        await source.markForDeletion('alice', 'd1');

        final visible = await source.getVisibleBooks('alice');
        expect(visible.map((e) => e.localId), isNot(contains('d1')));
        expect(visible, hasLength(3));

        final all = await source.getAllRecords('alice');
        expect(all, hasLength(4));

        final pendingDeletes = await source.getPendingRecords(
          'alice',
          status: SyncStatus.pendingDelete,
        );
        expect(pendingDeletes, hasLength(1));
        expect(pendingDeletes.first.localId, 'd1');

        final stats = await source.getSyncStats('alice');
        expect(stats.total, 4);
        expect(stats.synced, 1);
        expect(stats.pendingCreate, 1);
        expect(stats.pendingUpdate, 1);
        expect(stats.pendingDelete, 1);

        await source.deletePermanently('alice', 's1');
        final statsAfterLocalRemove = await source.getSyncStats('alice');
        expect(statsAfterLocalRemove.total, 3);
        expect(statsAfterLocalRemove.synced, 0);
      },
    );

    test(
      'merges remote books without overwriting pending local edits',
      () async {
        final now = DateTime.now().toUtc();
        await source.insertBook(
          LocalBookRecord(
            localId: 'srv_alice_1',
            ownerId: 'alice',
            serverId: 1,
            title: 'Local Pending Edit',
            author: 'Author 1',
            publicationYear: 2020,
            syncStatus: SyncStatus.pendingUpdate,
            updatedAt: now,
            rollbackTitle: 'Old Remote Title',
            rollbackAuthor: 'Author 1',
            rollbackPublicationYear: 2019,
            rollbackSyncStatus: SyncStatus.synced,
          ),
        );
        await source.insertBook(
          LocalBookRecord(
            localId: 'srv_alice_2',
            ownerId: 'alice',
            serverId: 2,
            title: 'Deleted Remotely',
            author: 'Author 2',
            publicationYear: 2018,
            syncStatus: SyncStatus.synced,
            updatedAt: now,
          ),
        );

        await source.mergeRemoteBooks('alice', const [
          BookModel(
            id: 1,
            title: 'New Remote Title',
            author: 'Author 1',
            publicationYear: 2021,
          ),
          BookModel(
            id: 3,
            title: 'Brand New Remote Book',
            author: 'Author 3',
            publicationYear: 2024,
          ),
        ]);

        final edited = await source.getByServerId('alice', 1);
        expect(edited?.title, 'Local Pending Edit');
        expect(edited?.syncStatus, SyncStatus.pendingUpdate);
        expect(edited?.rollbackTitle, 'New Remote Title');

        expect(await source.getByServerId('alice', 2), isNull);

        final added = await source.getByServerId('alice', 3);
        expect(added?.title, 'Brand New Remote Book');
        expect(added?.syncStatus, SyncStatus.synced);
      },
    );

    test('persists records and sync statuses across reopen/restart', () async {
      await source.insertBook(
        LocalBookRecord(
          localId: 'persist-1',
          ownerId: 'alice',
          serverId: null,
          title: 'Persisted Offline Book',
          author: 'Author X',
          publicationYear: 2025,
          syncStatus: SyncStatus.pendingCreate,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await source.dispose();

      source = await reopenSource(tempDir);
      final restored = await source.getByLocalId('alice', 'persist-1');
      expect(restored, isNotNull);
      expect(restored?.title, 'Persisted Offline Book');
      expect(restored?.syncStatus, SyncStatus.pendingCreate);
    });
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  int hiveBoxCounter = 0;

  _runLocalSourceContractSuite(
    engineName: 'Drift',
    createSource: (tempDir) async {
      final dbFile = File('${tempDir.path}/books_test.sqlite');
      final db = AppDatabase(NativeDatabase(dbFile));
      final source = DriftBookLocalSource(database: db);
      await source.init();
      return source;
    },
    reopenSource: (tempDir) async {
      final dbFile = File('${tempDir.path}/books_test.sqlite');
      final db = AppDatabase(NativeDatabase(dbFile));
      final source = DriftBookLocalSource(database: db);
      await source.init();
      return source;
    },
  );

  _runLocalSourceContractSuite(
    engineName: 'Hive',
    createSource: (tempDir) async {
      hiveBoxCounter++;
      final source = HiveBookLocalSource(
        boxName: 'test_books_box_$hiveBoxCounter',
        storageDirectory: tempDir.path,
      );
      await source.init();
      return source;
    },
    reopenSource: (tempDir) async {
      await Hive.close();
      final source = HiveBookLocalSource(
        boxName: 'test_books_box_$hiveBoxCounter',
        storageDirectory: tempDir.path,
      );
      await source.init();
      return source;
    },
  );
}
