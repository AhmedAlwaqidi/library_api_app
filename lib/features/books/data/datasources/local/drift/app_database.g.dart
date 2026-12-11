// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalBooksTable extends LocalBooks
    with TableInfo<$LocalBooksTable, LocalBook> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalBooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<int> serverId = GeneratedColumn<int>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 150,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publicationYearMeta = const VerificationMeta(
    'publicationYear',
  );
  @override
  late final GeneratedColumn<int> publicationYear = GeneratedColumn<int>(
    'publication_year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('synced'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncErrorMeta = const VerificationMeta(
    'lastSyncError',
  );
  @override
  late final GeneratedColumn<String> lastSyncError = GeneratedColumn<String>(
    'last_sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createAttemptedMeta = const VerificationMeta(
    'createAttempted',
  );
  @override
  late final GeneratedColumn<bool> createAttempted = GeneratedColumn<bool>(
    'create_attempted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("create_attempted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rollbackTitleMeta = const VerificationMeta(
    'rollbackTitle',
  );
  @override
  late final GeneratedColumn<String> rollbackTitle = GeneratedColumn<String>(
    'rollback_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rollbackAuthorMeta = const VerificationMeta(
    'rollbackAuthor',
  );
  @override
  late final GeneratedColumn<String> rollbackAuthor = GeneratedColumn<String>(
    'rollback_author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rollbackPublicationYearMeta =
      const VerificationMeta('rollbackPublicationYear');
  @override
  late final GeneratedColumn<int> rollbackPublicationYear =
      GeneratedColumn<int>(
        'rollback_publication_year',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _rollbackSyncStatusMeta =
      const VerificationMeta('rollbackSyncStatus');
  @override
  late final GeneratedColumn<String> rollbackSyncStatus =
      GeneratedColumn<String>(
        'rollback_sync_status',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    ownerId,
    serverId,
    title,
    author,
    publicationYear,
    syncStatus,
    updatedAt,
    lastSyncError,
    createAttempted,
    rollbackTitle,
    rollbackAuthor,
    rollbackPublicationYear,
    rollbackSyncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_books';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalBook> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    } else if (isInserting) {
      context.missing(_authorMeta);
    }
    if (data.containsKey('publication_year')) {
      context.handle(
        _publicationYearMeta,
        publicationYear.isAcceptableOrUnknown(
          data['publication_year']!,
          _publicationYearMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_publicationYearMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_sync_error')) {
      context.handle(
        _lastSyncErrorMeta,
        lastSyncError.isAcceptableOrUnknown(
          data['last_sync_error']!,
          _lastSyncErrorMeta,
        ),
      );
    }
    if (data.containsKey('create_attempted')) {
      context.handle(
        _createAttemptedMeta,
        createAttempted.isAcceptableOrUnknown(
          data['create_attempted']!,
          _createAttemptedMeta,
        ),
      );
    }
    if (data.containsKey('rollback_title')) {
      context.handle(
        _rollbackTitleMeta,
        rollbackTitle.isAcceptableOrUnknown(
          data['rollback_title']!,
          _rollbackTitleMeta,
        ),
      );
    }
    if (data.containsKey('rollback_author')) {
      context.handle(
        _rollbackAuthorMeta,
        rollbackAuthor.isAcceptableOrUnknown(
          data['rollback_author']!,
          _rollbackAuthorMeta,
        ),
      );
    }
    if (data.containsKey('rollback_publication_year')) {
      context.handle(
        _rollbackPublicationYearMeta,
        rollbackPublicationYear.isAcceptableOrUnknown(
          data['rollback_publication_year']!,
          _rollbackPublicationYearMeta,
        ),
      );
    }
    if (data.containsKey('rollback_sync_status')) {
      context.handle(
        _rollbackSyncStatusMeta,
        rollbackSyncStatus.isAcceptableOrUnknown(
          data['rollback_sync_status']!,
          _rollbackSyncStatusMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  LocalBook map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalBook(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      publicationYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}publication_year'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      lastSyncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_sync_error'],
      ),
      createAttempted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}create_attempted'],
      )!,
      rollbackTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rollback_title'],
      ),
      rollbackAuthor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rollback_author'],
      ),
      rollbackPublicationYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rollback_publication_year'],
      ),
      rollbackSyncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rollback_sync_status'],
      ),
    );
  }

  @override
  $LocalBooksTable createAlias(String alias) {
    return $LocalBooksTable(attachedDatabase, alias);
  }
}

class LocalBook extends DataClass implements Insertable<LocalBook> {
  final String localId;
  final String ownerId;
  final int? serverId;
  final String title;
  final String author;
  final int publicationYear;
  final String syncStatus;
  final DateTime updatedAt;
  final String? lastSyncError;
  final bool createAttempted;
  final String? rollbackTitle;
  final String? rollbackAuthor;
  final int? rollbackPublicationYear;
  final String? rollbackSyncStatus;
  const LocalBook({
    required this.localId,
    required this.ownerId,
    this.serverId,
    required this.title,
    required this.author,
    required this.publicationYear,
    required this.syncStatus,
    required this.updatedAt,
    this.lastSyncError,
    required this.createAttempted,
    this.rollbackTitle,
    this.rollbackAuthor,
    this.rollbackPublicationYear,
    this.rollbackSyncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<int>(serverId);
    }
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    map['publication_year'] = Variable<int>(publicationYear);
    map['sync_status'] = Variable<String>(syncStatus);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || lastSyncError != null) {
      map['last_sync_error'] = Variable<String>(lastSyncError);
    }
    map['create_attempted'] = Variable<bool>(createAttempted);
    if (!nullToAbsent || rollbackTitle != null) {
      map['rollback_title'] = Variable<String>(rollbackTitle);
    }
    if (!nullToAbsent || rollbackAuthor != null) {
      map['rollback_author'] = Variable<String>(rollbackAuthor);
    }
    if (!nullToAbsent || rollbackPublicationYear != null) {
      map['rollback_publication_year'] = Variable<int>(rollbackPublicationYear);
    }
    if (!nullToAbsent || rollbackSyncStatus != null) {
      map['rollback_sync_status'] = Variable<String>(rollbackSyncStatus);
    }
    return map;
  }

  LocalBooksCompanion toCompanion(bool nullToAbsent) {
    return LocalBooksCompanion(
      localId: Value(localId),
      ownerId: Value(ownerId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      title: Value(title),
      author: Value(author),
      publicationYear: Value(publicationYear),
      syncStatus: Value(syncStatus),
      updatedAt: Value(updatedAt),
      lastSyncError: lastSyncError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncError),
      createAttempted: Value(createAttempted),
      rollbackTitle: rollbackTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(rollbackTitle),
      rollbackAuthor: rollbackAuthor == null && nullToAbsent
          ? const Value.absent()
          : Value(rollbackAuthor),
      rollbackPublicationYear: rollbackPublicationYear == null && nullToAbsent
          ? const Value.absent()
          : Value(rollbackPublicationYear),
      rollbackSyncStatus: rollbackSyncStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(rollbackSyncStatus),
    );
  }

  factory LocalBook.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalBook(
      localId: serializer.fromJson<String>(json['localId']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      serverId: serializer.fromJson<int?>(json['serverId']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      publicationYear: serializer.fromJson<int>(json['publicationYear']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastSyncError: serializer.fromJson<String?>(json['lastSyncError']),
      createAttempted: serializer.fromJson<bool>(json['createAttempted']),
      rollbackTitle: serializer.fromJson<String?>(json['rollbackTitle']),
      rollbackAuthor: serializer.fromJson<String?>(json['rollbackAuthor']),
      rollbackPublicationYear: serializer.fromJson<int?>(
        json['rollbackPublicationYear'],
      ),
      rollbackSyncStatus: serializer.fromJson<String?>(
        json['rollbackSyncStatus'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'ownerId': serializer.toJson<String>(ownerId),
      'serverId': serializer.toJson<int?>(serverId),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'publicationYear': serializer.toJson<int>(publicationYear),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastSyncError': serializer.toJson<String?>(lastSyncError),
      'createAttempted': serializer.toJson<bool>(createAttempted),
      'rollbackTitle': serializer.toJson<String?>(rollbackTitle),
      'rollbackAuthor': serializer.toJson<String?>(rollbackAuthor),
      'rollbackPublicationYear': serializer.toJson<int?>(
        rollbackPublicationYear,
      ),
      'rollbackSyncStatus': serializer.toJson<String?>(rollbackSyncStatus),
    };
  }

  LocalBook copyWith({
    String? localId,
    String? ownerId,
    Value<int?> serverId = const Value.absent(),
    String? title,
    String? author,
    int? publicationYear,
    String? syncStatus,
    DateTime? updatedAt,
    Value<String?> lastSyncError = const Value.absent(),
    bool? createAttempted,
    Value<String?> rollbackTitle = const Value.absent(),
    Value<String?> rollbackAuthor = const Value.absent(),
    Value<int?> rollbackPublicationYear = const Value.absent(),
    Value<String?> rollbackSyncStatus = const Value.absent(),
  }) => LocalBook(
    localId: localId ?? this.localId,
    ownerId: ownerId ?? this.ownerId,
    serverId: serverId.present ? serverId.value : this.serverId,
    title: title ?? this.title,
    author: author ?? this.author,
    publicationYear: publicationYear ?? this.publicationYear,
    syncStatus: syncStatus ?? this.syncStatus,
    updatedAt: updatedAt ?? this.updatedAt,
    lastSyncError: lastSyncError.present
        ? lastSyncError.value
        : this.lastSyncError,
    createAttempted: createAttempted ?? this.createAttempted,
    rollbackTitle: rollbackTitle.present
        ? rollbackTitle.value
        : this.rollbackTitle,
    rollbackAuthor: rollbackAuthor.present
        ? rollbackAuthor.value
        : this.rollbackAuthor,
    rollbackPublicationYear: rollbackPublicationYear.present
        ? rollbackPublicationYear.value
        : this.rollbackPublicationYear,
    rollbackSyncStatus: rollbackSyncStatus.present
        ? rollbackSyncStatus.value
        : this.rollbackSyncStatus,
  );
  LocalBook copyWithCompanion(LocalBooksCompanion data) {
    return LocalBook(
      localId: data.localId.present ? data.localId.value : this.localId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      publicationYear: data.publicationYear.present
          ? data.publicationYear.value
          : this.publicationYear,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastSyncError: data.lastSyncError.present
          ? data.lastSyncError.value
          : this.lastSyncError,
      createAttempted: data.createAttempted.present
          ? data.createAttempted.value
          : this.createAttempted,
      rollbackTitle: data.rollbackTitle.present
          ? data.rollbackTitle.value
          : this.rollbackTitle,
      rollbackAuthor: data.rollbackAuthor.present
          ? data.rollbackAuthor.value
          : this.rollbackAuthor,
      rollbackPublicationYear: data.rollbackPublicationYear.present
          ? data.rollbackPublicationYear.value
          : this.rollbackPublicationYear,
      rollbackSyncStatus: data.rollbackSyncStatus.present
          ? data.rollbackSyncStatus.value
          : this.rollbackSyncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalBook(')
          ..write('localId: $localId, ')
          ..write('ownerId: $ownerId, ')
          ..write('serverId: $serverId, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('publicationYear: $publicationYear, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastSyncError: $lastSyncError, ')
          ..write('createAttempted: $createAttempted, ')
          ..write('rollbackTitle: $rollbackTitle, ')
          ..write('rollbackAuthor: $rollbackAuthor, ')
          ..write('rollbackPublicationYear: $rollbackPublicationYear, ')
          ..write('rollbackSyncStatus: $rollbackSyncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    ownerId,
    serverId,
    title,
    author,
    publicationYear,
    syncStatus,
    updatedAt,
    lastSyncError,
    createAttempted,
    rollbackTitle,
    rollbackAuthor,
    rollbackPublicationYear,
    rollbackSyncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalBook &&
          other.localId == this.localId &&
          other.ownerId == this.ownerId &&
          other.serverId == this.serverId &&
          other.title == this.title &&
          other.author == this.author &&
          other.publicationYear == this.publicationYear &&
          other.syncStatus == this.syncStatus &&
          other.updatedAt == this.updatedAt &&
          other.lastSyncError == this.lastSyncError &&
          other.createAttempted == this.createAttempted &&
          other.rollbackTitle == this.rollbackTitle &&
          other.rollbackAuthor == this.rollbackAuthor &&
          other.rollbackPublicationYear == this.rollbackPublicationYear &&
          other.rollbackSyncStatus == this.rollbackSyncStatus);
}

class LocalBooksCompanion extends UpdateCompanion<LocalBook> {
  final Value<String> localId;
  final Value<String> ownerId;
  final Value<int?> serverId;
  final Value<String> title;
  final Value<String> author;
  final Value<int> publicationYear;
  final Value<String> syncStatus;
  final Value<DateTime> updatedAt;
  final Value<String?> lastSyncError;
  final Value<bool> createAttempted;
  final Value<String?> rollbackTitle;
  final Value<String?> rollbackAuthor;
  final Value<int?> rollbackPublicationYear;
  final Value<String?> rollbackSyncStatus;
  final Value<int> rowid;
  const LocalBooksCompanion({
    this.localId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.publicationYear = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastSyncError = const Value.absent(),
    this.createAttempted = const Value.absent(),
    this.rollbackTitle = const Value.absent(),
    this.rollbackAuthor = const Value.absent(),
    this.rollbackPublicationYear = const Value.absent(),
    this.rollbackSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalBooksCompanion.insert({
    required String localId,
    required String ownerId,
    this.serverId = const Value.absent(),
    required String title,
    required String author,
    required int publicationYear,
    this.syncStatus = const Value.absent(),
    required DateTime updatedAt,
    this.lastSyncError = const Value.absent(),
    this.createAttempted = const Value.absent(),
    this.rollbackTitle = const Value.absent(),
    this.rollbackAuthor = const Value.absent(),
    this.rollbackPublicationYear = const Value.absent(),
    this.rollbackSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       ownerId = Value(ownerId),
       title = Value(title),
       author = Value(author),
       publicationYear = Value(publicationYear),
       updatedAt = Value(updatedAt);
  static Insertable<LocalBook> custom({
    Expression<String>? localId,
    Expression<String>? ownerId,
    Expression<int>? serverId,
    Expression<String>? title,
    Expression<String>? author,
    Expression<int>? publicationYear,
    Expression<String>? syncStatus,
    Expression<DateTime>? updatedAt,
    Expression<String>? lastSyncError,
    Expression<bool>? createAttempted,
    Expression<String>? rollbackTitle,
    Expression<String>? rollbackAuthor,
    Expression<int>? rollbackPublicationYear,
    Expression<String>? rollbackSyncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (ownerId != null) 'owner_id': ownerId,
      if (serverId != null) 'server_id': serverId,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (publicationYear != null) 'publication_year': publicationYear,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastSyncError != null) 'last_sync_error': lastSyncError,
      if (createAttempted != null) 'create_attempted': createAttempted,
      if (rollbackTitle != null) 'rollback_title': rollbackTitle,
      if (rollbackAuthor != null) 'rollback_author': rollbackAuthor,
      if (rollbackPublicationYear != null)
        'rollback_publication_year': rollbackPublicationYear,
      if (rollbackSyncStatus != null)
        'rollback_sync_status': rollbackSyncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalBooksCompanion copyWith({
    Value<String>? localId,
    Value<String>? ownerId,
    Value<int?>? serverId,
    Value<String>? title,
    Value<String>? author,
    Value<int>? publicationYear,
    Value<String>? syncStatus,
    Value<DateTime>? updatedAt,
    Value<String?>? lastSyncError,
    Value<bool>? createAttempted,
    Value<String?>? rollbackTitle,
    Value<String?>? rollbackAuthor,
    Value<int?>? rollbackPublicationYear,
    Value<String?>? rollbackSyncStatus,
    Value<int>? rowid,
  }) {
    return LocalBooksCompanion(
      localId: localId ?? this.localId,
      ownerId: ownerId ?? this.ownerId,
      serverId: serverId ?? this.serverId,
      title: title ?? this.title,
      author: author ?? this.author,
      publicationYear: publicationYear ?? this.publicationYear,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncError: lastSyncError ?? this.lastSyncError,
      createAttempted: createAttempted ?? this.createAttempted,
      rollbackTitle: rollbackTitle ?? this.rollbackTitle,
      rollbackAuthor: rollbackAuthor ?? this.rollbackAuthor,
      rollbackPublicationYear:
          rollbackPublicationYear ?? this.rollbackPublicationYear,
      rollbackSyncStatus: rollbackSyncStatus ?? this.rollbackSyncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<int>(serverId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (publicationYear.present) {
      map['publication_year'] = Variable<int>(publicationYear.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastSyncError.present) {
      map['last_sync_error'] = Variable<String>(lastSyncError.value);
    }
    if (createAttempted.present) {
      map['create_attempted'] = Variable<bool>(createAttempted.value);
    }
    if (rollbackTitle.present) {
      map['rollback_title'] = Variable<String>(rollbackTitle.value);
    }
    if (rollbackAuthor.present) {
      map['rollback_author'] = Variable<String>(rollbackAuthor.value);
    }
    if (rollbackPublicationYear.present) {
      map['rollback_publication_year'] = Variable<int>(
        rollbackPublicationYear.value,
      );
    }
    if (rollbackSyncStatus.present) {
      map['rollback_sync_status'] = Variable<String>(rollbackSyncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalBooksCompanion(')
          ..write('localId: $localId, ')
          ..write('ownerId: $ownerId, ')
          ..write('serverId: $serverId, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('publicationYear: $publicationYear, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastSyncError: $lastSyncError, ')
          ..write('createAttempted: $createAttempted, ')
          ..write('rollbackTitle: $rollbackTitle, ')
          ..write('rollbackAuthor: $rollbackAuthor, ')
          ..write('rollbackPublicationYear: $rollbackPublicationYear, ')
          ..write('rollbackSyncStatus: $rollbackSyncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalBooksTable localBooks = $LocalBooksTable(this);
  late final Index idxLocalBooksOwner = Index(
    'idx_local_books_owner',
    'CREATE INDEX idx_local_books_owner ON local_books (owner_id)',
  );
  late final Index idxLocalBooksOwnerStatus = Index(
    'idx_local_books_owner_status',
    'CREATE INDEX idx_local_books_owner_status ON local_books (owner_id, sync_status)',
  );
  late final Index idxLocalBooksOwnerServer = Index(
    'idx_local_books_owner_server',
    'CREATE UNIQUE INDEX idx_local_books_owner_server ON local_books (owner_id, server_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localBooks,
    idxLocalBooksOwner,
    idxLocalBooksOwnerStatus,
    idxLocalBooksOwnerServer,
  ];
}

typedef $$LocalBooksTableCreateCompanionBuilder = LocalBooksCompanion Function({
  required String localId,
  required String ownerId,
  Value<int?> serverId,
  required String title,
  required String author,
  required int publicationYear,
  Value<String> syncStatus,
  required DateTime updatedAt,
  Value<String?> lastSyncError,
  Value<bool> createAttempted,
  Value<String?> rollbackTitle,
  Value<String?> rollbackAuthor,
  Value<int?> rollbackPublicationYear,
  Value<String?> rollbackSyncStatus,
  Value<int> rowid,
});
typedef $$LocalBooksTableUpdateCompanionBuilder = LocalBooksCompanion Function({
  Value<String> localId,
  Value<String> ownerId,
  Value<int?> serverId,
  Value<String> title,
  Value<String> author,
  Value<int> publicationYear,
  Value<String> syncStatus,
  Value<DateTime> updatedAt,
  Value<String?> lastSyncError,
  Value<bool> createAttempted,
  Value<String?> rollbackTitle,
  Value<String?> rollbackAuthor,
  Value<int?> rollbackPublicationYear,
  Value<String?> rollbackSyncStatus,
  Value<int> rowid,
});

class $$LocalBooksTableFilterComposer
    extends Composer<_$AppDatabase, $LocalBooksTable> {
  $$LocalBooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get publicationYear => $composableBuilder(
    column: $table.publicationYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get createAttempted => $composableBuilder(
    column: $table.createAttempted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rollbackTitle => $composableBuilder(
    column: $table.rollbackTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rollbackAuthor => $composableBuilder(
    column: $table.rollbackAuthor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rollbackPublicationYear => $composableBuilder(
    column: $table.rollbackPublicationYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rollbackSyncStatus => $composableBuilder(
    column: $table.rollbackSyncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalBooksTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalBooksTable> {
  $$LocalBooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get publicationYear => $composableBuilder(
    column: $table.publicationYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get createAttempted => $composableBuilder(
    column: $table.createAttempted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rollbackTitle => $composableBuilder(
    column: $table.rollbackTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rollbackAuthor => $composableBuilder(
    column: $table.rollbackAuthor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rollbackPublicationYear => $composableBuilder(
    column: $table.rollbackPublicationYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rollbackSyncStatus => $composableBuilder(
    column: $table.rollbackSyncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalBooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalBooksTable> {
  $$LocalBooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<int> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<int> get publicationYear => $composableBuilder(
    column: $table.publicationYear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastSyncError => $composableBuilder(
    column: $table.lastSyncError,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get createAttempted => $composableBuilder(
    column: $table.createAttempted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rollbackTitle => $composableBuilder(
    column: $table.rollbackTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rollbackAuthor => $composableBuilder(
    column: $table.rollbackAuthor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rollbackPublicationYear => $composableBuilder(
    column: $table.rollbackPublicationYear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rollbackSyncStatus => $composableBuilder(
    column: $table.rollbackSyncStatus,
    builder: (column) => column,
  );
}

class $$LocalBooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalBooksTable,
          LocalBook,
          $$LocalBooksTableFilterComposer,
          $$LocalBooksTableOrderingComposer,
          $$LocalBooksTableAnnotationComposer,
          $$LocalBooksTableCreateCompanionBuilder,
          $$LocalBooksTableUpdateCompanionBuilder,
          (
            LocalBook,
            BaseReferences<_$AppDatabase, $LocalBooksTable, LocalBook>,
          ),
          LocalBook,
          PrefetchHooks Function()
        > {
  $$LocalBooksTableTableManager(_$AppDatabase db, $LocalBooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalBooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalBooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalBooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<int?> serverId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<int> publicationYear = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> lastSyncError = const Value.absent(),
                Value<bool> createAttempted = const Value.absent(),
                Value<String?> rollbackTitle = const Value.absent(),
                Value<String?> rollbackAuthor = const Value.absent(),
                Value<int?> rollbackPublicationYear = const Value.absent(),
                Value<String?> rollbackSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBooksCompanion(
                localId: localId,
                ownerId: ownerId,
                serverId: serverId,
                title: title,
                author: author,
                publicationYear: publicationYear,
                syncStatus: syncStatus,
                updatedAt: updatedAt,
                lastSyncError: lastSyncError,
                createAttempted: createAttempted,
                rollbackTitle: rollbackTitle,
                rollbackAuthor: rollbackAuthor,
                rollbackPublicationYear: rollbackPublicationYear,
                rollbackSyncStatus: rollbackSyncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                required String ownerId,
                Value<int?> serverId = const Value.absent(),
                required String title,
                required String author,
                required int publicationYear,
                Value<String> syncStatus = const Value.absent(),
                required DateTime updatedAt,
                Value<String?> lastSyncError = const Value.absent(),
                Value<bool> createAttempted = const Value.absent(),
                Value<String?> rollbackTitle = const Value.absent(),
                Value<String?> rollbackAuthor = const Value.absent(),
                Value<int?> rollbackPublicationYear = const Value.absent(),
                Value<String?> rollbackSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBooksCompanion.insert(
                localId: localId,
                ownerId: ownerId,
                serverId: serverId,
                title: title,
                author: author,
                publicationYear: publicationYear,
                syncStatus: syncStatus,
                updatedAt: updatedAt,
                lastSyncError: lastSyncError,
                createAttempted: createAttempted,
                rollbackTitle: rollbackTitle,
                rollbackAuthor: rollbackAuthor,
                rollbackPublicationYear: rollbackPublicationYear,
                rollbackSyncStatus: rollbackSyncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalBooksTable, LocalBook>(table),
                  BaseReferences<_$AppDatabase, $LocalBooksTable, LocalBook>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalBooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalBooksTable,
      LocalBook,
      $$LocalBooksTableFilterComposer,
      $$LocalBooksTableOrderingComposer,
      $$LocalBooksTableAnnotationComposer,
      $$LocalBooksTableCreateCompanionBuilder,
      $$LocalBooksTableUpdateCompanionBuilder,
      (LocalBook, BaseReferences<_$AppDatabase, $LocalBooksTable, LocalBook>),
      LocalBook,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalBooksTableTableManager get localBooks =>
      $$LocalBooksTableTableManager(_db, _db.localBooks);
}
