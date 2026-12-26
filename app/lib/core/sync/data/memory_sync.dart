import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:tapish/core/sync/domain/starter_mail.dart';
import 'package:tapish/core/sync/domain/starter_texts.dart';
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

  /// Workspaces that have their starter texts.
  final Set<String> _started = {};

  /// Told of each change by a person, with the record before and after it.
  final List<
    void Function(
      SyncTable table,
      Map<String, Object?>? before,
      Map<String, Object?> after,
    )
  >
  watchers = [];

  /// The same for what the server itself writes.
  final List<
    void Function(
      SyncTable table,
      Map<String, Object?>? before,
      Map<String, Object?> after,
    )
  >
  serverWatchers = [];

  void _start(String workspaceId) {
    if (!_started.add(workspaceId)) return;
    restoreStarters(workspaceId);
    final followUp = tables[SyncTable.sequences]!.values.firstWhere(
      (q) =>
          q['workspace_id'] == workspaceId && q['starter'] == 'afterProposal',
    );
    for (final (key, name, trigger, step) in builtInAutomations) {
      serverWrites(SyncTable.automations, '$workspaceId-$key', workspaceId, {
        'name': name,
        'built_in': key,
        'is_on': true,
        'trigger': trigger,
        'conditions': const <Object?>[],
        'steps': [
          {
            'id': '1',
            ...step,
            if (step['kind'] == 'sequence') 'sequence': followUp['id'],
          },
        ],
      });
    }
  }

  /// Adds each starter text that is not there as it was.
  void restoreStarters(String workspaceId) {
    void add(SyncTable table, Map<String, Object?> fields) {
      final there = tables[table]!.values.any(
        (held) =>
            held['workspace_id'] == workspaceId &&
            held['starter'] == fields['starter'] &&
            held['deleted_at'] == null &&
            (held['version'] == 1 || table == SyncTable.sequences),
      );
      if (there) return;
      final id = const Uuid().v4();
      tables[table]![id] = {
        'id': id,
        'workspace_id': workspaceId,
        'deleted_at': null,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'version': 1,
        'versions': <String, Object?>{},
        ...fields,
        'sync_id': clock++,
      };
    }

    for (final item in starterTexts) {
      add(SyncTable.templates, {'shared': true, ...item.toFields()});
    }
    for (final (starter, name, subject, body) in starterEmails) {
      add(SyncTable.templates, {
        'shared': true,
        'kind': 'email',
        'starter': starter,
        'name': name,
        'subject': subject,
        'body': body,
        'tags': const <String>[],
      });
    }
    for (final (starter, name, target, steps) in starterSequences) {
      add(SyncTable.sequences, {
        'starter': starter,
        'name': name,
        'target': target,
        'is_on': true,
        'send_at': '10:00',
        'steps': stepsOf(steps),
      });
    }
  }

  /// Writes what only the server may write into a record.
  void serverWrites(
    SyncTable table,
    String id,
    String workspaceId,
    Map<String, Object?> fields,
  ) {
    final held = tables[table]![id];
    final now = DateTime.now().toUtc().toIso8601String();
    final version = (held?['version'] as int? ?? 0) + 1;
    tables[table]![id] = {
      'id': id,
      'workspace_id': workspaceId,
      'deleted_at': null,
      'created_at': now,
      ...?held,
      ...fields,
      'version': version,
      'versions': {
        ...?held?['versions'] as Map<String, Object?>?,
        for (final field in fields.keys)
          field: {'v': version, 'by': null, 'at': now},
      },
      'sync_id': clock++,
    };
    _keepFacts(table, held, tables[table]![id]!);
    for (final watch in serverWatchers) {
      watch(table, held, tables[table]![id]!);
    }
    _signs.add(workspaceId);
  }

  /// What the reports need to know of a lead, as the database keeps it:
  /// "keep_facts" and "keep_reply" there.
  void _keepFacts(
    SyncTable table,
    Map<String, Object?>? before,
    Map<String, Object?> record,
  ) {
    if (table == SyncTable.messages) {
      final lead = tables[SyncTable.leads]![record['lead_id']];
      final at = record['happened_at'] as String?;
      final held = lead?['replied_at'] as String?;
      if (lead != null &&
          at != null &&
          const {'in', 'loggedIn'}.contains(record['direction']) &&
          record['automatic_reply'] != true &&
          record['junk'] != true &&
          lead['stage'] != 'fresh' &&
          (held == null || held.compareTo(at) > 0)) {
        lead['replied_at'] = at;
      }
      return;
    }
    // A record that comes with its facts keeps them.
    if (table != SyncTable.leads ||
        (before == null && record['furthest'] != null) ||
        (before != null && before['stage'] == record['stage'])) {
      return;
    }
    final stage = record['stage'] as String? ?? 'fresh';
    if (stage == 'fresh') {
      record.addAll({
        'contacted_at': null,
        'replied_at': null,
        'furthest': 'fresh',
        'decided_score': null,
      });
      return;
    }
    const ranks = {
      'contacted': 1, 'lost': 1, 'proposalSent': 2, 'negotiating': 3, //
      'won': 4,
    };
    int rank(Object? of) => ranks[of] ?? 0;
    final at = record['stage_at'] ?? DateTime.now().toUtc().toIso8601String();
    record['decided_score'] ??= record['score'];
    if (stage != 'lost' && rank(stage) > rank(record['furthest'])) {
      record['furthest'] = stage;
    }
    if (stage != 'lost' && rank(stage) >= 1) record['contacted_at'] ??= at;
    if (rank(stage) >= 3) record['replied_at'] ??= at;
  }

  /// The next number for a version of this draft.
  int nextNumber(String draftId) =>
      1 +
      tables[SyncTable.draftVersions]!.values
          .where((v) => v['draft_id'] == draftId)
          .fold(0, (top, v) => max(top, v['number'] as int? ?? 0));

  /// Whether a paragraph is by the AI and was checked is what the server
  /// knows of it, whatever a device says.
  Object? _marked(String draftId, Object? paragraphs) {
    final known = <Object?, Map<String, Object?>>{};
    for (final record in [
      ...tables[SyncTable.draftVersions]!.values.where(
        (v) => v['draft_id'] == draftId,
      ),
      ?tables[SyncTable.drafts]![draftId],
    ]) {
      for (final p
          in (record['paragraphs'] as List? ?? const [])
              .cast<Map<String, Object?>>()) {
        if (p['ai'] == true) known[p['id']] = p;
      }
    }
    return [
      for (final p in (paragraphs! as List).cast<Map<String, Object?>>())
        {
          ...p,
          'ai': known[p['id']]?['ai'] ?? false,
          'checked': known[p['id']]?['checked'] ?? false,
        },
    ];
  }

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
    if ((change.fields['title'] == '' && change.table != SyncTable.papers) ||
        change.fields['name'] == '') {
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
    final fields = {...change.fields};
    if (change.table == SyncTable.messages &&
        !const {
          null, 'draft', 'review', 'notSent', 'logged', //
        }.contains(present?['status'])) {
      return refuse(RefusalReason.noPermission);
    }
    if (change.table == SyncTable.papers &&
        !const {null, 'draft'}.contains(present?['status']) &&
        fields.keys.any((f) => f != 'project_id' && f != 'reminders')) {
      return refuse(RefusalReason.valueNotAllowed);
    }
    if (fields['other_email'] case final String email) {
      fields['other_email'] = email.trim().toLowerCase();
    }
    final isDraft = change.table == SyncTable.drafts;
    final isVersion = change.table == SyncTable.draftVersions;
    if ((isDraft || isVersion) && fields['paragraphs'] != null) {
      final draftId = isDraft ? change.recordId : '${fields['draft_id']}';
      fields['paragraphs'] = backend._marked(draftId, fields['paragraphs']);
      if (isVersion) {
        fields['number'] = backend.nextNumber(draftId);
        fields['words'] = [
          for (final p
              in (fields['paragraphs']! as List).cast<Map<String, Object?>>())
            ...RegExp(r'\S+').allMatches(p['text']! as String),
        ].length;
      }
    }
    if (isDraft) fields['lead_id'] = change.recordId;
    final version = (present?['version'] as int? ?? 0) + 1;
    final versions = {...?present?['versions'] as Map<String, Object?>?};
    final conflicts = <String>[];
    final now = DateTime.now().toUtc().toIso8601String();
    for (final MapEntry(key: field, :value) in fields.entries) {
      if (present != null && _same(present[field], value)) continue;
      final held = (versions[field] as Map<String, Object?>?)?['v'] as int?;
      if (present != null &&
          field != 'deleted_at' &&
          change.table != SyncTable.conflicts &&
          // Nobody wrote a value without a name.
          ((versions[field] as Map<String, Object?>?)?['by'] != null ||
              isDraft) &&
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
      ...fields,
      'id': change.recordId,
      'workspace_id': change.workspaceId,
      'version': version,
      'versions': versions,
      'sync_id': backend.clock++,
    };
    if (_breaksRule(change.table, record)) {
      return refuse(RefusalReason.valueNotAllowed);
    }
    table[change.recordId] = record;
    backend._keepFacts(change.table, present, record);
    if (isDraft) {
      if (conflicts.contains('paragraphs') &&
          (present!['paragraphs'] as List? ?? const []).isNotEmpty) {
        backend.serverWrites(
          SyncTable.draftVersions,
          const Uuid().v4(),
          change.workspaceId,
          {
            'draft_id': change.recordId,
            'number': backend.nextNumber(change.recordId),
            'made': 'kept',
            'paragraphs': present['paragraphs'],
            'made_at': now,
          },
        );
      }
    } else if (!const {
      SyncTable.draftVersions, SyncTable.templates, SyncTable.messages, //
      SyncTable.suppressions, SyncTable.sequences, SyncTable.automations, //
      SyncTable.approvals, SyncTable.notices, SyncTable.busyTimes, //
      SyncTable.payments, SyncTable.timeEntries, SyncTable.papers, //
      SyncTable.projects, SyncTable.schedules, SyncTable.costs, //
      SyncTable.chats, SyncTable.chatMessages, SyncTable.chatCards, //
    }.contains(change.table)) {
      _noteConflicts(change, present, record, conflicts);
    }
    for (final watch in backend.watchers) {
      watch(change.table, present, record);
    }
    backend._signs.add(change.workspaceId);
    return ChangeAnswer(
      key: change.key,
      record: jsonDecode(jsonEncode(record)) as Map<String, Object?>,
      conflicts: conflicts,
    );
  }

  /// The rules between fields and records that the database checks.
  bool _breaksRule(SyncTable table, Map<String, Object?> record) {
    bool has(String field) => record[field] != null;
    bool missing(String field, SyncTable of) =>
        has(field) && !backend.tables[of]!.containsKey(record[field]);
    if (missing('client_id', SyncTable.clients) ||
        missing('lead_id', SyncTable.leads) ||
        missing('won_from', SyncTable.leads)) {
      return true;
    }
    return switch (table) {
      SyncTable.tasks =>
        (has('lead_id') && has('client_id')) ||
            (has('due_at') && !(has('due_on') && has('time_zone'))) ||
            (has('repeats') && !(has('due_on') && has('series_start'))) ||
            (record['next_step'] == true && !has('lead_id')),
      SyncTable.clients =>
        has('hourly_minor') != has('hourly_currency') ||
            (has('deleted_at') &&
                backend.tables[SyncTable.leads]!.values.any(
                  (lead) =>
                      lead['client_id'] == record['id'] &&
                      lead['deleted_at'] == null,
                )),
      SyncTable.leads => has('won_minor') != has('won_currency'),
      SyncTable.messages =>
        has('lead_id') == has('client_id') ||
            !const {
              'draft', 'review', 'notSent', 'logged', //
            }.contains(record['status']),
      SyncTable.enrolments ||
      SyncTable.activity ||
      SyncTable.bookings ||
      SyncTable.paperEvents => true,
      SyncTable.papers =>
        has('deleted_at') && record['kind'] == 'invoice' && has('number'),
      SyncTable.payments => _badPayment(record),
      SyncTable.timeEntries =>
        has('ended_at') &&
            DateTime.parse('${record['ended_at']}')
                .isBefore(DateTime.parse('${record['started_at']}')),
      SyncTable.busyTimes =>
        !has('deleted_at') &&
            !DateTime.parse('${record['ends_at']}')
                .isAfter(DateTime.parse('${record['starts_at']}')),
      SyncTable.approvals => !const {
        'done',
        'skipped',
      }.contains(record['state']),
      // One that ships with the app only has a switch.
      SyncTable.automations =>
        has('built_in') &&
            '${record['name']}' !=
                builtInAutomations
                    .firstWhere((a) => a.$1 == record['built_in'])
                    .$2,
      SyncTable.sequences => backend.tables[table]!.values.any(
        (other) =>
            other['id'] != record['id'] &&
            other['workspace_id'] == record['workspace_id'] &&
            other['deleted_at'] == null &&
            !has('deleted_at') &&
            '${other['name']}'.toLowerCase() ==
                '${record['name']}'.toLowerCase(),
      ),
      _ => false,
    };
  }

  /// No money comes in for a draft, and no more goes back than came in.
  bool _badPayment(Map<String, Object?> payment) {
    final paper = backend.tables[SyncTable.papers]![payment['paper_id']];
    if (paper == null ||
        paper['kind'] != 'invoice' ||
        const {'draft', 'void'}.contains(paper['status'])) {
      return true;
    }
    var got = 0;
    var off = 0;
    for (final other in backend.tables[SyncTable.payments]!.values) {
      if (other['paper_id'] != payment['paper_id'] ||
          other['id'] == payment['id'] ||
          other['deleted_at'] != null) {
        continue;
      }
      final minor = (other['minor']! as num).toInt();
      switch (other['kind']) {
        case 'refund':
          got -= minor;
        case 'writeOff':
          off += minor;
        case _:
          got += minor;
      }
    }
    final minor = (payment['minor']! as num).toInt();
    final due = (paper['due_minor'] as num? ?? 0).toInt();
    return payment['deleted_at'] == null &&
        (minor < 1 ||
            payment['kind'] == 'refund' && minor > got ||
            payment['kind'] == 'writeOff' &&
                (got <= 0 || minor > due - got - off));
  }

  static bool _same(Object? a, Object? b) =>
      a == b || (a is! num && jsonEncode(a) == jsonEncode(b));

  /// Fields that no person writes as such, so nobody is told about them.
  static const _silent = {
    'field_sources', 'doubts', 'needs_details', 'cleared_flags', //
    'timeline_stated', 'deliverables_stated', 'marketplace_from',
    'client_signals', 'budget_kind', 'budget_max_minor', 'posted_at', 'no_ai',
    'stage_at', 'closed_at', 'snoozed_until', 'client_id', 'close_note',
    'won_minor', 'won_currency', 'lost_reason', 'next_step', 'series_start',
    'time_zone', 'is_primary', 'gets_invoices', 'done_at', 'cancelled',
    'archived_at', 'do_not_contact_at', 'hourly_minor', 'hourly_currency',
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
  Future<List<PullPage>> pull(
    String workspaceId,
    Map<SyncTable, PullPosition> wanted,
  ) async {
    _call();
    backend._start(workspaceId);
    return [
      for (final MapEntry(:key, :value) in wanted.entries)
        _page(workspaceId, key, value),
    ];
  }

  PullPage _page(String workspaceId, SyncTable table, PullPosition position) {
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
