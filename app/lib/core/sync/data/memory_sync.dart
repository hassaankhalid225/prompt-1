import 'dart:async';
import 'dart:convert';

import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:uuid/uuid.dart';

/// What the server holds, for several people: for tests, and for a build with
/// sample accounts. Follows the same rules as supabase/migrations;
/// test/sync/sync_rules.dart is run against both.
class MemoryBackend {
  final Map<SyncTable, Map<String, Map<String, Object?>>> tables = {
    for (final table in SyncTable.values) table: {},
  };
  final Map<String, ChangeAnswer> answers = {};
  int clock = 1;

  /// The names of the people, by their id.
  final Map<String, String> names = {};
  final StreamController<String> _signs = StreamController.broadcast();

  MemoryServer signIn(String person) => MemoryServer(this, person);
}

/// One person's connection to a [MemoryBackend].
class MemoryServer implements SyncServer {
  MemoryServer(this.backend, this.person);

  final MemoryBackend backend;
  final String person;

  /// Thrown by the next calls, one each.
  final List<SyncFailure> failBefore = [];

  /// Thrown after the next pushes were applied: the answer got lost.
  final List<SyncFailure> failAfterPush = [];
  bool offline = false;

  /// Changes with this title break the server.
  String? poison;
  final List<List<OutgoingChange>> pushes = [];
  int pageSize = 500;

  void _call() {
    if (offline) throw const NoConnection();
    if (failBefore.isNotEmpty) throw failBefore.removeAt(0);
  }

  @override
  Future<List<ChangeAnswer>> push(List<OutgoingChange> changes) async {
    pushes.add(changes);
    _call();
    if (poison != null && changes.any((c) => c.fields['title'] == poison)) {
      throw const ServerTrouble();
    }
    final result = [
      for (final change in changes)
        backend.answers.putIfAbsent(change.key, () => _apply(change)),
    ];
    if (failAfterPush.isNotEmpty) throw failAfterPush.removeAt(0);
    return result;
  }

  ChangeAnswer _apply(OutgoingChange change) {
    ChangeAnswer refuse(RefusalReason reason, [Map<String, Object?>? record]) =>
        ChangeAnswer(key: change.key, refusal: reason, record: record);
    final table = backend.tables[change.table]!;
    final present = table[change.recordId];
    if (change.fields['title'] == '') {
      return refuse(RefusalReason.valueNotAllowed);
    }
    if (change.kind == ChangeKind.update) {
      if (present == null) return refuse(RefusalReason.noPermission);
      if (change.table == SyncTable.conflicts &&
          present['account_id'] != person) {
        return refuse(RefusalReason.noPermission);
      }
      if (present['deleted_at'] != null &&
          !change.fields.containsKey('deleted_at')) {
        return refuse(RefusalReason.recordDeleted, present);
      }
    }
    final version = (present?['version'] as int? ?? 0) + 1;
    final versions = {...?present?['versions'] as Map<String, Object?>?};
    final conflicts = <String>[];
    final now = DateTime.now().toUtc().toIso8601String();
    for (final MapEntry(key: field, :value) in change.fields.entries) {
      if (present != null && _same(present[field], value)) continue;
      final held = (versions[field] as Map<String, Object?>?)?['v'] as int?;
      if (present != null &&
          field != 'deleted_at' &&
          change.table != SyncTable.conflicts &&
          (held ?? 0) > (change.seen[field] ?? 0)) {
        conflicts.add(field);
      }
      versions[field] = {'v': version, 'by': person, 'at': now};
    }
    final record = <String, Object?>{
      'deleted_at': null,
      'created_at': now,
      'created_by': person,
      ...?present,
      ...change.fields,
      'id': change.recordId,
      'workspace_id': change.workspaceId,
      'version': version,
      'versions': versions,
      'sync_id': backend.clock++,
    };
    table[change.recordId] = record;
    _noteConflicts(change, present, record, conflicts);
    backend._signs.add(change.workspaceId);
    return ChangeAnswer(
      key: change.key,
      record: jsonDecode(jsonEncode(record)) as Map<String, Object?>,
      conflicts: conflicts,
    );
  }

  static bool _same(Object? a, Object? b) =>
      a == b || (a is! num && jsonEncode(a) == jsonEncode(b));

  /// Fields that no person writes as such, so nobody is told about them.
  static const _silent = {
    'field_sources', 'doubts', 'needs_details', 'cleared_flags', //
    'timeline_stated', 'deliverables_stated', 'marketplace_from',
    'client_signals', 'budget_kind', 'budget_max_minor', 'posted_at',
  };

  void _noteConflicts(
    OutgoingChange change,
    Map<String, Object?>? before,
    Map<String, Object?> after,
    List<String> fields,
  ) {
    Object? held(Map<String, Object?> record, String field) => field == 'value'
        ? {'minor': record['value_minor'], 'currency': record['value_currency']}
        : record[field];
    final noted = <String>{};
    for (final name in fields) {
      final field = name.startsWith('value_') ? 'value' : name;
      if (_silent.contains(field) || !noted.add(field)) continue;
      final last =
          (before!['versions']! as Map<String, Object?>)[name]!
              as Map<String, Object?>;
      final loser = last['by']! as String;
      for (final account in {person, loser}) {
        final id = const Uuid().v4();
        backend.tables[SyncTable.conflicts]![id] = {
          'id': id,
          'workspace_id': change.workspaceId,
          'account_id': account,
          'record_table': change.table.name,
          'record_id': change.recordId,
          'field': field,
          'lost_value': held(before, field),
          'lost_by': loser,
          'lost_name': backend.names[loser],
          'lost_at': last['at'],
          'kept_value': held(after, field),
          'kept_by': person,
          'kept_name': backend.names[person],
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'closed_at': null,
          'version': 1,
          'versions': <String, Object?>{},
          'sync_id': backend.clock++,
        };
      }
    }
  }

  @override
  Stream<void> changes(String workspaceId) => backend._signs.stream.where(
    (changed) => changed == workspaceId && !offline,
  );

  @override
  Future<PullPage> pull(
    String workspaceId,
    SyncTable table,
    PullPosition position,
  ) async {
    _call();
    final until = position.until ?? backend.clock;
    final rows =
        backend.tables[table]!.values.where((row) {
          final id = row['sync_id']! as int;
          return row['workspace_id'] == workspaceId &&
              (table != SyncTable.conflicts || row['account_id'] == person) &&
              id >= position.since &&
              id < until &&
              id > (position.afterSync ?? -1);
        }).toList()..sort(
          (a, b) => (a['sync_id']! as int).compareTo(b['sync_id']! as int),
        );
    final page = rows.take(pageSize).toList();
    return PullPage(until: until, rows: page, more: page.length == pageSize);
  }
}
