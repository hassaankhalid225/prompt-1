import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:uuid/uuid.dart';

part 'local_store.g.dart';

/// Every synced record, whatever its table. Keeping the fields as JSON means
/// a new field on the server needs no migration on the device.
class Records extends Table {
  @override
  String get tableName => 'records';

  TextColumn get kind => textEnum<SyncTable>()();
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();

  /// The record as the server last sent it. Null until it has been there.
  TextColumn get server => text().nullable()();

  /// What the screen shows: [server] with the waiting changes on top.
  TextColumn get shown => text()();

  @override
  Set<Column<Object>> get primaryKey => {kind, id};
}

/// Changes on their way to the server, in the order they were made.
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get key => text().unique()();
  TextColumn get workspaceId => text()();
  TextColumn get kind => textEnum<SyncTable>()();
  TextColumn get recordId => text()();
  TextColumn get change => textEnum<ChangeKind>()();
  TextColumn get fields => text()();
  TextColumn get seen => text()();
  DateTimeColumn get madeAt => dateTime()();

  /// True from just before the first time it is sent. From then on the server
  /// may know its key, so its content must not change any more.
  BoolColumn get sent => boolean().withDefault(const Constant(false))();
  IntColumn get tries => integer().withDefault(const Constant(0))();

  /// Set when the server refused it. It then waits for the person to decide.
  TextColumn get refusal => textEnum<RefusalReason>().nullable()();
}

/// Where the device is in fetching each table of each workspace.
class Positions extends Table {
  TextColumn get workspaceId => text()();
  TextColumn get kind => textEnum<SyncTable>()();
  IntColumn get since => integer()();
  IntColumn get until => integer().nullable()();
  IntColumn get afterSync => integer().nullable()();
  TextColumn get afterId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {workspaceId, kind};
}

/// A record as a screen reads it.
class LocalRecord {
  const LocalRecord({
    required this.id,
    required this.fields,
    required this.waiting,
  });

  final String id;
  final Map<String, Object?> fields;

  /// Has a change that has not reached the server: "Waiting to sync".
  final bool waiting;
}

/// A change that has not been sent, with the title of the lead it is about.
class WaitingChange {
  const WaitingChange(this.entry, this.title);

  final OutboxData entry;
  final String title;
}

/// A conflict notice with the record it is about.
class LocalConflict {
  const LocalConflict({
    required this.id,
    required this.fields,
    required this.record,
    required this.title,
  });

  final String id;
  final Map<String, Object?> fields;

  /// As it is now, also when it is deleted. Null when it is not on the device.
  final Map<String, Object?>? record;

  /// The title of the lead.
  final String title;
}

/// How much is still to be sent.
class OutboxCount {
  const OutboxCount({required this.waiting, required this.problems});

  final int waiting;

  /// Refused changes, and changes that failed [LocalStore.triesForProblem]
  /// times.
  final int problems;
}

/// The database on the device. A change is written to the record and to the
/// outbox in one step, so the screen and what will be sent never disagree.
/// Each account has its own database.
@DriftDatabase(tables: [Records, Outbox, Positions])
class LocalStore extends _$LocalStore {
  LocalStore(super.e, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const triesForProblem = 5;
  static const _uuid = Uuid();

  final DateTime Function() _now;

  @override
  int get schemaVersion => 1;

  // Reading ----------------------------------------------------------------

  /// The records of a table, without deleted ones.
  Stream<List<LocalRecord>> watch(String workspaceId, SyncTable table) =>
      customSelect(
        'select r.id, r.shown, exists (select 1 from outbox o '
        'where o.kind = r.kind and o.record_id = r.id) as waiting '
        'from records r where r.workspace_id = ? and r.kind = ? '
        r"and json_extract(r.shown, '$.deleted_at') is null order by r.id",
        variables: [Variable(workspaceId), Variable(table.name)],
        readsFrom: {records, outbox},
      ).watch().map(
        (rows) => [
          for (final row in rows)
            LocalRecord(
              id: row.read('id'),
              fields: _decode(row.read('shown')),
              waiting: row.read('waiting'),
            ),
        ],
      );

  Stream<OutboxCount> watchCount(String workspaceId) =>
      customSelect(
        'select count(*) as all_of_them, '
        'count(*) filter (where refusal is not null or tries >= $triesForProblem) as problems '
        "from outbox where workspace_id = ? and kind <> 'conflicts'",
        variables: [Variable(workspaceId)],
        readsFrom: {outbox},
      ).watchSingle().map((row) {
        final problems = row.read<int>('problems');
        return OutboxCount(
          waiting: row.read<int>('all_of_them') - problems,
          problems: problems,
        );
      });

  /// Everything not sent, oldest first, for the sync details.
  Stream<List<OutboxData>> watchOutbox(String workspaceId) =>
      (select(outbox)
            ..where((entry) => entry.workspaceId.equals(workspaceId))
            ..orderBy([(entry) => OrderingTerm(expression: entry.seq)]))
          .watch();

  /// How many changes have not been sent.
  Future<int> countUnsent(String workspaceId) async =>
      (await (select(outbox)..where(
                (entry) => entry.workspaceId.equals(workspaceId) & _byPerson,
              ))
              .get())
          .length;

  /// Closing a notice is sent too, but it is no work that could be lost.
  Expression<bool> get _byPerson =>
      outbox.kind.equalsValue(SyncTable.conflicts).not();

  /// Everything not sent, with the title of the lead each change is about.
  Stream<List<WaitingChange>> watchChanges(String workspaceId) =>
      customSelect(
        'select o.*, coalesce( '
        r"json_extract(r.shown, '$.title'), "
        r"json_extract(o.fields, '$.title'), "
        r"(select json_extract(l.shown, '$.title') from records l "
        "where l.kind = 'leads' and l.id = "
        r"coalesce(json_extract(r.shown, '$.lead_id'), "
        r"json_extract(o.fields, '$.lead_id'), "
        r"json_extract(o.fields, '$.draft_id'), "
        r"json_extract(r.shown, '$.draft_id'), o.record_id) "
        r"), json_extract(r.shown, '$.name'), '') as lead_title "
        'from outbox o left join records r '
        'on r.kind = o.kind and r.id = o.record_id '
        "where o.workspace_id = ? and o.kind <> 'conflicts' order by o.seq",
        variables: [Variable(workspaceId)],
        readsFrom: {outbox, records},
      ).watch().asyncMap(
        (rows) async => [
          for (final row in rows)
            WaitingChange(await outbox.mapFromRow(row), row.read('lead_title')),
        ],
      );

  /// The conflict notices, newest first.
  Stream<List<LocalConflict>> watchConflicts(String workspaceId) =>
      customSelect(
        'select c.id, c.shown, r.shown as record, '
        r"coalesce(json_extract(r.shown, '$.title'), "
        r"(select json_extract(l.shown, '$.title') from records l "
        r"where l.kind = 'leads' and l.id = json_extract(r.shown, '$.lead_id') "
        "), '') as title from records c left join records r "
        r"on r.kind = json_extract(c.shown, '$.record_table') "
        r"and r.id = json_extract(c.shown, '$.record_id') "
        "where c.workspace_id = ? and c.kind = 'conflicts' "
        r"order by json_extract(c.shown, '$.created_at') desc",
        variables: [Variable(workspaceId)],
        readsFrom: {records},
      ).watch().map(
        (rows) => [
          for (final row in rows)
            LocalConflict(
              id: row.read('id'),
              fields: _decode(row.read('shown')),
              record: switch (row.readNullable<String>('record')) {
                final record? => _decode(record),
                null => null,
              },
              title: row.read('title'),
            ),
        ],
      );

  /// Whether every record of a table has been on this device once. Before
  /// that, an empty list does not mean that there is nothing.
  Stream<bool> watchLoaded(String workspaceId, SyncTable table) =>
      (select(positions)..where(
            (p) =>
                p.workspaceId.equals(workspaceId) & p.kind.equalsValue(table),
          ))
          .watchSingleOrNull()
          .map((p) => p != null && p.since > 0);

  // Changing ---------------------------------------------------------------

  /// Makes a record on the device and returns its id.
  Future<String> insertRecord(
    String workspaceId,
    SyncTable table,
    Map<String, Object?> fields, {
    String? withId,
  }) async {
    final id = withId ?? _uuid.v7();
    await transaction(() async {
      await _enqueue(workspaceId, table, id, ChangeKind.insert, fields, {});
      await _show(table, id, workspaceId);
    });
    return id;
  }

  /// Edits the record with this id, or makes it when there is none.
  Future<void> putRecord(
    String workspaceId,
    SyncTable table,
    String id,
    Map<String, Object?> fields,
  ) => transaction(() async {
    if (await _record(table, id).getSingleOrNull() == null) {
      await insertRecord(workspaceId, table, fields, withId: id);
    } else {
      await updateRecord(table, id, fields);
    }
  });

  /// Whether a change of this record waits to be sent.
  Future<bool> isWaiting(SyncTable table, String id) async =>
      (await (select(outbox)
                ..where(
                  (e) => e.kind.equalsValue(table) & e.recordId.equals(id),
                )
                ..limit(1))
              .get())
          .isNotEmpty;

  Future<void> updateRecord(
    SyncTable table,
    String id,
    Map<String, Object?> fields,
  ) => transaction(() async {
    final record = await _record(table, id).getSingle();
    // Only the newest entry may take more fields; an older one would put this
    // change before one that was made earlier.
    final last =
        await (select(outbox)
              ..where((e) => e.kind.equalsValue(table) & e.recordId.equals(id))
              ..orderBy([
                (e) => OrderingTerm(expression: e.seq, mode: OrderingMode.desc),
              ])
              ..limit(1))
            .getSingleOrNull();
    final versions = _versions(record.server);
    final seen = {for (final field in fields.keys) field: versions[field] ?? 0};
    // A record is not made as a deleted one: the deletion is its own change.
    final deletesNew =
        last?.change == ChangeKind.insert && fields.containsKey('deleted_at');
    if (last != null &&
        last.change == ChangeKind.update &&
        last.refusal == RefusalReason.valueNotAllowed &&
        fields.keys.any(_decode(last.fields).containsKey)) {
      // The person puts right what the server did not take. It goes again as
      // one change, under a new key.
      await _write(
        last.seq,
        _freshTry.copyWith(
          fields: Value(jsonEncode({..._decode(last.fields), ...fields})),
        ),
      );
    } else if (last != null &&
        !last.sent &&
        last.refusal == null &&
        !deletesNew &&
        !await _pointsAhead(record.workspaceId, last.seq, fields)) {
      await (update(outbox)..where((e) => e.seq.equals(last.seq))).write(
        OutboxCompanion(
          fields: Value(jsonEncode({..._decode(last.fields), ...fields})),
          // The first version seen counts: that is the value being replaced.
          seen: Value(jsonEncode({...seen, ..._decode(last.seen)})),
        ),
      );
    } else {
      await _enqueue(
        record.workspaceId,
        table,
        id,
        ChangeKind.update,
        fields,
        seen,
      );
    }
    await _show(table, id, record.workspaceId);
  });

  /// Whether a change names a record that is only made after [seq]. It must be
  /// sent after that record, so it cannot join the earlier change.
  Future<bool> _pointsAhead(
    String workspaceId,
    int seq,
    Map<String, Object?> fields,
  ) async {
    final ids = [
      for (final MapEntry(:key, :value) in fields.entries)
        if (key.endsWith('_id') && value is String) value,
    ];
    if (ids.isEmpty) return false;
    final made =
        await (select(outbox)
              ..where(
                (e) =>
                    e.workspaceId.equals(workspaceId) &
                    e.seq.isBiggerThanValue(seq) &
                    e.recordId.isIn(ids) &
                    e.change.equalsValue(ChangeKind.insert),
              )
              ..limit(1))
            .get();
    return made.isNotEmpty;
  }

  /// Deleting keeps the record, so it can be undone here and on the server.
  Future<void> deleteRecord(SyncTable table, String id) =>
      updateRecord(table, id, {'deleted_at': _now().toUtc().toIso8601String()});

  /// Drops a change, because the person chose to. A new record takes with it
  /// what belongs to it. Returns what [putBack] needs to undo this.
  Future<List<OutboxData>> discard(int seq) => transaction(() async {
    final entry = await (select(
      outbox,
    )..where((e) => e.seq.equals(seq))).getSingleOrNull();
    // It was sent in the meantime.
    if (entry == null) return const [];
    var dropped = [entry];
    if (entry.change == ChangeKind.insert) {
      final all = await (select(
        outbox,
      )..where((e) => e.workspaceId.equals(entry.workspaceId))).get();
      // Its notes, tasks and people, its draft and the versions of that.
      final parts = {
        for (final e in all)
          if (e.change == ChangeKind.insert)
            if (_decode(e.fields) case final fields
                when fields['lead_id'] == entry.recordId ||
                    (e.kind != SyncTable.leads &&
                        fields['client_id'] == entry.recordId) ||
                    fields['draft_id'] == entry.recordId)
              e.recordId,
      };
      dropped = [
        for (final e in all)
          if (e.recordId == entry.recordId || parts.contains(e.recordId)) e,
      ];
    }
    await (delete(
      outbox,
    )..where((e) => e.seq.isIn([for (final e in dropped) e.seq]))).go();
    for (final e in dropped) {
      await _show(e.kind, e.recordId, e.workspaceId);
    }
    return dropped;
  });

  Future<void> putBack(List<OutboxData> dropped) => transaction(() async {
    for (final entry in dropped) {
      await into(outbox).insert(entry);
      await _show(entry.kind, entry.recordId, entry.workspaceId);
    }
  });

  /// Removes everything, at sign-out.
  Future<void> wipe() => transaction(() async {
    await delete(outbox).go();
    await delete(records).go();
    await delete(positions).go();
  });

  /// Removes everything of a workspace the person is no longer in.
  Future<void> forget(String workspaceId) => transaction(() async {
    await (delete(
      outbox,
    )..where((e) => e.workspaceId.equals(workspaceId))).go();
    await (delete(
      records,
    )..where((r) => r.workspaceId.equals(workspaceId))).go();
    await (delete(
      positions,
    )..where((p) => p.workspaceId.equals(workspaceId))).go();
  });

  /// Sends a refused change again. The server remembers its answer to the old
  /// key, so it gets a new one.
  Future<void> tryAgain(int seq) => transaction(() async {
    final entry = await (select(
      outbox,
    )..where((e) => e.seq.equals(seq))).getSingle();
    if (entry.refusal == null) return;
    await _write(seq, _freshTry);
    await _show(entry.kind, entry.recordId, entry.workspaceId);
  });

  // For the sync engine ----------------------------------------------------

  /// The next changes to send: in order, at most one for each record, so an
  /// edit always knows what became of the edit before it. Marks them as sent.
  Future<List<OutboxData>> takeBatch(
    String workspaceId, {
    int size = 50,
    Set<int> except = const {},
  }) => transaction(() async {
    final entries =
        await (select(outbox)
              ..where((e) => e.workspaceId.equals(workspaceId))
              ..orderBy([(e) => OrderingTerm(expression: e.seq)]))
            .get();
    final batch = <OutboxData>[];
    final held = <(SyncTable, String)>{};
    for (final entry in entries) {
      if (batch.length == size) break;
      final record = (entry.kind, entry.recordId);
      if (entry.refusal != null) {
        // Nothing can be edited that the server refused to make.
        if (entry.change == ChangeKind.insert) held.add(record);
        continue;
      }
      if (!held.add(record) || except.contains(entry.seq)) continue;
      batch.add(entry);
    }
    await (update(outbox)
          ..where((e) => e.seq.isIn([for (final e in batch) e.seq])))
        .write(const OutboxCompanion(sent: Value(true)));
    return batch;
  });

  Future<void> countFailedTry(List<OutboxData> batch) => transaction(() async {
    for (final entry in batch) {
      await (update(outbox)..where((e) => e.seq.equals(entry.seq))).write(
        OutboxCompanion(tries: Value(entry.tries + 1)),
      );
    }
  });

  Future<void> takeAnswer(OutboxData entry, ChangeAnswer answer) =>
      transaction(() async {
        final record = answer.record;
        if (record != null) await _keep(entry.kind, record);
        if (answer.refusal != null) {
          await (update(outbox)..where((e) => e.seq.equals(entry.seq))).write(
            OutboxCompanion(refusal: Value(answer.refusal)),
          );
        } else {
          await (delete(outbox)..where((e) => e.seq.equals(entry.seq))).go();
          await _raiseSeen(entry, _versionsOf(record ?? const {}));
        }
        await _show(entry.kind, entry.recordId, entry.workspaceId);
      });

  /// Later edits of the same fields were made on top of [applied], so they
  /// have seen the version it got. Without this a person would be told that
  /// they are in conflict with themselves.
  Future<void> _raiseSeen(OutboxData applied, Map<String, int> versions) async {
    final later =
        await (select(outbox)..where(
              (e) =>
                  e.kind.equalsValue(applied.kind) &
                  e.recordId.equals(applied.recordId) &
                  e.sent.equals(false),
            ))
            .get();
    final written = _decode(applied.fields).keys.toSet();
    for (final entry in later) {
      final seen = {
        for (final MapEntry(:key, :value) in _decode(entry.seen).entries)
          key: written.contains(key) ? versions[key] ?? value : value,
      };
      await (update(outbox)..where((e) => e.seq.equals(entry.seq))).write(
        OutboxCompanion(seen: Value(jsonEncode(seen))),
      );
    }
  }

  Future<PullPosition> position(String workspaceId, SyncTable table) async {
    final row =
        await (select(positions)..where(
              (p) =>
                  p.workspaceId.equals(workspaceId) & p.kind.equalsValue(table),
            ))
            .getSingleOrNull();
    return row == null ? const PullPosition() : _placeOf(row);
  }

  /// Where this device is in each of [tables], read in one go.
  Future<Map<SyncTable, PullPosition>> positionsOf(
    String workspaceId,
    List<SyncTable> tables,
  ) async {
    final rows = await (select(
      positions,
    )..where((p) => p.workspaceId.equals(workspaceId))).get();
    final held = {for (final row in rows) row.kind: _placeOf(row)};
    return {
      for (final table in tables) table: held[table] ?? const PullPosition(),
    };
  }

  static PullPosition _placeOf(Position row) => PullPosition(
    since: row.since,
    until: row.until,
    afterSync: row.afterSync,
    afterId: row.afterId,
  );

  /// Stores one page of each table and returns the tables that have more.
  Future<List<SyncTable>> takePages(
    String workspaceId,
    Map<SyncTable, PullPosition> wanted,
    List<PullPage> pages,
  ) => transaction(() async {
    final more = <SyncTable>[];
    for (final (i, MapEntry(key: table, value: from))
        in wanted.entries.indexed) {
      final page = pages[i];
      if (page.until < from.since) {
        // The server moved to another database and its numbers started again.
        await forgetPosition(workspaceId, table);
        more.add(table);
        continue;
      }
      // Nothing new: the old position still says what is on the device.
      if (page.rows.isEmpty && from.since > 0 && from.until == null) continue;
      await takePage(workspaceId, table, from, page);
      if (page.more) more.add(table);
    }
    return more;
  });

  /// Stores a page and the new position in one step, so an interrupted fetch
  /// goes on where it stopped.
  Future<void> takePage(
    String workspaceId,
    SyncTable table,
    PullPosition from,
    PullPage page,
  ) => transaction(() async {
    for (final row in page.rows) {
      await _keep(table, row);
      await _show(table, row['id']! as String, workspaceId);
    }
    final last = page.rows.lastOrNull;
    await into(positions).insertOnConflictUpdate(
      page.more && last != null
          ? PositionsCompanion.insert(
              workspaceId: workspaceId,
              kind: table,
              since: from.since,
              until: Value(page.until),
              afterSync: Value(last['sync_id']! as int),
              afterId: Value(last['id']! as String),
            )
          : PositionsCompanion.insert(
              workspaceId: workspaceId,
              kind: table,
              since: page.until,
              until: const Value(null),
              afterSync: const Value(null),
              afterId: const Value(null),
            ),
    );
  });

  /// Start this table again from nothing. Records and changes stay.
  Future<void> forgetPosition(String workspaceId, SyncTable table) =>
      (delete(positions)..where(
            (p) =>
                p.workspaceId.equals(workspaceId) & p.kind.equalsValue(table),
          ))
          .go();

  // Inside -----------------------------------------------------------------

  Selectable<Record> _record(SyncTable table, String id) =>
      select(records)
        ..where((r) => r.kind.equalsValue(table) & r.id.equals(id));

  Future<void> _write(int seq, OutboxCompanion fields) =>
      (update(outbox)..where((e) => e.seq.equals(seq))).write(fields);

  static OutboxCompanion get _freshTry => OutboxCompanion(
    key: Value(_uuid.v4()),
    sent: const Value(false),
    tries: const Value(0),
    refusal: const Value(null),
  );

  Future<void> _enqueue(
    String workspaceId,
    SyncTable table,
    String id,
    ChangeKind change,
    Map<String, Object?> fields,
    Map<String, int> seen,
  ) => into(outbox).insert(
    OutboxCompanion.insert(
      key: _uuid.v4(),
      workspaceId: workspaceId,
      kind: table,
      recordId: id,
      change: change,
      fields: jsonEncode(fields),
      seen: jsonEncode(seen),
      madeAt: _now(),
    ),
  );

  /// Keeps the server's copy, unless the device already has a newer one: an
  /// answer and a page can arrive in either order.
  Future<void> _keep(SyncTable table, Map<String, Object?> row) async {
    final id = row['id']! as String;
    final held = (await _record(table, id).getSingleOrNull())?.server;
    if (held != null &&
        (_decode(held)['version']! as int) > (row['version']! as int)) {
      return;
    }
    final json = jsonEncode(row);
    await into(records).insertOnConflictUpdate(
      RecordsCompanion.insert(
        kind: table,
        id: id,
        workspaceId: row['workspace_id']! as String,
        server: Value(json),
        shown: json,
      ),
    );
  }

  /// Works out what the screen shows for one record.
  Future<void> _show(SyncTable table, String id, String workspaceId) async {
    final server = (await _record(table, id).getSingleOrNull())?.server;
    final changes =
        await (select(outbox)
              ..where(
                (e) =>
                    e.kind.equalsValue(table) &
                    e.recordId.equals(id) &
                    e.refusal.isNull(),
              )
              ..orderBy([(e) => OrderingTerm(expression: e.seq)]))
            .get();
    if (server == null &&
        changes.every((entry) => entry.change != ChangeKind.insert)) {
      // The server refused to make it, or the person dropped it.
      await (delete(
        records,
      )..where((r) => r.kind.equalsValue(table) & r.id.equals(id))).go();
      return;
    }
    final shown = server != null
        ? _decode(server)
        : <String, Object?>{
            'id': id,
            'workspace_id': workspaceId,
            'created_at': changes.first.madeAt.toUtc().toIso8601String(),
          };
    for (final entry in changes) {
      shown.addAll(_decode(entry.fields));
    }
    await into(records).insertOnConflictUpdate(
      RecordsCompanion.insert(
        kind: table,
        id: id,
        workspaceId: workspaceId,
        server: Value(server),
        shown: jsonEncode(shown),
      ),
    );
  }

  static Map<String, Object?> _decode(String json) =>
      jsonDecode(json) as Map<String, Object?>;

  static Map<String, int> _versions(String? server) =>
      server == null ? const {} : _versionsOf(_decode(server));

  static Map<String, int> _versionsOf(Map<String, Object?> record) => {
    for (final MapEntry(:key, :value)
        in (record['versions'] as Map<String, Object?>? ?? const {}).entries)
      key: (value! as Map<String, Object?>)['v']! as int,
  };
}

extension OutboxEntryToSend on OutboxData {
  OutgoingChange toChange() => OutgoingChange(
    key: key,
    kind: change,
    table: kind,
    recordId: recordId,
    workspaceId: workspaceId,
    fields: jsonDecode(fields) as Map<String, Object?>,
    seen: (jsonDecode(seen) as Map<String, Object?>).cast<String, int>(),
    madeAt: madeAt,
  );
}
