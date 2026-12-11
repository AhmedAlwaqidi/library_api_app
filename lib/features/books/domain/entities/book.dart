import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Book domain entity matching the verified `/api/Books` resource,
/// extended with offline-first local identity and synchronization metadata.
class Book {
  const Book({
    this.id,
    this.localId,
    required this.title,
    required this.author,
    required this.publicationYear,
    this.syncStatus = SyncStatus.synced,
    this.updatedAt,
    this.lastSyncError,
  });

  final int? id;
  final String? localId;
  final String title;
  final String author;
  final int publicationYear;
  final SyncStatus syncStatus;
  final DateTime? updatedAt;
  final String? lastSyncError;

  bool get isPendingSync => syncStatus.isPending;

  Book copyWith({
    int? id,
    String? localId,
    String? title,
    String? author,
    int? publicationYear,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
    String? lastSyncError,
    bool clearLastSyncError = false,
  }) {
    return Book(
      id: id ?? this.id,
      localId: localId ?? this.localId,
      title: title ?? this.title,
      author: author ?? this.author,
      publicationYear: publicationYear ?? this.publicationYear,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncError: clearLastSyncError
          ? null
          : (lastSyncError ?? this.lastSyncError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Book &&
        other.id == id &&
        other.localId == localId &&
        other.title == title &&
        other.author == author &&
        other.publicationYear == publicationYear &&
        other.syncStatus == syncStatus &&
        other.updatedAt == updatedAt &&
        other.lastSyncError == lastSyncError;
  }

  @override
  int get hashCode => Object.hash(
    id,
    localId,
    title,
    author,
    publicationYear,
    syncStatus,
    updatedAt,
    lastSyncError,
  );
}
