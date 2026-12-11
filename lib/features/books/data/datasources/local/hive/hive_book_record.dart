import 'package:hive/hive.dart';
import 'package:library_api_app/features/books/data/models/local_book_record.dart';
import 'package:library_api_app/features/books/domain/entities/sync_status.dart';

/// Hive-persisted book record with explicit binary field serialization.
class HiveBookRecord {
  HiveBookRecord({
    required this.localId,
    required this.ownerId,
    this.serverId,
    required this.title,
    required this.author,
    required this.publicationYear,
    required this.syncStatus,
    required this.updatedAtMillis,
    this.lastSyncError,
    this.createAttempted = false,
    this.rollbackTitle,
    this.rollbackAuthor,
    this.rollbackPublicationYear,
    this.rollbackSyncStatus,
  });

  factory HiveBookRecord.fromRecord(LocalBookRecord record) {
    return HiveBookRecord(
      localId: record.localId,
      ownerId: record.ownerId,
      serverId: record.serverId,
      title: record.title,
      author: record.author,
      publicationYear: record.publicationYear,
      syncStatus: record.syncStatus.storageValue,
      updatedAtMillis: record.updatedAt.toUtc().millisecondsSinceEpoch,
      lastSyncError: record.lastSyncError,
      createAttempted: record.createAttempted,
      rollbackTitle: record.rollbackTitle,
      rollbackAuthor: record.rollbackAuthor,
      rollbackPublicationYear: record.rollbackPublicationYear,
      rollbackSyncStatus: record.rollbackSyncStatus?.storageValue,
    );
  }

  final String localId;
  final String ownerId;
  final int? serverId;
  final String title;
  final String author;
  final int publicationYear;
  final String syncStatus;
  final int updatedAtMillis;
  final String? lastSyncError;
  final bool createAttempted;
  final String? rollbackTitle;
  final String? rollbackAuthor;
  final int? rollbackPublicationYear;
  final String? rollbackSyncStatus;

  LocalBookRecord toRecord() {
    return LocalBookRecord(
      localId: localId,
      ownerId: ownerId,
      serverId: serverId,
      title: title,
      author: author,
      publicationYear: publicationYear,
      syncStatus: SyncStatus.fromStorageValue(syncStatus),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        updatedAtMillis,
        isUtc: true,
      ),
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

/// Manual Hive [TypeAdapter] for [HiveBookRecord] using stable field indices.
class HiveBookRecordAdapter extends TypeAdapter<HiveBookRecord> {
  static const int adapterTypeId = 1;

  @override
  final int typeId = adapterTypeId;

  @override
  HiveBookRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HiveBookRecord(
      localId: fields[0] as String,
      ownerId: fields[1] as String,
      serverId: fields[2] as int?,
      title: fields[3] as String,
      author: fields[4] as String,
      publicationYear: fields[5] as int,
      syncStatus: fields[6] as String,
      updatedAtMillis: fields[7] as int,
      lastSyncError: fields[8] as String?,
      createAttempted: (fields[9] as bool?) ?? false,
      rollbackTitle: fields[10] as String?,
      rollbackAuthor: fields[11] as String?,
      rollbackPublicationYear: fields[12] as int?,
      rollbackSyncStatus: fields[13] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, HiveBookRecord obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.localId)
      ..writeByte(1)
      ..write(obj.ownerId)
      ..writeByte(2)
      ..write(obj.serverId)
      ..writeByte(3)
      ..write(obj.title)
      ..writeByte(4)
      ..write(obj.author)
      ..writeByte(5)
      ..write(obj.publicationYear)
      ..writeByte(6)
      ..write(obj.syncStatus)
      ..writeByte(7)
      ..write(obj.updatedAtMillis)
      ..writeByte(8)
      ..write(obj.lastSyncError)
      ..writeByte(9)
      ..write(obj.createAttempted)
      ..writeByte(10)
      ..write(obj.rollbackTitle)
      ..writeByte(11)
      ..write(obj.rollbackAuthor)
      ..writeByte(12)
      ..write(obj.rollbackPublicationYear)
      ..writeByte(13)
      ..write(obj.rollbackSyncStatus);
  }
}
