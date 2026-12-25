// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_store.dart';

// ignore_for_file: type=lint
class $RecordsTable extends Records with TableInfo<$RecordsTable, Record> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecordsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<SyncTable, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncTable>($RecordsTable.$converterkind);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverMeta = const VerificationMeta('server');
  @override
  late final GeneratedColumn<String> server = GeneratedColumn<String>(
    'server',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shownMeta = const VerificationMeta('shown');
  @override
  late final GeneratedColumn<String> shown = GeneratedColumn<String>(
    'shown',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kind, id, workspaceId, server, shown];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'records';
  @override
  VerificationContext validateIntegrity(
    Insertable<Record> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('server')) {
      context.handle(
        _serverMeta,
        server.isAcceptableOrUnknown(data['server']!, _serverMeta),
      );
    }
    if (data.containsKey('shown')) {
      context.handle(
        _shownMeta,
        shown.isAcceptableOrUnknown(data['shown']!, _shownMeta),
      );
    } else if (isInserting) {
      context.missing(_shownMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kind, id};
  @override
  Record map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Record(
      kind: $RecordsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      server: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server'],
      ),
      shown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shown'],
      )!,
    );
  }

  @override
  $RecordsTable createAlias(String alias) {
    return $RecordsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncTable, String, String> $converterkind =
      const EnumNameConverter<SyncTable>(SyncTable.values);
}

class Record extends DataClass implements Insertable<Record> {
  final SyncTable kind;
  final String id;
  final String workspaceId;

  /// The record as the server last sent it. Null until it has been there.
  final String? server;

  /// What the screen shows: [server] with the waiting changes on top.
  final String shown;
  const Record({
    required this.kind,
    required this.id,
    required this.workspaceId,
    this.server,
    required this.shown,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['kind'] = Variable<String>($RecordsTable.$converterkind.toSql(kind));
    }
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    if (!nullToAbsent || server != null) {
      map['server'] = Variable<String>(server);
    }
    map['shown'] = Variable<String>(shown);
    return map;
  }

  RecordsCompanion toCompanion(bool nullToAbsent) {
    return RecordsCompanion(
      kind: Value(kind),
      id: Value(id),
      workspaceId: Value(workspaceId),
      server: server == null && nullToAbsent
          ? const Value.absent()
          : Value(server),
      shown: Value(shown),
    );
  }

  factory Record.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Record(
      kind: $RecordsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      server: serializer.fromJson<String?>(json['server']),
      shown: serializer.fromJson<String>(json['shown']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kind': serializer.toJson<String>(
        $RecordsTable.$converterkind.toJson(kind),
      ),
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'server': serializer.toJson<String?>(server),
      'shown': serializer.toJson<String>(shown),
    };
  }

  Record copyWith({
    SyncTable? kind,
    String? id,
    String? workspaceId,
    Value<String?> server = const Value.absent(),
    String? shown,
  }) => Record(
    kind: kind ?? this.kind,
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    server: server.present ? server.value : this.server,
    shown: shown ?? this.shown,
  );
  Record copyWithCompanion(RecordsCompanion data) {
    return Record(
      kind: data.kind.present ? data.kind.value : this.kind,
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      server: data.server.present ? data.server.value : this.server,
      shown: data.shown.present ? data.shown.value : this.shown,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Record(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('server: $server, ')
          ..write('shown: $shown')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kind, id, workspaceId, server, shown);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Record &&
          other.kind == this.kind &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.server == this.server &&
          other.shown == this.shown);
}

class RecordsCompanion extends UpdateCompanion<Record> {
  final Value<SyncTable> kind;
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String?> server;
  final Value<String> shown;
  final Value<int> rowid;
  const RecordsCompanion({
    this.kind = const Value.absent(),
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.server = const Value.absent(),
    this.shown = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecordsCompanion.insert({
    required SyncTable kind,
    required String id,
    required String workspaceId,
    this.server = const Value.absent(),
    required String shown,
    this.rowid = const Value.absent(),
  }) : kind = Value(kind),
       id = Value(id),
       workspaceId = Value(workspaceId),
       shown = Value(shown);
  static Insertable<Record> custom({
    Expression<String>? kind,
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? server,
    Expression<String>? shown,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kind != null) 'kind': kind,
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (server != null) 'server': server,
      if (shown != null) 'shown': shown,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecordsCompanion copyWith({
    Value<SyncTable>? kind,
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String?>? server,
    Value<String>? shown,
    Value<int>? rowid,
  }) {
    return RecordsCompanion(
      kind: kind ?? this.kind,
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      server: server ?? this.server,
      shown: shown ?? this.shown,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kind.present) {
      map['kind'] = Variable<String>(
        $RecordsTable.$converterkind.toSql(kind.value),
      );
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (server.present) {
      map['server'] = Variable<String>(server.value);
    }
    if (shown.present) {
      map['shown'] = Variable<String>(shown.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecordsCompanion(')
          ..write('kind: $kind, ')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('server: $server, ')
          ..write('shown: $shown, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncTable, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncTable>($OutboxTable.$converterkind);
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChangeKind, String> change =
      GeneratedColumn<String>(
        'change',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChangeKind>($OutboxTable.$converterchange);
  static const VerificationMeta _fieldsMeta = const VerificationMeta('fields');
  @override
  late final GeneratedColumn<String> fields = GeneratedColumn<String>(
    'fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenMeta = const VerificationMeta('seen');
  @override
  late final GeneratedColumn<String> seen = GeneratedColumn<String>(
    'seen',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _madeAtMeta = const VerificationMeta('madeAt');
  @override
  late final GeneratedColumn<DateTime> madeAt = GeneratedColumn<DateTime>(
    'made_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentMeta = const VerificationMeta('sent');
  @override
  late final GeneratedColumn<bool> sent = GeneratedColumn<bool>(
    'sent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sent" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _triesMeta = const VerificationMeta('tries');
  @override
  late final GeneratedColumn<int> tries = GeneratedColumn<int>(
    'tries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RefusalReason?, String> refusal =
      GeneratedColumn<String>(
        'refusal',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<RefusalReason?>($OutboxTable.$converterrefusaln);
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    key,
    workspaceId,
    kind,
    recordId,
    change,
    fields,
    seen,
    madeAt,
    sent,
    tries,
    refusal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('fields')) {
      context.handle(
        _fieldsMeta,
        fields.isAcceptableOrUnknown(data['fields']!, _fieldsMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldsMeta);
    }
    if (data.containsKey('seen')) {
      context.handle(
        _seenMeta,
        seen.isAcceptableOrUnknown(data['seen']!, _seenMeta),
      );
    } else if (isInserting) {
      context.missing(_seenMeta);
    }
    if (data.containsKey('made_at')) {
      context.handle(
        _madeAtMeta,
        madeAt.isAcceptableOrUnknown(data['made_at']!, _madeAtMeta),
      );
    } else if (isInserting) {
      context.missing(_madeAtMeta);
    }
    if (data.containsKey('sent')) {
      context.handle(
        _sentMeta,
        sent.isAcceptableOrUnknown(data['sent']!, _sentMeta),
      );
    }
    if (data.containsKey('tries')) {
      context.handle(
        _triesMeta,
        tries.isAcceptableOrUnknown(data['tries']!, _triesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      kind: $OutboxTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      change: $OutboxTable.$converterchange.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}change'],
        )!,
      ),
      fields: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fields'],
      )!,
      seen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seen'],
      )!,
      madeAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}made_at'],
      )!,
      sent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sent'],
      )!,
      tries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tries'],
      )!,
      refusal: $OutboxTable.$converterrefusaln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}refusal'],
        ),
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncTable, String, String> $converterkind =
      const EnumNameConverter<SyncTable>(SyncTable.values);
  static JsonTypeConverter2<ChangeKind, String, String> $converterchange =
      const EnumNameConverter<ChangeKind>(ChangeKind.values);
  static JsonTypeConverter2<RefusalReason, String, String> $converterrefusal =
      const EnumNameConverter<RefusalReason>(RefusalReason.values);
  static JsonTypeConverter2<RefusalReason?, String?, String?>
  $converterrefusaln = JsonTypeConverter2.asNullable($converterrefusal);
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final int seq;
  final String key;
  final String workspaceId;
  final SyncTable kind;
  final String recordId;
  final ChangeKind change;
  final String fields;
  final String seen;
  final DateTime madeAt;

  /// True from just before the first time it is sent. From then on the server
  /// may know its key, so its content must not change any more.
  final bool sent;
  final int tries;

  /// Set when the server refused it. It then waits for the person to decide.
  final RefusalReason? refusal;
  const OutboxData({
    required this.seq,
    required this.key,
    required this.workspaceId,
    required this.kind,
    required this.recordId,
    required this.change,
    required this.fields,
    required this.seen,
    required this.madeAt,
    required this.sent,
    required this.tries,
    this.refusal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['key'] = Variable<String>(key);
    map['workspace_id'] = Variable<String>(workspaceId);
    {
      map['kind'] = Variable<String>($OutboxTable.$converterkind.toSql(kind));
    }
    map['record_id'] = Variable<String>(recordId);
    {
      map['change'] = Variable<String>(
        $OutboxTable.$converterchange.toSql(change),
      );
    }
    map['fields'] = Variable<String>(fields);
    map['seen'] = Variable<String>(seen);
    map['made_at'] = Variable<DateTime>(madeAt);
    map['sent'] = Variable<bool>(sent);
    map['tries'] = Variable<int>(tries);
    if (!nullToAbsent || refusal != null) {
      map['refusal'] = Variable<String>(
        $OutboxTable.$converterrefusaln.toSql(refusal),
      );
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      seq: Value(seq),
      key: Value(key),
      workspaceId: Value(workspaceId),
      kind: Value(kind),
      recordId: Value(recordId),
      change: Value(change),
      fields: Value(fields),
      seen: Value(seen),
      madeAt: Value(madeAt),
      sent: Value(sent),
      tries: Value(tries),
      refusal: refusal == null && nullToAbsent
          ? const Value.absent()
          : Value(refusal),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      seq: serializer.fromJson<int>(json['seq']),
      key: serializer.fromJson<String>(json['key']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      kind: $OutboxTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      recordId: serializer.fromJson<String>(json['recordId']),
      change: $OutboxTable.$converterchange.fromJson(
        serializer.fromJson<String>(json['change']),
      ),
      fields: serializer.fromJson<String>(json['fields']),
      seen: serializer.fromJson<String>(json['seen']),
      madeAt: serializer.fromJson<DateTime>(json['madeAt']),
      sent: serializer.fromJson<bool>(json['sent']),
      tries: serializer.fromJson<int>(json['tries']),
      refusal: $OutboxTable.$converterrefusaln.fromJson(
        serializer.fromJson<String?>(json['refusal']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'key': serializer.toJson<String>(key),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'kind': serializer.toJson<String>(
        $OutboxTable.$converterkind.toJson(kind),
      ),
      'recordId': serializer.toJson<String>(recordId),
      'change': serializer.toJson<String>(
        $OutboxTable.$converterchange.toJson(change),
      ),
      'fields': serializer.toJson<String>(fields),
      'seen': serializer.toJson<String>(seen),
      'madeAt': serializer.toJson<DateTime>(madeAt),
      'sent': serializer.toJson<bool>(sent),
      'tries': serializer.toJson<int>(tries),
      'refusal': serializer.toJson<String?>(
        $OutboxTable.$converterrefusaln.toJson(refusal),
      ),
    };
  }

  OutboxData copyWith({
    int? seq,
    String? key,
    String? workspaceId,
    SyncTable? kind,
    String? recordId,
    ChangeKind? change,
    String? fields,
    String? seen,
    DateTime? madeAt,
    bool? sent,
    int? tries,
    Value<RefusalReason?> refusal = const Value.absent(),
  }) => OutboxData(
    seq: seq ?? this.seq,
    key: key ?? this.key,
    workspaceId: workspaceId ?? this.workspaceId,
    kind: kind ?? this.kind,
    recordId: recordId ?? this.recordId,
    change: change ?? this.change,
    fields: fields ?? this.fields,
    seen: seen ?? this.seen,
    madeAt: madeAt ?? this.madeAt,
    sent: sent ?? this.sent,
    tries: tries ?? this.tries,
    refusal: refusal.present ? refusal.value : this.refusal,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      seq: data.seq.present ? data.seq.value : this.seq,
      key: data.key.present ? data.key.value : this.key,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      kind: data.kind.present ? data.kind.value : this.kind,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      change: data.change.present ? data.change.value : this.change,
      fields: data.fields.present ? data.fields.value : this.fields,
      seen: data.seen.present ? data.seen.value : this.seen,
      madeAt: data.madeAt.present ? data.madeAt.value : this.madeAt,
      sent: data.sent.present ? data.sent.value : this.sent,
      tries: data.tries.present ? data.tries.value : this.tries,
      refusal: data.refusal.present ? data.refusal.value : this.refusal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('seq: $seq, ')
          ..write('key: $key, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('kind: $kind, ')
          ..write('recordId: $recordId, ')
          ..write('change: $change, ')
          ..write('fields: $fields, ')
          ..write('seen: $seen, ')
          ..write('madeAt: $madeAt, ')
          ..write('sent: $sent, ')
          ..write('tries: $tries, ')
          ..write('refusal: $refusal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    key,
    workspaceId,
    kind,
    recordId,
    change,
    fields,
    seen,
    madeAt,
    sent,
    tries,
    refusal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.seq == this.seq &&
          other.key == this.key &&
          other.workspaceId == this.workspaceId &&
          other.kind == this.kind &&
          other.recordId == this.recordId &&
          other.change == this.change &&
          other.fields == this.fields &&
          other.seen == this.seen &&
          other.madeAt == this.madeAt &&
          other.sent == this.sent &&
          other.tries == this.tries &&
          other.refusal == this.refusal);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<int> seq;
  final Value<String> key;
  final Value<String> workspaceId;
  final Value<SyncTable> kind;
  final Value<String> recordId;
  final Value<ChangeKind> change;
  final Value<String> fields;
  final Value<String> seen;
  final Value<DateTime> madeAt;
  final Value<bool> sent;
  final Value<int> tries;
  final Value<RefusalReason?> refusal;
  const OutboxCompanion({
    this.seq = const Value.absent(),
    this.key = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.kind = const Value.absent(),
    this.recordId = const Value.absent(),
    this.change = const Value.absent(),
    this.fields = const Value.absent(),
    this.seen = const Value.absent(),
    this.madeAt = const Value.absent(),
    this.sent = const Value.absent(),
    this.tries = const Value.absent(),
    this.refusal = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.seq = const Value.absent(),
    required String key,
    required String workspaceId,
    required SyncTable kind,
    required String recordId,
    required ChangeKind change,
    required String fields,
    required String seen,
    required DateTime madeAt,
    this.sent = const Value.absent(),
    this.tries = const Value.absent(),
    this.refusal = const Value.absent(),
  }) : key = Value(key),
       workspaceId = Value(workspaceId),
       kind = Value(kind),
       recordId = Value(recordId),
       change = Value(change),
       fields = Value(fields),
       seen = Value(seen),
       madeAt = Value(madeAt);
  static Insertable<OutboxData> custom({
    Expression<int>? seq,
    Expression<String>? key,
    Expression<String>? workspaceId,
    Expression<String>? kind,
    Expression<String>? recordId,
    Expression<String>? change,
    Expression<String>? fields,
    Expression<String>? seen,
    Expression<DateTime>? madeAt,
    Expression<bool>? sent,
    Expression<int>? tries,
    Expression<String>? refusal,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (key != null) 'key': key,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (kind != null) 'kind': kind,
      if (recordId != null) 'record_id': recordId,
      if (change != null) 'change': change,
      if (fields != null) 'fields': fields,
      if (seen != null) 'seen': seen,
      if (madeAt != null) 'made_at': madeAt,
      if (sent != null) 'sent': sent,
      if (tries != null) 'tries': tries,
      if (refusal != null) 'refusal': refusal,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? seq,
    Value<String>? key,
    Value<String>? workspaceId,
    Value<SyncTable>? kind,
    Value<String>? recordId,
    Value<ChangeKind>? change,
    Value<String>? fields,
    Value<String>? seen,
    Value<DateTime>? madeAt,
    Value<bool>? sent,
    Value<int>? tries,
    Value<RefusalReason?>? refusal,
  }) {
    return OutboxCompanion(
      seq: seq ?? this.seq,
      key: key ?? this.key,
      workspaceId: workspaceId ?? this.workspaceId,
      kind: kind ?? this.kind,
      recordId: recordId ?? this.recordId,
      change: change ?? this.change,
      fields: fields ?? this.fields,
      seen: seen ?? this.seen,
      madeAt: madeAt ?? this.madeAt,
      sent: sent ?? this.sent,
      tries: tries ?? this.tries,
      refusal: refusal ?? this.refusal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $OutboxTable.$converterkind.toSql(kind.value),
      );
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (change.present) {
      map['change'] = Variable<String>(
        $OutboxTable.$converterchange.toSql(change.value),
      );
    }
    if (fields.present) {
      map['fields'] = Variable<String>(fields.value);
    }
    if (seen.present) {
      map['seen'] = Variable<String>(seen.value);
    }
    if (madeAt.present) {
      map['made_at'] = Variable<DateTime>(madeAt.value);
    }
    if (sent.present) {
      map['sent'] = Variable<bool>(sent.value);
    }
    if (tries.present) {
      map['tries'] = Variable<int>(tries.value);
    }
    if (refusal.present) {
      map['refusal'] = Variable<String>(
        $OutboxTable.$converterrefusaln.toSql(refusal.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('key: $key, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('kind: $kind, ')
          ..write('recordId: $recordId, ')
          ..write('change: $change, ')
          ..write('fields: $fields, ')
          ..write('seen: $seen, ')
          ..write('madeAt: $madeAt, ')
          ..write('sent: $sent, ')
          ..write('tries: $tries, ')
          ..write('refusal: $refusal')
          ..write(')'))
        .toString();
  }
}

class $PositionsTable extends Positions
    with TableInfo<$PositionsTable, Position> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PositionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncTable, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncTable>($PositionsTable.$converterkind);
  static const VerificationMeta _sinceMeta = const VerificationMeta('since');
  @override
  late final GeneratedColumn<int> since = GeneratedColumn<int>(
    'since',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _untilMeta = const VerificationMeta('until');
  @override
  late final GeneratedColumn<int> until = GeneratedColumn<int>(
    'until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _afterSyncMeta = const VerificationMeta(
    'afterSync',
  );
  @override
  late final GeneratedColumn<int> afterSync = GeneratedColumn<int>(
    'after_sync',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _afterIdMeta = const VerificationMeta(
    'afterId',
  );
  @override
  late final GeneratedColumn<String> afterId = GeneratedColumn<String>(
    'after_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    workspaceId,
    kind,
    since,
    until,
    afterSync,
    afterId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'positions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Position> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('since')) {
      context.handle(
        _sinceMeta,
        since.isAcceptableOrUnknown(data['since']!, _sinceMeta),
      );
    } else if (isInserting) {
      context.missing(_sinceMeta);
    }
    if (data.containsKey('until')) {
      context.handle(
        _untilMeta,
        until.isAcceptableOrUnknown(data['until']!, _untilMeta),
      );
    }
    if (data.containsKey('after_sync')) {
      context.handle(
        _afterSyncMeta,
        afterSync.isAcceptableOrUnknown(data['after_sync']!, _afterSyncMeta),
      );
    }
    if (data.containsKey('after_id')) {
      context.handle(
        _afterIdMeta,
        afterId.isAcceptableOrUnknown(data['after_id']!, _afterIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {workspaceId, kind};
  @override
  Position map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Position(
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      kind: $PositionsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      since: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}since'],
      )!,
      until: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}until'],
      ),
      afterSync: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}after_sync'],
      ),
      afterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}after_id'],
      ),
    );
  }

  @override
  $PositionsTable createAlias(String alias) {
    return $PositionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncTable, String, String> $converterkind =
      const EnumNameConverter<SyncTable>(SyncTable.values);
}

class Position extends DataClass implements Insertable<Position> {
  final String workspaceId;
  final SyncTable kind;
  final int since;
  final int? until;
  final int? afterSync;
  final String? afterId;
  const Position({
    required this.workspaceId,
    required this.kind,
    required this.since,
    this.until,
    this.afterSync,
    this.afterId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['workspace_id'] = Variable<String>(workspaceId);
    {
      map['kind'] = Variable<String>(
        $PositionsTable.$converterkind.toSql(kind),
      );
    }
    map['since'] = Variable<int>(since);
    if (!nullToAbsent || until != null) {
      map['until'] = Variable<int>(until);
    }
    if (!nullToAbsent || afterSync != null) {
      map['after_sync'] = Variable<int>(afterSync);
    }
    if (!nullToAbsent || afterId != null) {
      map['after_id'] = Variable<String>(afterId);
    }
    return map;
  }

  PositionsCompanion toCompanion(bool nullToAbsent) {
    return PositionsCompanion(
      workspaceId: Value(workspaceId),
      kind: Value(kind),
      since: Value(since),
      until: until == null && nullToAbsent
          ? const Value.absent()
          : Value(until),
      afterSync: afterSync == null && nullToAbsent
          ? const Value.absent()
          : Value(afterSync),
      afterId: afterId == null && nullToAbsent
          ? const Value.absent()
          : Value(afterId),
    );
  }

  factory Position.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Position(
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      kind: $PositionsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      since: serializer.fromJson<int>(json['since']),
      until: serializer.fromJson<int?>(json['until']),
      afterSync: serializer.fromJson<int?>(json['afterSync']),
      afterId: serializer.fromJson<String?>(json['afterId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'workspaceId': serializer.toJson<String>(workspaceId),
      'kind': serializer.toJson<String>(
        $PositionsTable.$converterkind.toJson(kind),
      ),
      'since': serializer.toJson<int>(since),
      'until': serializer.toJson<int?>(until),
      'afterSync': serializer.toJson<int?>(afterSync),
      'afterId': serializer.toJson<String?>(afterId),
    };
  }

  Position copyWith({
    String? workspaceId,
    SyncTable? kind,
    int? since,
    Value<int?> until = const Value.absent(),
    Value<int?> afterSync = const Value.absent(),
    Value<String?> afterId = const Value.absent(),
  }) => Position(
    workspaceId: workspaceId ?? this.workspaceId,
    kind: kind ?? this.kind,
    since: since ?? this.since,
    until: until.present ? until.value : this.until,
    afterSync: afterSync.present ? afterSync.value : this.afterSync,
    afterId: afterId.present ? afterId.value : this.afterId,
  );
  Position copyWithCompanion(PositionsCompanion data) {
    return Position(
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      kind: data.kind.present ? data.kind.value : this.kind,
      since: data.since.present ? data.since.value : this.since,
      until: data.until.present ? data.until.value : this.until,
      afterSync: data.afterSync.present ? data.afterSync.value : this.afterSync,
      afterId: data.afterId.present ? data.afterId.value : this.afterId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Position(')
          ..write('workspaceId: $workspaceId, ')
          ..write('kind: $kind, ')
          ..write('since: $since, ')
          ..write('until: $until, ')
          ..write('afterSync: $afterSync, ')
          ..write('afterId: $afterId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(workspaceId, kind, since, until, afterSync, afterId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Position &&
          other.workspaceId == this.workspaceId &&
          other.kind == this.kind &&
          other.since == this.since &&
          other.until == this.until &&
          other.afterSync == this.afterSync &&
          other.afterId == this.afterId);
}

class PositionsCompanion extends UpdateCompanion<Position> {
  final Value<String> workspaceId;
  final Value<SyncTable> kind;
  final Value<int> since;
  final Value<int?> until;
  final Value<int?> afterSync;
  final Value<String?> afterId;
  final Value<int> rowid;
  const PositionsCompanion({
    this.workspaceId = const Value.absent(),
    this.kind = const Value.absent(),
    this.since = const Value.absent(),
    this.until = const Value.absent(),
    this.afterSync = const Value.absent(),
    this.afterId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PositionsCompanion.insert({
    required String workspaceId,
    required SyncTable kind,
    required int since,
    this.until = const Value.absent(),
    this.afterSync = const Value.absent(),
    this.afterId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : workspaceId = Value(workspaceId),
       kind = Value(kind),
       since = Value(since);
  static Insertable<Position> custom({
    Expression<String>? workspaceId,
    Expression<String>? kind,
    Expression<int>? since,
    Expression<int>? until,
    Expression<int>? afterSync,
    Expression<String>? afterId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (kind != null) 'kind': kind,
      if (since != null) 'since': since,
      if (until != null) 'until': until,
      if (afterSync != null) 'after_sync': afterSync,
      if (afterId != null) 'after_id': afterId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PositionsCompanion copyWith({
    Value<String>? workspaceId,
    Value<SyncTable>? kind,
    Value<int>? since,
    Value<int?>? until,
    Value<int?>? afterSync,
    Value<String?>? afterId,
    Value<int>? rowid,
  }) {
    return PositionsCompanion(
      workspaceId: workspaceId ?? this.workspaceId,
      kind: kind ?? this.kind,
      since: since ?? this.since,
      until: until ?? this.until,
      afterSync: afterSync ?? this.afterSync,
      afterId: afterId ?? this.afterId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $PositionsTable.$converterkind.toSql(kind.value),
      );
    }
    if (since.present) {
      map['since'] = Variable<int>(since.value);
    }
    if (until.present) {
      map['until'] = Variable<int>(until.value);
    }
    if (afterSync.present) {
      map['after_sync'] = Variable<int>(afterSync.value);
    }
    if (afterId.present) {
      map['after_id'] = Variable<String>(afterId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PositionsCompanion(')
          ..write('workspaceId: $workspaceId, ')
          ..write('kind: $kind, ')
          ..write('since: $since, ')
          ..write('until: $until, ')
          ..write('afterSync: $afterSync, ')
          ..write('afterId: $afterId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalStore extends GeneratedDatabase {
  _$LocalStore(QueryExecutor e) : super(e);
  $LocalStoreManager get managers => $LocalStoreManager(this);
  late final $RecordsTable records = $RecordsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $PositionsTable positions = $PositionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    records,
    outbox,
    positions,
  ];
}

typedef $$RecordsTableCreateCompanionBuilder = RecordsCompanion Function({
  required SyncTable kind,
  required String id,
  required String workspaceId,
  Value<String?> server,
  required String shown,
  Value<int> rowid,
});
typedef $$RecordsTableUpdateCompanionBuilder = RecordsCompanion Function({
  Value<SyncTable> kind,
  Value<String> id,
  Value<String> workspaceId,
  Value<String?> server,
  Value<String> shown,
  Value<int> rowid,
});

class $$RecordsTableFilterComposer
    extends Composer<_$LocalStore, $RecordsTable> {
  $$RecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<SyncTable, SyncTable, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shown => $composableBuilder(
    column: $table.shown,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecordsTableOrderingComposer
    extends Composer<_$LocalStore, $RecordsTable> {
  $$RecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get server => $composableBuilder(
    column: $table.server,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shown => $composableBuilder(
    column: $table.shown,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecordsTableAnnotationComposer
    extends Composer<_$LocalStore, $RecordsTable> {
  $$RecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<SyncTable, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => column);

  GeneratedColumn<String> get shown =>
      $composableBuilder(column: $table.shown, builder: (column) => column);
}

class $$RecordsTableTableManager
    extends
        RootTableManager<
          _$LocalStore,
          $RecordsTable,
          Record,
          $$RecordsTableFilterComposer,
          $$RecordsTableOrderingComposer,
          $$RecordsTableAnnotationComposer,
          $$RecordsTableCreateCompanionBuilder,
          $$RecordsTableUpdateCompanionBuilder,
          (Record, BaseReferences<_$LocalStore, $RecordsTable, Record>),
          Record,
          PrefetchHooks Function()
        > {
  $$RecordsTableTableManager(_$LocalStore db, $RecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<SyncTable> kind = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String?> server = const Value.absent(),
                Value<String> shown = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecordsCompanion(
                kind: kind,
                id: id,
                workspaceId: workspaceId,
                server: server,
                shown: shown,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required SyncTable kind,
                required String id,
                required String workspaceId,
                Value<String?> server = const Value.absent(),
                required String shown,
                Value<int> rowid = const Value.absent(),
              }) => RecordsCompanion.insert(
                kind: kind,
                id: id,
                workspaceId: workspaceId,
                server: server,
                shown: shown,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecordsTable, Record>(table),
                  BaseReferences<_$LocalStore, $RecordsTable, Record>(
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

typedef $$RecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalStore,
      $RecordsTable,
      Record,
      $$RecordsTableFilterComposer,
      $$RecordsTableOrderingComposer,
      $$RecordsTableAnnotationComposer,
      $$RecordsTableCreateCompanionBuilder,
      $$RecordsTableUpdateCompanionBuilder,
      (Record, BaseReferences<_$LocalStore, $RecordsTable, Record>),
      Record,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  required String key,
  required String workspaceId,
  required SyncTable kind,
  required String recordId,
  required ChangeKind change,
  required String fields,
  required String seen,
  required DateTime madeAt,
  Value<bool> sent,
  Value<int> tries,
  Value<RefusalReason?> refusal,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> seq,
  Value<String> key,
  Value<String> workspaceId,
  Value<SyncTable> kind,
  Value<String> recordId,
  Value<ChangeKind> change,
  Value<String> fields,
  Value<String> seen,
  Value<DateTime> madeAt,
  Value<bool> sent,
  Value<int> tries,
  Value<RefusalReason?> refusal,
});

class $$OutboxTableFilterComposer extends Composer<_$LocalStore, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SyncTable, SyncTable, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChangeKind, ChangeKind, String> get change =>
      $composableBuilder(
        column: $table.change,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get fields => $composableBuilder(
    column: $table.fields,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seen => $composableBuilder(
    column: $table.seen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get madeAt => $composableBuilder(
    column: $table.madeAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RefusalReason?, RefusalReason, String>
  get refusal => $composableBuilder(
    column: $table.refusal,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$LocalStore, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get change => $composableBuilder(
    column: $table.change,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fields => $composableBuilder(
    column: $table.fields,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seen => $composableBuilder(
    column: $table.seen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get madeAt => $composableBuilder(
    column: $table.madeAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refusal => $composableBuilder(
    column: $table.refusal,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$LocalStore, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SyncTable, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChangeKind, String> get change =>
      $composableBuilder(column: $table.change, builder: (column) => column);

  GeneratedColumn<String> get fields =>
      $composableBuilder(column: $table.fields, builder: (column) => column);

  GeneratedColumn<String> get seen =>
      $composableBuilder(column: $table.seen, builder: (column) => column);

  GeneratedColumn<DateTime> get madeAt =>
      $composableBuilder(column: $table.madeAt, builder: (column) => column);

  GeneratedColumn<bool> get sent =>
      $composableBuilder(column: $table.sent, builder: (column) => column);

  GeneratedColumn<int> get tries =>
      $composableBuilder(column: $table.tries, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RefusalReason?, String> get refusal =>
      $composableBuilder(column: $table.refusal, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$LocalStore,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$LocalStore, $OutboxTable, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$LocalStore db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<SyncTable> kind = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<ChangeKind> change = const Value.absent(),
                Value<String> fields = const Value.absent(),
                Value<String> seen = const Value.absent(),
                Value<DateTime> madeAt = const Value.absent(),
                Value<bool> sent = const Value.absent(),
                Value<int> tries = const Value.absent(),
                Value<RefusalReason?> refusal = const Value.absent(),
              }) => OutboxCompanion(
                seq: seq,
                key: key,
                workspaceId: workspaceId,
                kind: kind,
                recordId: recordId,
                change: change,
                fields: fields,
                seen: seen,
                madeAt: madeAt,
                sent: sent,
                tries: tries,
                refusal: refusal,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String key,
                required String workspaceId,
                required SyncTable kind,
                required String recordId,
                required ChangeKind change,
                required String fields,
                required String seen,
                required DateTime madeAt,
                Value<bool> sent = const Value.absent(),
                Value<int> tries = const Value.absent(),
                Value<RefusalReason?> refusal = const Value.absent(),
              }) => OutboxCompanion.insert(
                seq: seq,
                key: key,
                workspaceId: workspaceId,
                kind: kind,
                recordId: recordId,
                change: change,
                fields: fields,
                seen: seen,
                madeAt: madeAt,
                sent: sent,
                tries: tries,
                refusal: refusal,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxData>(table),
                  BaseReferences<_$LocalStore, $OutboxTable, OutboxData>(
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

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalStore,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$LocalStore, $OutboxTable, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $$PositionsTableCreateCompanionBuilder = PositionsCompanion Function({
  required String workspaceId,
  required SyncTable kind,
  required int since,
  Value<int?> until,
  Value<int?> afterSync,
  Value<String?> afterId,
  Value<int> rowid,
});
typedef $$PositionsTableUpdateCompanionBuilder = PositionsCompanion Function({
  Value<String> workspaceId,
  Value<SyncTable> kind,
  Value<int> since,
  Value<int?> until,
  Value<int?> afterSync,
  Value<String?> afterId,
  Value<int> rowid,
});

class $$PositionsTableFilterComposer
    extends Composer<_$LocalStore, $PositionsTable> {
  $$PositionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SyncTable, SyncTable, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get since => $composableBuilder(
    column: $table.since,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get until => $composableBuilder(
    column: $table.until,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get afterSync => $composableBuilder(
    column: $table.afterSync,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get afterId => $composableBuilder(
    column: $table.afterId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PositionsTableOrderingComposer
    extends Composer<_$LocalStore, $PositionsTable> {
  $$PositionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get since => $composableBuilder(
    column: $table.since,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get until => $composableBuilder(
    column: $table.until,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get afterSync => $composableBuilder(
    column: $table.afterSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get afterId => $composableBuilder(
    column: $table.afterId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PositionsTableAnnotationComposer
    extends Composer<_$LocalStore, $PositionsTable> {
  $$PositionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SyncTable, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get since =>
      $composableBuilder(column: $table.since, builder: (column) => column);

  GeneratedColumn<int> get until =>
      $composableBuilder(column: $table.until, builder: (column) => column);

  GeneratedColumn<int> get afterSync =>
      $composableBuilder(column: $table.afterSync, builder: (column) => column);

  GeneratedColumn<String> get afterId =>
      $composableBuilder(column: $table.afterId, builder: (column) => column);
}

class $$PositionsTableTableManager
    extends
        RootTableManager<
          _$LocalStore,
          $PositionsTable,
          Position,
          $$PositionsTableFilterComposer,
          $$PositionsTableOrderingComposer,
          $$PositionsTableAnnotationComposer,
          $$PositionsTableCreateCompanionBuilder,
          $$PositionsTableUpdateCompanionBuilder,
          (Position, BaseReferences<_$LocalStore, $PositionsTable, Position>),
          Position,
          PrefetchHooks Function()
        > {
  $$PositionsTableTableManager(_$LocalStore db, $PositionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PositionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PositionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PositionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> workspaceId = const Value.absent(),
                Value<SyncTable> kind = const Value.absent(),
                Value<int> since = const Value.absent(),
                Value<int?> until = const Value.absent(),
                Value<int?> afterSync = const Value.absent(),
                Value<String?> afterId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PositionsCompanion(
                workspaceId: workspaceId,
                kind: kind,
                since: since,
                until: until,
                afterSync: afterSync,
                afterId: afterId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String workspaceId,
                required SyncTable kind,
                required int since,
                Value<int?> until = const Value.absent(),
                Value<int?> afterSync = const Value.absent(),
                Value<String?> afterId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PositionsCompanion.insert(
                workspaceId: workspaceId,
                kind: kind,
                since: since,
                until: until,
                afterSync: afterSync,
                afterId: afterId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PositionsTable, Position>(table),
                  BaseReferences<_$LocalStore, $PositionsTable, Position>(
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

typedef $$PositionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalStore,
      $PositionsTable,
      Position,
      $$PositionsTableFilterComposer,
      $$PositionsTableOrderingComposer,
      $$PositionsTableAnnotationComposer,
      $$PositionsTableCreateCompanionBuilder,
      $$PositionsTableUpdateCompanionBuilder,
      (Position, BaseReferences<_$LocalStore, $PositionsTable, Position>),
      Position,
      PrefetchHooks Function()
    >;

class $LocalStoreManager {
  final _$LocalStore _db;
  $LocalStoreManager(this._db);
  $$RecordsTableTableManager get records =>
      $$RecordsTableTableManager(_db, _db.records);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$PositionsTableTableManager get positions =>
      $$PositionsTableTableManager(_db, _db.positions);
}
