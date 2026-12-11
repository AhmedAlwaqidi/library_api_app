import 'package:library_api_app/features/books/data/models/book_model.dart';
import 'package:library_api_app/features/books/domain/entities/book.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Storage-agnostic local persistence record for a book and its sync metadata.
///
/// Keeps a rollback snapshot of the last known valid state so 4xx server
/// rejections during synchronization can restore valid local data safely.
class LocalBookRecord {
  const LocalBookRecord({
    required this.localId,
    required this.ownerId,
    this.serverId,
    required this.title,
    required this.author,
    required this.publicationYear,
    required this.syncStatus,
    required this.updatedAt,
    this.lastSyncError,
    this.createAttempted = false,
    this.rollbackTitle,
    this.rollbackAuthor,
    this.rollbackPublicationYear,
    this.rollbackSyncStatus,
  });

  final String localId;
  final String ownerId;
  final int? serverId;
  final String title;
  final String author;
  final int publicationYear;
  final SyncStatus syncStatus;
  final DateTime updatedAt;
  final String? lastSyncError;
  final bool createAttempted;
  final String? rollbackTitle;
  final String? rollbackAuthor;
  final int? rollbackPublicationYear;
  final SyncStatus? rollbackSyncStatus;

  Book toEntity() {
    return Book(
      id: serverId,
      localId: localId,
      title: title,
      author: author,
      publicationYear: publicationYear,
      syncStatus: syncStatus,
      updatedAt: updatedAt,
      lastSyncError: lastSyncError,
    );
  }

  BookModel toRemoteModel() {
    return BookModel(
      id: serverId,
      title: title.trim(),
      author: author.trim(),
      publicationYear: publicationYear,
    );
  }

  LocalBookRecord copyWith({
    String? localId,
    String? ownerId,
    int? serverId,
    bool clearServerId = false,
    String? title,
    String? author,
    int? publicationYear,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
    String? lastSyncError,
    bool clearLastSyncError = false,
    bool? createAttempted,
    String? rollbackTitle,
    String? rollbackAuthor,
    int? rollbackPublicationYear,
    SyncStatus? rollbackSyncStatus,
    bool clearRollback = false,
  }) {
    return LocalBookRecord(
      localId: localId ?? this.localId,
      ownerId: ownerId ?? this.ownerId,
      serverId: clearServerId ? null : (serverId ?? this.serverId),
      title: title ?? this.title,
      author: author ?? this.author,
      publicationYear: publicationYear ?? this.publicationYear,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncError: clearLastSyncError
          ? null
          : (lastSyncError ?? this.lastSyncError),
      createAttempted: createAttempted ?? this.createAttempted,
      rollbackTitle: clearRollback
          ? null
          : (rollbackTitle ?? this.rollbackTitle),
      rollbackAuthor: clearRollback
          ? null
          : (rollbackAuthor ?? this.rollbackAuthor),
      rollbackPublicationYear: clearRollback
          ? null
          : (rollbackPublicationYear ?? this.rollbackPublicationYear),
      rollbackSyncStatus: clearRollback
          ? null
          : (rollbackSyncStatus ?? this.rollbackSyncStatus),
    );
  }
}
