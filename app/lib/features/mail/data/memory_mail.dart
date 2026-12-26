import 'dart:async';

import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:uuid/uuid.dart';

typedef _Row = Map<String, Object?>;

/// The rules of supabase/migrations/20261231000008_mail_and_sequences.sql in
/// memory, for the demo, for tests and for a build with sample accounts.
/// Nothing leaves it: its emails are marked as simulated.
///
/// Every time is taken as UTC here; the database counts days and hours where
/// the client is.
class MemoryMail implements MailServer {
  MemoryMail(this._backend, this._rows, {this._now = DateTime.now}) {
    _backend.watchers.add(_changed);
  }

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final DateTime Function() _now;

  /// Told of each reply, and of each start of a sequence.
  void Function(Map<String, Object?> message)? onReply;
  void Function(Map<String, Object?> enrolment)? onStart;

  static const _undo = Duration(seconds: 10);
  static const _most = 100;
  static const _mostFirst = 5;

  /// Addresses that somebody reviewed a whole email to, and those that wrote.
  final Set<String> _known = {};
  final Set<String> _wrote = {};

  /// Somebody at this address answered a document.
  void heardFrom(String email) => _wrote.add(email);

  Iterable<_Row> _all(SyncTable table) =>
      _backend.tables[table]!.values.where((r) => r['deleted_at'] == null);
  _Row? _get(SyncTable table, Object? id) => _backend.tables[table]![id];

  void _write(SyncTable table, String id, String workspace, _Row fields) =>
      _backend.serverWrites(table, id, workspace, fields);

  _Row? _workspace(String id) =>
      _rows.tables['workspaces']?.where((w) => w['id'] == id).firstOrNull;
  _Row? _autopilot(String id) => _rows.tables['autopilot']
      ?.where((w) => w['workspace_id'] == id)
      .firstOrNull;
  String get _name =>
      _rows.tables['accounts']?.firstOrNull?['name'] as String? ?? '';

  // Stopping -----------------------------------------------------------------

  void _stopWhere(bool Function(_Row enrolment) test, String why) {
    for (final e in _all(SyncTable.enrolments).toList()) {
      if (!Enrolment(e['id']! as String, e).isGoing || !test(e)) continue;
      final workspace = e['workspace_id']! as String;
      _write(SyncTable.enrolments, e['id']! as String, workspace, {
        'state': 'stopped',
        'reason': why,
        'next_at': null,
      });
      _cancelWhere((m) => m['enrolment_id'] == e['id'], alsoReview: true);
    }
  }

  void _cancelWhere(
    bool Function(_Row message) test, {
    bool alsoReview = false,
  }) {
    for (final m in _all(SyncTable.messages).toList()) {
      final waits =
          m['status'] == 'queued' || (alsoReview && m['status'] == 'review');
      if (waits && test(m)) {
        _write(
          SyncTable.messages,
          m['id']! as String,
          m['workspace_id']! as String,
          {'status': 'cancelled', 'send_at': null, 'held': null},
        );
      }
    }
  }

  /// What the triggers of the database do.
  void _changed(SyncTable table, _Row? before, _Row after) {
    bool turned(String field) => before?[field] == null && after[field] != null;
    final id = after['id'];
    switch (table) {
      case SyncTable.leads:
        final ended = before?['stage'] == after['stage']
            ? null
            : const {
                'won': 'leadWon', 'lost': 'leadLost', //
                'dismissed': 'leadDismissed',
              }[after['stage']];
        final why = turned('deleted_at') ? 'recordDeleted' : ended;
        if (why != null) {
          _stopWhere((e) => e['lead_id'] == id, why);
          if (why != 'leadWon') _cancelWhere((m) => m['lead_id'] == id);
        }
      case SyncTable.clients:
        final why = turned('deleted_at')
            ? 'recordDeleted'
            : turned('do_not_contact_at')
            ? 'doNotContact'
            : turned('archived_at')
            ? 'clientArchived'
            : null;
        if (why != null) _stopWhere((e) => e['client_id'] == id, why);
        if (why == 'recordDeleted' || why == 'doNotContact') {
          _cancelWhere((m) => m['client_id'] == id);
        }
      case SyncTable.messages:
        if (before != null || after['status'] != 'logged') return;
        if (after['direction'] == 'loggedIn') {
          _stopWhere(
            (e) =>
                (e['lead_id'] ?? e['client_id']) ==
                (after['lead_id'] ?? after['client_id']),
            'markedReplied',
          );
        } else {
          _contacted(after['lead_id'], after['happened_at']);
        }
      case SyncTable.suppressions:
        if (before != null) return;
        _stopWhere((e) => e['email'] == after['email'], 'doNotContact');
        _cancelWhere((m) => m['other_email'] == after['email']);
      case SyncTable.sequences:
        if (before != null && turned('deleted_at')) {
          _stopWhere((e) => e['sequence_id'] == id, 'sequenceDeleted');
        }
      case _:
    }
  }

  void _contacted(Object? leadId, Object? at) {
    final lead = _get(SyncTable.leads, leadId);
    if (lead == null || lead['stage'] != 'fresh') return;
    _write(
      SyncTable.leads,
      lead['id']! as String,
      lead['workspace_id']! as String,
      {
        'stage': 'contacted',
        'stage_at': at ?? _now().toUtc().toIso8601String(),
      },
    );
  }

  // Looking ------------------------------------------------------------------

  String? _blocked(String email) {
    for (final s in _all(SyncTable.suppressions)) {
      if (s['email'] == email) return s['reason'] as String? ?? 'doNotContact';
    }
    for (final p in _all(SyncTable.contacts)) {
      if (p['email'] == email &&
          _get(SyncTable.clients, p['client_id'])?['do_not_contact_at'] !=
              null) {
        return 'doNotContact';
      }
    }
    return null;
  }

  String? marketplaceOf(Map<String, Object?> record) =>
      _marketplace(record['lead_id'], record['client_id']);

  String? _marketplace(Object? leadId, Object? clientId) {
    final lead = _get(SyncTable.leads, leadId);
    return (lead?['marketplace'] ??
            _get(
              SyncTable.clients,
              clientId ?? lead?['client_id'],
            )?['marketplace'])
        as String?;
  }

  static bool _isEmail(String text) =>
      RegExp(r'^[^@\s<>,;:"]+@[^@\s<>,;:"]+\.[^@\s<>,;:".]+$').hasMatch(text);

  int _sentToday(String workspace, {bool first = false}) {
    final today = _now().toUtc();
    return _all(SyncTable.messages).where((m) {
      final at = DateTime.parse(
        '${m['send_at'] ?? m['happened_at'] ?? m['created_at']}',
      ).toUtc();
      return m['workspace_id'] == workspace &&
          m['direction'] == 'out' &&
          const {
            'queued', 'sending', 'sent', 'delivered', 'delayed', //
            'bounced', 'complained',
          }.contains(m['status']) &&
          (!first || m['is_first'] == true) &&
          at.year == today.year &&
          at.month == today.month &&
          at.day == today.day;
    }).length;
  }

  _Row _look(String workspace, Object? leadId, Object? clientId, String email) {
    final lead = _get(SyncTable.leads, leadId);
    return {
      'known': _known.contains(email),
      'wrote': _wrote.contains(email),
      'enquiry':
          const {'form', 'booking', 'email'}.contains(lead?['source']) &&
          '${lead?['client_email']}'.toLowerCase() == email,
      'blocked': _blocked(email),
      'marketplace': _marketplace(leadId, clientId),
      'postal': '${_workspace(workspace)?['address'] ?? ''}'.trim().isNotEmpty,
      'today': _sentToday(workspace),
      'limit': _most,
      'first_today': _sentToday(workspace, first: true),
      'first_limit': _mostFirst,
    };
  }

  /// Fills in what is known. What is not stays as it is.
  String fill(String text, Map<String, Object?> record, String person) {
    String plain(Object? value) =>
        '${value ?? ''}'.replaceAll(RegExp(r'[<>{}\[\]\n\r]'), '').trim();
    final lead = _get(SyncTable.leads, record['lead_id']);
    final client = _get(SyncTable.clients, record['client_id']);
    final values = {
      'client.name': plain(person),
      'client.first_name': plain(person).split(' ').first,
      'client.company': plain(
        lead?['client_company'] ??
            client?['company'] ??
            (client?['kind'] == 'company' ? client!['name'] : null),
      ),
      'lead.title': plain(lead?['title']),
      'my.name': _name,
      'my.first_name': _name.split(' ').first,
      'my.business_name': plain(
        _workspace('${record['workspace_id']}')?['name'],
      ),
    };
    return text.replaceAllMapped(RegExp(r'\{\{\s*([a-z_.]+)\s*\}\}'), (match) {
      final value = values[match[1]] ?? '';
      return value.isEmpty ? match[0]! : value;
    });
  }

  static String? _gap(String text) => text.contains('[[')
      ? 'fillIn'
      : RegExp(r'\{\{\s*[a-z_.]+\s*\}\}').hasMatch(text)
      ? 'missing'
      : null;

  // Sending ------------------------------------------------------------------

  @override
  Future<MailState> state(String workspaceId) async => MailState({
    'address': '${_workspace(workspaceId)?['name'] ?? 'studio'}'
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-'),
    'today': _sentToday(workspaceId),
    'limit': _most,
  }, simulated: true);

  @override
  Future<MailAnswer> send(
    String messageId, {
    bool confirmed = false,
    WriteReason? why,
    DateTime? at,
  }) async {
    final m = _get(SyncTable.messages, messageId);
    if (m == null || m['deleted_at'] != null) {
      return MailAnswer.refused('gone');
    }
    if (const {
      'queued',
      'sending',
      'sent',
      'delivered',
    }.contains(m['status'])) {
      return MailAnswer({'ok': true, 'send_at': m['send_at']});
    }
    if (!Message(messageId, m).isOpen) return MailAnswer.refused('gone');
    final email = '${m['other_email'] ?? ''}';
    if (!_isEmail(email)) return MailAnswer.refused('noAddress');
    if ('${m['subject'] ?? ''}'.trim().isEmpty) {
      return MailAnswer.refused('noSubject');
    }
    if ('${m['body'] ?? ''}'.trim().isEmpty) {
      return MailAnswer.refused('noMessage');
    }
    final now = _now();
    if (at != null && at.isBefore(now)) {
      return MailAnswer.refused('badTime');
    }
    final person = '${m['other_name'] ?? ''}';
    final subject = fill('${m['subject']}', m, person);
    final body = fill('${m['body']}', m, person);
    if (_gap('$subject $body') case final gap?) return MailAnswer.refused(gap);
    final workspace = m['workspace_id']! as String;
    final json = _look(workspace, m['lead_id'], m['client_id'], email);
    final look = AddressLook(json);
    MailAnswer refuse(String reason) => MailAnswer.refused(reason, json);
    if (look.marketplace != null) return refuse('marketplace');
    if (look.blocked case final reason?
        when reason != 'unsubscribed' || m['enrolment_id'] != null) {
      return refuse('blocked');
    }
    if (look.today >= look.limit) return refuse('dailyLimit');
    if (!look.hasPostal && (m['enrolment_id'] != null || !look.wrote)) {
      return refuse('noPostalAddress');
    }
    if (look.isFirst && json['first_today']! as int >= look.firstLimit) {
      return refuse('firstLimit');
    }
    if (!look.known && !confirmed) return refuse('review');
    if (look.isFirst && why == null) return refuse('why');
    final due = at ?? now.add(_undo);
    final reviewed = m['status'] == 'review';
    _write(SyncTable.messages, messageId, workspace, {
      'status': 'queued',
      'send_at': due.toUtc().toIso8601String(),
      'subject': subject,
      'body': body,
      'how': reviewed ? 'approved' : 'hand',
      'is_first': look.isFirst,
      'reason': look.isFirst ? why?.name : null,
    });
    if (reviewed && m['enrolment_id'] != null) {
      _after('${m['enrolment_id']}', m['step']! as int, 'approved', due);
    }
    _wakeAt(due);
    return MailAnswer({'ok': true, 'send_at': due.toUtc().toIso8601String()});
  }

  @override
  Future<bool> stop(String messageId) async {
    final m = _get(SyncTable.messages, messageId);
    if (m == null || m['status'] != 'queued') return false;
    _write(SyncTable.messages, messageId, m['workspace_id']! as String, {
      'status': m['how'] == 'hand' ? 'draft' : 'cancelled',
      'send_at': null,
      'is_first': false,
    });
    return true;
  }

  @override
  Future<bool> skip(String messageId) async {
    final m = _get(SyncTable.messages, messageId);
    if (m == null || m['status'] != 'review') return false;
    _write(SyncTable.messages, messageId, m['workspace_id']! as String, {
      'status': 'cancelled',
    });
    _after('${m['enrolment_id']}', m['step']! as int, 'skipped', _now());
    return true;
  }

  // Sequences ----------------------------------------------------------------

  ({Set<int> days, int opens, int closes}) _hours(String workspace) {
    final rules = _autopilot(workspace);
    int minutes(Object? text, int usual) {
      final parts = '${text ?? ''}'.split(':').map(int.tryParse).toList();
      return parts.length < 2 ? usual : parts[0]! * 60 + parts[1]!;
    }

    return (
      days: (rules?['days'] as List<Object?>? ?? const [1, 2, 3, 4, 5])
          .cast<int>()
          .toSet(),
      opens: minutes(rules?['opens'], 8 * 60),
      closes: minutes(rules?['closes'], 18 * 60),
    );
  }

  /// "10:00" on the first day after [days] days that is not quiet.
  DateTime _dayAfter(String workspace, DateTime from, int days, String clock) {
    final hours = _hours(workspace);
    var day = DateTime.utc(from.year, from.month, from.day + days);
    while (!hours.days.contains(day.weekday)) {
      day = DateTime.utc(day.year, day.month, day.day + 1);
    }
    final [h, m, ...] = clock.split(':').map(int.parse).toList();
    final wanted = h * 60 + m;
    return day.add(
      Duration(
        minutes: wanted >= hours.opens && wanted < hours.closes
            ? wanted
            : hours.opens,
      ),
    );
  }

  _Row _plan(SequenceStart start) {
    final s = _get(SyncTable.sequences, start.sequenceId);
    if (s == null || s['deleted_at'] != null || s['is_on'] != true) {
      return {'refused': 'off'};
    }
    final lead = _get(SyncTable.leads, start.leadId);
    final client = _get(SyncTable.clients, start.clientId);
    if (start.leadId != null
        ? lead == null ||
              lead['deleted_at'] != null ||
              const {'won', 'lost', 'dismissed'}.contains(lead['stage'])
        : client == null ||
              client['deleted_at'] != null ||
              client['archived_at'] != null) {
      return {'refused': 'ended'};
    }
    if (_rows.planOf(start.workspaceId) == 'free' &&
        _all(SyncTable.enrolments).any(
          (e) =>
              e['workspace_id'] == start.workspaceId &&
              e['sequence_id'] != start.sequenceId &&
              const {'running', 'review'}.contains(e['state']),
        )) {
      return {'refused': 'plan'};
    }
    final email = start.email.trim().toLowerCase();
    if (!_isEmail(email)) return {'refused': 'noAddress'};
    final json = _look(start.workspaceId, start.leadId, start.clientId, email);
    final look = AddressLook(json);
    for (final (reason, stops) in [
      ('marketplace', look.marketplace != null),
      ('blocked', look.blocked != null),
      ('noPostalAddress', !look.hasPostal),
    ]) {
      if (stops) return {'refused': reason, 'look': json};
    }
    final record = {
      'workspace_id': start.workspaceId,
      'lead_id': start.leadId,
      'client_id': start.clientId,
    };
    var known = look.known;
    var due = _now().toUtc();
    var waits = 0;
    final steps = <_Row>[];
    final plan = <_Row>[];
    for (final json in Sequence(start.sequenceId, s).steps.map((s) => s.json)) {
      final step = {...json, ...?start.changes[json['id']]};
      if (step['kind'] == 'wait') {
        waits += step['days']! as int;
        steps.add(step);
        plan.add(step);
        continue;
      }
      if (waits > 0) {
        due = _dayAfter(
          start.workspaceId,
          due,
          waits,
          s['send_at'] as String? ?? '10:00', //
        );
        waits = 0;
      }
      final when = {
        'at': due.toIso8601String(),
        'day': due.toIso8601String().substring(0, 10),
      };
      if (step['kind'] == 'task') {
        step['title'] = fill('${step['title']}', record, start.name);
        plan.add({...step, ...when});
      } else {
        final subject = fill('${step['subject']}', record, start.name);
        final body = fill('${step['body']}', record, start.name);
        plan.add({
          ...step,
          ...when,
          'subject': subject,
          'body': body,
          'asks': ?_asks(step, '$subject $body', known: known),
        });
        known = true;
      }
      steps.add(step);
    }
    return {
      'ok': true,
      'steps': steps,
      'plan': plan,
      'running': _all(SyncTable.enrolments)
          .map((e) => Enrolment(e['id']! as String, e))
          .where(
            (e) =>
                e.isGoing &&
                (e.leadId ?? e.clientId) == (start.leadId ?? start.clientId),
          )
          .firstOrNull
          ?.name,
    };
  }

  static String? _asks(_Row step, String words, {required bool known}) =>
      _gap(words) ??
      (!known
          ? 'firstEmail'
          : step['auto'] != true
          ? 'ask'
          : null);

  @override
  Future<SequencePlan> preview(SequenceStart start) async =>
      SequencePlan(_plan(start));

  @override
  Future<MailAnswer> start(SequenceStart start) async {
    final plan = _plan(start);
    if (plan['refused'] != null) return MailAnswer(plan);
    _stopWhere(
      (e) =>
          (e['lead_id'] ?? e['client_id']) == (start.leadId ?? start.clientId),
      'moved',
    );
    final s = _get(SyncTable.sequences, start.sequenceId)!;
    final id = const Uuid().v4();
    _write(SyncTable.enrolments, id, start.workspaceId, {
      'sequence_id': start.sequenceId,
      'name': s['name'],
      'lead_id': start.leadId,
      'client_id': start.clientId,
      'email': start.email.trim().toLowerCase(),
      'person': start.name,
      'state': 'running',
      'steps': plan['steps'],
      'position': 0,
      'send_at': s['send_at'],
      'results': const <Object?>[],
    });
    onStart?.call(_get(SyncTable.enrolments, id)!);
    _after(id, -1, null, _now().add(const Duration(seconds: 8)));
    return const MailAnswer({'ok': true});
  }

  @override
  Future<bool> change(String enrolmentId, String action) async {
    final e = _get(SyncTable.enrolments, enrolmentId);
    if (e == null) return false;
    final state = Enrolment(enrolmentId, e).state;
    final workspace = e['workspace_id']! as String;
    void set(_Row fields) =>
        _write(SyncTable.enrolments, enrolmentId, workspace, fields);
    switch ((action, state)) {
      case ('remove', EnrolmentState.running) ||
          ('remove', EnrolmentState.review) ||
          ('remove', EnrolmentState.paused):
        _stopWhere((e) => e['id'] == enrolmentId, 'removed');
      case ('pause', EnrolmentState.running) ||
          ('pause', EnrolmentState.review):
        for (final m in _all(SyncTable.messages).toList()) {
          if (m['enrolment_id'] == enrolmentId &&
              m['status'] == 'queued' &&
              m['how'] == 'sequence') {
            _write(SyncTable.messages, m['id']! as String, workspace, {
              'status': 'review',
              'send_at': null,
              'asks': 'ask',
            });
          }
        }
        set({'state': 'paused'});
      case ('resume', EnrolmentState.paused):
        final now = _now().toUtc();
        final next = Enrolment(enrolmentId, e).nextAt;
        final waits = _all(SyncTable.messages).any(
          (m) => m['enrolment_id'] == enrolmentId && m['status'] == 'review',
        );
        set({
          'state': waits ? 'review' : 'running',
          if (next != null && next.isBefore(now))
            'next_at': _dayAfter(
              workspace,
              now,
              1,
              '${e['send_at'] ?? '10:00'}', //
            ).toIso8601String(),
        });
      case _:
        return false;
    }
    return true;
  }

  void _after(String enrolmentId, int done, String? result, DateTime at) {
    final e = _get(SyncTable.enrolments, enrolmentId)!;
    final steps = (e['steps']! as List<Object?>).cast<_Row>();
    var i = done + 1;
    var waits = 0;
    while (i < steps.length && steps[i]['kind'] == 'wait') {
      waits += steps[i++]['days']! as int;
    }
    final workspace = e['workspace_id']! as String;
    final next = i >= steps.length
        ? null
        : waits == 0
        ? at.toUtc()
        : _dayAfter(workspace, at.toUtc(), waits, '${e['send_at'] ?? '10:00'}');
    _write(SyncTable.enrolments, enrolmentId, workspace, {
      'state': next == null ? 'finished' : 'running',
      'position': i,
      'next_at': next?.toIso8601String(),
      if (done >= 0)
        'results': [
          ...?e['results'] as List<Object?>?,
          {'step': done, 'result': result, 'at': at.toUtc().toIso8601String()},
        ],
    });
    if (next != null) _wakeAt(next);
  }

  // The clock ----------------------------------------------------------------

  /// What is due soon is done while the app is open. The rest of a sequence
  /// needs a server that runs all the time.
  void _wakeAt(DateTime due) {
    final wait = due.difference(_now());
    if (wait < const Duration(minutes: 30)) {
      Timer(wait.isNegative ? Duration.zero : wait, () => tick(due));
    }
  }

  /// Does everything that is due at [now].
  void tick(DateTime now) {
    for (final e in _all(SyncTable.enrolments).toList()) {
      final enrolment = Enrolment(e['id']! as String, e);
      final workspace = e['workspace_id']! as String;
      if (enrolment.state != EnrolmentState.running ||
          (enrolment.nextAt?.isAfter(now) ?? true) ||
          _autopilot(workspace)?['paused_at'] != null) {
        continue;
      }
      final position = e['position']! as int;
      final step = (e['steps']! as List<Object?>).cast<_Row>()[position];
      final person = '${e['person'] ?? ''}';
      if (step['kind'] == 'task') {
        _write(SyncTable.tasks, const Uuid().v4(), workspace, {
          'title': fill('${step['title']}', e, person),
          'lead_id': e['lead_id'],
          'client_id': e['client_id'],
          'due_on': now
              .toUtc()
              .add(Duration(days: step['days'] as int? ?? 0))
              .toIso8601String()
              .substring(0, 10),
          'next_step': false,
        });
        _after(enrolment.id, position, 'task', now);
        continue;
      }
      final subject = fill('${step['subject']}', e, person);
      final body = fill('${step['body']}', e, person);
      final asks = _asks(
        step,
        '$subject $body',
        known: _known.contains(enrolment.email), //
      );
      final cancel = _autopilot(workspace)?['cancel_minutes'] as int? ?? 10;
      final due = now.add(Duration(minutes: cancel));
      _write(SyncTable.messages, const Uuid().v4(), workspace, {
        'lead_id': e['lead_id'],
        'client_id': e['client_id'],
        'direction': 'out',
        'status': asks == null ? 'queued' : 'review',
        'other_email': enrolment.email,
        'other_name': person,
        'subject': subject,
        'body': body,
        'how': 'sequence',
        'enrolment_id': enrolment.id,
        'sequence_name': enrolment.name,
        'step': position,
        'asks': asks,
        'send_at': asks == null ? due.toUtc().toIso8601String() : null,
        'happened_at': now.toUtc().toIso8601String(),
      });
      if (asks == null) {
        _after(enrolment.id, position, 'sent', now);
        _wakeAt(due);
      } else {
        _write(SyncTable.enrolments, enrolment.id, workspace, {
          'state': 'review',
          'next_at': null,
        });
      }
    }
    for (final m in _all(SyncTable.messages).toList()) {
      final due = Message(m['id']! as String, m).sendAt;
      if (m['status'] != 'queued' || due == null || due.isAfter(now)) continue;
      final at = now.toUtc().toIso8601String();
      _write(SyncTable.messages, m['id']! as String, '${m['workspace_id']}', {
        'status': 'sent',
        'send_at': null,
        'happened_at': at,
        'simulated': true,
      });
      _known.add('${m['other_email']}');
      _contacted(m['lead_id'], at);
    }
  }

  /// An email arrives for a lead or a client.
  void receive({
    required String workspaceId,
    required String email,
    required String body,
    String? leadId,
    String? clientId,
    String name = '',
    String subject = '',
  }) {
    _wrote.add(email);
    final id = const Uuid().v4();
    _write(SyncTable.messages, id, workspaceId, {
      'lead_id': leadId,
      'client_id': clientId,
      'direction': 'in',
      'status': 'received',
      'other_email': email,
      'other_name': name,
      'subject': subject,
      'body': body,
      'channel': 'email',
      'happened_at': _now().toUtc().toIso8601String(),
    });
    _stopWhere(
      (e) =>
          e['email'] == email ||
          (e['lead_id'] ?? e['client_id']) == (leadId ?? clientId),
      'replied',
    );
    onReply?.call(_get(SyncTable.messages, id)!);
  }

  /// Takes what a filled workspace says about its addresses.
  void learn() {
    for (final m in _all(SyncTable.messages)) {
      final email = '${m['other_email']}';
      if (m['direction'] == 'in') _wrote.add(email);
      if (m['status'] == 'sent' || m['status'] == 'delivered') {
        _known.add(email);
      }
    }
  }
}
