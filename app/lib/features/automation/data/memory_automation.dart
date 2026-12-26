import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:uuid/uuid.dart';

/// The rules of supabase/migrations/20270101000009_automations.sql in memory,
/// for the demo, for tests and for a build with sample accounts.
///
/// It runs while the app is open only: what comes after a wait, a quiet lead
/// and a late task need a server that runs all the time.
class MemoryAutomation implements AutomationServer {
  MemoryAutomation(this._backend, this._rows, this._mail) {
    _backend.watchers.add(_changed);
    _backend.serverWatchers.add(_paperMoved);
    _mail
      ..onStart = started
      ..onReply = (message) {
        _fire(StartKind.replied, message, '${message['id']}', const {});
        _tell(message, 'replied', '${message['other_name']}');
      };
  }

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final MemoryMail _mail;
  final Set<String> _ran = {};

  Iterable<Json> _all(SyncTable table) =>
      _backend.tables[table]!.values.where((r) => r['deleted_at'] == null);
  void _write(SyncTable table, String id, Object? workspace, Json fields) =>
      _backend.serverWrites(table, id, '$workspace', fields);
  String _add(SyncTable table, Object? workspace, Json fields) {
    final id = const Uuid().v4();
    _write(table, id, workspace, fields);
    return id;
  }

  Json? _autopilot(Object? workspace) => _rows.tables['autopilot']
      ?.where((w) => w['workspace_id'] == workspace)
      .firstOrNull;

  void _changed(SyncTable table, Json? before, Json after) {
    if (table == SyncTable.leads) {
      if (before == null) {
        return _fire(StartKind.leadCaptured, after, '${after['id']}', const {});
      }
      final ends = const {'won', 'lost', 'dismissed'}.contains(after['stage']);
      if (ends || after['deleted_at'] != null) {
        _answer((a) => a['lead_id'] == after['id'], 'gone');
      }
      if (before['stage'] != after['stage']) {
        _fire(
          StartKind.stageChanged,
          after,
          '${after['id']}:${after['stage']}:${after['version']}',
          {'from': before['stage'], 'to': after['stage']},
        );
      }
    } else if (table == SyncTable.messages &&
        before == null &&
        after['direction'] == 'loggedIn') {
      _fire(StartKind.replied, after, '${after['id']}', const {});
    }
  }

  void _paperMoved(SyncTable table, Json? before, Json after) {
    if (table != SyncTable.papers ||
        before == null ||
        before['status'] == after['status']) {
      return;
    }
    final kind = switch ((after['kind'], after['status'])) {
      ('proposal', 'accepted') => StartKind.proposalAccepted,
      ('contract', 'complete') => StartKind.contractSigned,
      ('invoice', 'sent') when before['status'] == 'draft' =>
        StartKind.invoiceSent,
      ('invoice', 'paid') => StartKind.invoicePaid,
      ('invoice', 'overdue') => StartKind.invoiceOverdue,
      _ => null,
    };
    if (kind != null) _fire(kind, after, '${after['id']}', const {});
  }

  void _answer(bool Function(Json approval) test, String state) {
    for (final a in _all(SyncTable.approvals).toList()) {
      if (a['state'] == 'waiting' && test(a)) {
        _write(SyncTable.approvals, '${a['id']}', a['workspace_id'], {
          'state': state,
        });
      }
    }
  }

  @override
  Future<void> noteScores(String workspaceId, List<Json> scores) async {
    for (final score in scores) {
      final lead = _backend.tables[SyncTable.leads]!['${score['id']}'];
      if (lead == null || lead['workspace_id'] != workspaceId) continue;
      final band = lead['band'];
      _write(SyncTable.leads, '${lead['id']}', workspaceId, {
        'score': score['score'],
        'band': score['band'],
      });
      final now = _backend.tables[SyncTable.leads]!['${score['id']}']!;
      if (band != now['band']) {
        _fire(StartKind.bandReached, now, '${now['id']}:${now['band']}', {
          'band': now['band'],
        });
      }
      final line = _autopilot(workspaceId)?['dismiss_below'] as int?;
      if (line != null &&
          now['stage'] == 'fresh' &&
          (now['score']! as int) < line) {
        _fire(StartKind.belowLine, now, '${now['id']}', const {});
      }
    }
  }

  /// What was there before the demo began is not news.
  void learn() {
    for (final lead in _all(SyncTable.leads)) {
      for (final band in ['cold', 'mild', 'warm', 'hot']) {
        _ran.add('bandReached:${lead['id']}:$band');
      }
    }
  }

  void _fire(StartKind kind, Json record, String cause, Json facts) {
    final workspace = record['workspace_id'];
    final autopilot = _autopilot(workspace);
    if (autopilot?['level'] == 'manual' || autopilot?['paused_at'] != null) {
      return;
    }
    if (_ran.contains('${kind.name}:$cause')) return;
    _ran.add('${kind.name}:$cause');
    final isLead = record.containsKey('stage');
    final leadId = isLead ? record['id'] : record['lead_id'];
    for (final row in _all(SyncTable.automations).toList()) {
      final automation = Automation('${row['id']}', row);
      if (row['workspace_id'] != workspace ||
          !automation.isOn ||
          automation.start != kind ||
          automation.trigger.entries.any(
            (e) =>
                e.key != 'kind' && e.key != 'days' && facts[e.key] != e.value,
          )) {
        continue;
      }
      _run(automation, workspace, leadId, record['client_id']);
    }
  }

  bool _meets(Automation automation, Json? lead, Json? client) {
    for (final condition in automation.conditions) {
      final wanted = (condition['in']! as List).toSet();
      final ok = switch (condition['field']) {
        'stage' => wanted.contains(lead?['stage']),
        'band' => wanted.contains(lead?['band']),
        'direct' => wanted.contains(
          (lead?['marketplace'] ?? client?['marketplace']) == null
              ? 'yes'
              : 'no',
        ),
        'client' => wanted.contains(client == null ? 'new' : 'returning'),
        'tag' => [
          ...?lead?['tags'] as List?,
          ...?client?['tags'] as List?,
        ].any(wanted.contains),
        _ => false,
      };
      if (!ok) return false;
    }
    return true;
  }

  void _run(
    Automation automation,
    Object? workspace,
    Object? leadId,
    Object? clientOf,
  ) {
    final leads = _backend.tables[SyncTable.leads]!;
    Json? lead() => leads['$leadId'];
    final clientId = clientOf ?? lead()?['client_id'];
    final client = _backend.tables[SyncTable.clients]!['$clientId'];
    if (!_meets(automation, lead(), client)) return;
    final contact = _all(SyncTable.contacts)
        .where((c) => c['client_id'] == clientId)
        .firstOrNull;
    final person =
        '${lead()?['client_name'] ?? contact?['name'] ?? client?['name'] ?? ''}';
    final email = lead()?['client_email'] ?? contact?['email'];
    final onRecord = {
      'workspace_id': workspace,
      'lead_id': leadId,
      'client_id': leadId == null ? clientId : null,
    };
    String words(Object? text) => _mail.fill('$text', onRecord, person);
    void did(String what, Json facts, [Json? undo]) =>
        _add(SyncTable.activity, workspace, {
          ...onRecord,
          'what': what,
          'facts': facts,
          'by_kind': 'automation',
          'by_name': automation.name,
          'undo': undo,
          'undone_at': null,
        });
    void setLead(Json fields) =>
        _write(SyncTable.leads, '$leadId', workspace, fields);

    for (final step in automation.steps) {
      final stage = lead()?['stage'];
      switch (ActionKind.values.asNameMap()[step['kind']]) {
        case ActionKind.wait || null:
          return;
        case ActionKind.onlyIf:
          if (stage != step['stage']) return;
        case ActionKind.task:
          final title = words(step['title']);
          final due = DateTime.now().add(
            Duration(days: step['days'] as int? ?? 0),
          );
          final id = _add(SyncTable.tasks, workspace, {
            ...onRecord,
            'title': title,
            'due_on': due.toIso8601String().substring(0, 10),
            'next_step': false,
          });
          did('taskMade', {'title': title}, {'task': id});
        case ActionKind.notify:
          _tell(onRecord, 'words', words(step['text']));
        case ActionKind.tag:
          final tags = [...?lead()?['tags'] as List?];
          if (lead() == null || tags.contains(step['tag'])) break;
          setLead({
            'tags': [...tags, step['tag']],
          });
          did(
            'tagged',
            {'title': lead()!['title'], 'tag': step['tag']},
            {'tag': step['tag']},
          );
        case ActionKind.stage || ActionKind.dismiss:
          final dismiss = step['kind'] == 'dismiss';
          final to = dismiss ? 'dismissed' : step['to'];
          if (stage == to ||
              const {null, 'won', 'lost', 'dismissed'}.contains(stage) ||
              (dismiss && stage != 'fresh')) {
            break;
          }
          setLead({
            'stage': to,
            'stage_at': DateTime.now().toUtc().toIso8601String(),
          });
          did(
            dismiss ? 'dismissed' : 'moved',
            {'title': lead()!['title'], 'stage': to, 'score': lead()!['score']},
            {'stage': stage, 'from': to},
          );
        case ActionKind.webhook:
          // The demo and the tests send nothing.
          break;
        case ActionKind.sequence:
          _follow(automation, step, onRecord, '${email ?? ''}', person, did);
      }
    }
  }

  void _follow(
    Automation automation,
    Json step,
    Json onRecord,
    String email,
    String person,
    void Function(String what, Json facts) did,
  ) {
    final workspace = onRecord['workspace_id'];
    final sequence =
        _backend.tables[SyncTable.sequences]!['${step['sequence']}'];
    bool same(Json row) =>
        (row['lead_id'] ?? row['client_id']) ==
        (onRecord['lead_id'] ?? onRecord['client_id']);
    if (sequence == null ||
        sequence['deleted_at'] != null ||
        sequence['is_on'] != true ||
        email.isEmpty ||
        _mail.marketplaceOf(onRecord) != null ||
        _all(SyncTable.enrolments)
            .any((e) => same(e) && Enrolment('${e['id']}', e).isGoing) ||
        _all(SyncTable.approvals).any(
          (a) =>
              same(a) &&
              a['state'] == 'waiting' &&
              a['subject_id'] == sequence['id'],
        )) {
      return;
    }
    _add(SyncTable.approvals, workspace, {
      ...onRecord,
      'kind': 'startSequence',
      'subject_id': sequence['id'],
      'title': sequence['name'],
      'automation_id': automation.id,
      'made_by': automation.name,
      'state': 'waiting',
    });
    did('asked', {'title': sequence['name'], 'name': person});
    _tell(onRecord, 'approval', '${sequence['name']}');
  }

  void _tell(Json record, String kind, String words) {
    final off = _rows.tables['accounts']?.firstOrNull?['notices_off'] as List?;
    if (off?.contains(kind) ?? false) return;
    _add(SyncTable.notices, record['workspace_id'], {
      'kind': kind,
      'words': words,
      'lead_id': record['lead_id'],
      'client_id': record['client_id'],
      'read_at': null,
    });
  }

  /// A sequence that was started answers the question to start it.
  void started(Json enrolment) => _answer(
    (a) =>
        a['kind'] == 'startSequence' &&
        (a['lead_id'] ?? a['client_id']) ==
            (enrolment['lead_id'] ?? enrolment['client_id']),
    'done',
  );

  @override
  Future<bool> undo(String doneId) async {
    final done = _backend.tables[SyncTable.activity]![doneId];
    final undo = done?['undo'] as Json?;
    if (done == null || undo == null || done['undone_at'] != null) return false;
    final workspace = done['workspace_id'];
    final lead = _backend.tables[SyncTable.leads]!['${done['lead_id']}'];
    final now = DateTime.now().toUtc().toIso8601String();
    if (undo['task'] case final String id) {
      final task = _backend.tables[SyncTable.tasks]![id];
      if (task?['done_at'] != null || task?['deleted_at'] != null) return false;
      _write(SyncTable.tasks, id, workspace, {'deleted_at': now});
    } else if (undo['tag'] case final tag?) {
      final tags = [...?lead?['tags'] as List?];
      if (!tags.remove(tag)) return false;
      _write(SyncTable.leads, '${lead!['id']}', workspace, {'tags': tags});
    } else {
      if (lead?['stage'] != undo['from']) return false;
      _write(SyncTable.leads, '${lead!['id']}', workspace, {
        'stage': undo['stage'],
        'stage_at': now,
      });
    }
    _write(SyncTable.activity, doneId, workspace, {'undone_at': now});
    return true;
  }
}
