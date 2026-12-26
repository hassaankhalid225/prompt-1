import 'dart:convert';

import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:uuid/uuid.dart';

/// What the client does in the demo, where nobody else is.
enum ClientStep { open, ask, accept, decline, sign, saysPaid }

/// The rules of supabase/migrations/20270103000011_papers_projects_money.sql
/// in memory, for the demo, for tests and for a build with sample accounts.
/// Nothing leaves it. It has no pages for clients and no clock: what runs
/// every minute on the server (reminders, invoices that come again) does not
/// run here.
class MemoryPapers implements PapersServer {
  MemoryPapers(
    this._backend,
    this._rows,
    this._mail, {
    this._now = DateTime.now,
  }) {
    _backend.watchers.add(_changed);
  }

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final MailServer _mail;
  final DateTime Function() _now;
  final Map<String, String> _keys = {};
  final Map<String, List<Json>> _signatures = {};
  final Map<String, ({String key, DateTime? opened})> _portals = {};

  Iterable<Json> _all(SyncTable table) =>
      _backend.tables[table]!.values.where((r) => r['deleted_at'] == null);
  Json? _get(SyncTable table, Object? id) => _backend.tables[table]![id];
  void _write(SyncTable table, Object? id, Object? workspace, Json fields) =>
      _backend.serverWrites(table, '$id', '$workspace', fields);
  String _add(SyncTable table, Object? workspace, Json fields) {
    final id = const Uuid().v4();
    _write(table, id, workspace, fields);
    return id;
  }

  Json? _row(String table, String field, Object? value) =>
      _rows.tables[table]?.where((r) => r[field] == value).firstOrNull;
  PaperSettings _settings(Object? workspace) => PaperSettings(
    _row('paper_settings', 'workspace_id', workspace) ?? const {},
  );
  String get _me =>
      _rows.tables['accounts']?.firstOrNull?['name'] as String? ?? '';
  String get _today => dayText(_now());
  String get _at => _now().toUtc().toIso8601String();
  bool _manual(Object? workspace) =>
      _row('autopilot', 'workspace_id', workspace)?['level'] == 'manual';

  /// Papers that are in the file of the demo are as if they had been sent.
  void learn() {
    for (final p in _all(SyncTable.papers).toList()) {
      _write(SyncTable.papers, p['id'], p['workspace_id'], _sums(p));
      if (p['number'] == null) continue;
      final paper = Paper('${p['id']}', _get(SyncTable.papers, p['id'])!);
      _keys['${p['id']}'] = _key();
      _write(SyncTable.papers, p['id'], p['workspace_id'], {
        'sent_version': paper.sentVersion == 0 ? 1 : paper.sentVersion,
        'frozen': freeze(_get(SyncTable.papers, p['id'])!),
        'paid_minor': _paid('${p['id']}'),
      });
      if (paper.status == PaperStatus.complete) {
        _signatures['${p['id']}'] = [
          for (final (side, name) in [('us', _me), ('client', paper.toName)])
            {
              'side': side,
              'name': name,
              'party': name,
              'email': side == 'us' ? null : paper.toEmail,
              'checked': side == 'us'
                  ? 'Signed in to Tapish'
                  : 'Address typed, not checked by code',
              'at': '${p['answered_at'] ?? _at}',
              'typed': name,
            },
        ];
      }
    }
  }

  static String _key() =>
      '${const Uuid().v4()}${const Uuid().v4()}'.replaceAll('-', '');

  Json _sums(Json paper) {
    final amounts = Amounts.of(paper['content'] as Json? ?? const {});
    return {
      'totals': amounts.toJson(),
      'total_minor': amounts.total,
      'due_minor': amounts.due,
    };
  }

  /// What the triggers of the database do.
  void _changed(SyncTable table, Json? before, Json after) {
    final id = after['id'];
    final workspace = after['workspace_id'];
    switch (table) {
      case SyncTable.papers:
        _write(table, id, workspace, {
          if (before == null) 'status': 'draft',
          ..._sums(after),
        });
        if (before?['deleted_at'] == null && after['deleted_at'] != null) {
          _gone('$id', workspace);
        }
      case SyncTable.payments:
        _refresh('${after['paper_id']}');
      case SyncTable.projects:
        const over = {'completed', 'cancelled'};
        if (over.contains(after['status']) &&
            !over.contains(before?['status'])) {
          for (final e in _all(SyncTable.timeEntries).toList()) {
            if (e['project_id'] == id && e['ended_at'] == null) {
              _write(SyncTable.timeEntries, e['id'], workspace, {
                'ended_at': _at,
              });
            }
          }
        }
      case SyncTable.schedules:
        if (before == null) {
          _write(table, id, workspace, {'problem': null});
        }
      case _:
    }
  }

  void _gone(String id, Object? workspace) {
    for (final e in _all(SyncTable.timeEntries).toList()) {
      if (e['paper_id'] == id) {
        _write(SyncTable.timeEntries, e['id'], workspace, {'paper_id': null});
      }
    }
    _decide(id, 'gone');
    for (final p in _all(SyncTable.projects).toList()) {
      final all = jsonList(p['milestones']);
      if (!all.any((m) => m['paper_id'] == id)) continue;
      _write(SyncTable.projects, p['id'], workspace, {
        'milestones': [
          for (final m in all)
            if (m['paper_id'] == id) {...m}..remove('paper_id') else m,
        ],
      });
    }
  }

  void _decide(String id, String state) {
    for (final a in _all(SyncTable.approvals).toList()) {
      if (a['subject_id'] == id && a['state'] == 'waiting') {
        _write(SyncTable.approvals, a['id'], a['workspace_id'], {
          'state': state,
        });
      }
    }
  }

  int _sum(String paper, bool Function(Object? kind) counts) =>
      _all(SyncTable.payments)
          .where((x) => x['paper_id'] == paper && counts(x['kind']))
          .fold(
            0,
            (sum, x) =>
                sum +
                (x['kind'] == 'refund' ? -1 : 1) * (x['minor']! as num).toInt(),
          );
  int _paid(String paper) => _sum(paper, (_) => true);

  void _note(
    Json paper,
    String what, {
    String who = '',
    Json facts = const {},
  }) {
    final email = paper['to_email'];
    if (_mail case final MemoryMail mail
        when email is String &&
            const {
              'accepted', 'declined', 'asked', 'signed', 'saysPaid', //
            }.contains(what)) {
      mail.heardFrom(email);
    }
    _add(SyncTable.paperEvents, paper['workspace_id'], {
      'paper_id': paper['id'],
      'what': what,
      'who': who,
      'facts': facts,
      'sent_version': paper['sent_version'] ?? 1,
      // Two lines of one moment keep their order.
      'at': _now()
          .add(Duration(milliseconds: _backend.clock % 1000))
          .toUtc()
          .toIso8601String(),
      'seal': '',
    });
  }

  void _tell(Json paper, String words) {
    final off = _rows.tables['accounts']?.firstOrNull?['notices_off'] as List?;
    if (off?.contains('document') ?? false) return;
    _add(SyncTable.notices, paper['workspace_id'], {
      'kind': 'document',
      'words': words,
      'lead_id': paper['lead_id'],
      'client_id': paper['client_id'],
      'read_at': null,
    });
  }

  void _refresh(String id) {
    final row = _get(SyncTable.papers, id);
    if (row == null) return;
    final p = Paper(id, row);
    if (p.kind != PaperKind.invoice || !p.takesPayment) return;
    final paid = _paid(id);
    final due = p.amounts.due;
    final late = p.endsOn?.isBefore(DateTime.parse(_today)) ?? false;
    final state = due - paid <= 0
        ? 'paid'
        : late
        ? 'overdue'
        : paid > 0
        ? 'partial'
        : p.viewedAt != null
        ? 'viewed'
        : 'sent';
    if (state == row['status'] && paid == p.paidMinor) return;
    _write(SyncTable.papers, id, row['workspace_id'], {
      'status': state,
      'paid_minor': paid,
      'paid_on': state == 'paid' ? _today : null,
    });
    if (state == 'paid' && row['status'] != 'paid') {
      _note(_get(SyncTable.papers, id)!, 'paid', facts: {'minor': paid});
    }
  }

  /// What the client gets to see: private.freeze of the database.
  Json freeze(Json p) {
    final workspace = _row('workspaces', 'id', p['workspace_id']) ?? const {};
    final client = _get(SyncTable.clients, p['client_id']);
    final lead = client == null ? _get(SyncTable.leads, p['lead_id']) : null;
    String? text(Object? value) =>
        value is String && value.trim().isNotEmpty ? value : null;
    final company = client?['kind'] == 'company'
        ? text(client?['company']) ?? client!['name']
        : lead?['client_company'];
    return jsonDecode(
      jsonEncode({
        'kind': p['kind'],
        'title': p['title'] ?? '',
        'number': ?p['number'],
        'version': p['sent_version'] ?? 1,
        'currency': p['currency'],
        'decimals': Money(0, '${p['currency']}').decimals,
        'paper': workspace['paper_size'] ?? 'a4',
        'date_style': workspace['date_style'] ?? 'dayMonthName',
        'number_style': workspace['number_style'] ?? 'commaPoint',
        'free': false,
        'issued': ?p['issued_on'],
        'ends': ?p['ends_on'],
        'from': {
          'name': text(workspace['legal_name']) ?? workspace['name'],
          'address': ?text(workspace['address']),
          'email': ?text(workspace['contact_email']),
          'phone': ?text(workspace['phone']),
          'tax_label': ?text(workspace['tax_id_label']),
          'tax_id': ?text(workspace['tax_id']),
        },
        'to': {
          'name':
              text(p['to_name']) ??
              client?['name'] ??
              lead?['client_name'] ??
              lead?['client_company'] ??
              '',
          'company': ?company,
          'address': ?text(client?['address']),
          'tax_id': ?text(client?['tax_id']),
          'email': ?text(p['to_email']),
        },
        'totals': Amounts.of(p['content'] as Json? ?? const {}).toJson(),
        'content': p['content'] ?? const <String, Object?>{},
      }),
    ) as Json;
  }

  String? _marketplace(Json p) =>
      (_get(SyncTable.clients, p['client_id'])?['marketplace'] ??
              _get(SyncTable.leads, p['lead_id'])?['marketplace'])
          as String?;

  static bool _goodSignature(Object? signature) => switch (signature) {
    {'typed': final String typed} => typed.trim().length >= 2,
    {'strokes': final List<Object?> strokes} => strokes.isNotEmpty,
    _ => false,
  };

  void _sign(String id, Json signature, {required bool us, String email = ''}) {
    final p = _get(SyncTable.papers, id)!;
    final frozen = p['frozen'] as Json? ?? const {};
    (_signatures[id] ??= []).add({
      'side': us ? 'us' : 'client',
      'name': signature['name'] ?? _me,
      'party': (frozen[us ? 'from' : 'to'] as Json?)?['name'],
      'email': email.isEmpty ? null : email,
      'checked': us
          ? 'Signed in to Tapish'
          : 'Address typed, not checked by code',
      'at': _at,
      'typed': signature['typed'],
      'strokes': signature['strokes'],
    });
    _note(
      p,
      us ? 'signedByUs' : 'signed',
      who: '${signature['name'] ?? _me}',
      facts: us ? const {} : {'email': email},
    );
  }

  @override
  Future<SentPaper> send(String paperId, Json details) async {
    SentPaper refuse(String why) => SentPaper({'refused': why});
    final row = _get(SyncTable.papers, paperId);
    if (row == null || row['deleted_at'] != null || row['status'] == 'void') {
      return refuse('gone');
    }
    final paper = Paper(paperId, row);
    if (!paper.isDraft) return refuse('sent');
    final why = notReady(
      paper,
      marketplace: _marketplace(row) != null,
      today: _now(),
    );
    if (why != null) return refuse(why);
    if (details['signature'] != null && !_goodSignature(details['signature'])) {
      return refuse('signature');
    }
    if (details['total'] != paper.amount.minor) return refuse('total');
    final email = '${details['email'] ?? ''}'.trim().toLowerCase();
    final byEmail = details['how'] == 'email';
    if ((byEmail || paper.kind == PaperKind.contract) && !email.contains('@')) {
      return refuse('noAddress');
    }
    final workspace = row['workspace_id'];
    final settings = _settings(workspace);
    final number = paper.number ?? _number(paper.kind, settings);
    final key = _keys[paperId] ?? _key();
    final link = '${details['site']}/${pageOf(paper.kind)}/$key';
    String? message;
    Object? sendAt;
    if (byEmail) {
      message = _add(SyncTable.messages, workspace, {
        'lead_id': row['client_id'] == null ? row['lead_id'] : null,
        'client_id': row['client_id'],
        'direction': 'out',
        'status': 'draft',
        'other_email': email,
        'other_name': details['name'] ?? '',
        'subject': '${details['subject']}'.replaceAll(
          '{{paper.number}}',
          number,
        ),
        'body': '${details['body']}'
            .replaceAll('{{paper.link}}', link)
            .replaceAll('{{paper.number}}', number),
        'paper_id': paperId,
      });
      final answer = await _mail.send(
        message,
        confirmed: details['confirmed'] == true,
        why: WriteReason.values.asNameMap()[details['why']],
      );
      if (answer.refused != null) {
        _backend.tables[SyncTable.messages]!.remove(message);
        return SentPaper(answer.json);
      }
      sendAt = answer.json['send_at'];
    }
    _keys[paperId] = key;
    final day = _now();
    final fields = <String, Object?>{
      'to_email': email.isEmpty ? null : email,
      'to_name': details['name'] ?? '',
      'number': number,
      'issued_on': dayText(day),
      if (paper.kind == PaperKind.invoice && paper.endsOn == null)
        'ends_on': dayText(
          DateTime(
            day.year,
            day.month,
            day.day + (paper.days ?? settings.days),
          ),
        ),
      'sent_version': paper.sentVersion + 1,
      'status': 'sent',
      'sent_at': _at,
      'viewed_at': null,
      'answered_at': null,
      'link_on': true,
      'reminders':
          paper.kind == PaperKind.invoice &&
          byEmail &&
          details['reminders'] == true,
    };
    _write(SyncTable.papers, paperId, workspace, {
      ...fields,
      'frozen': freeze({...row, ...fields}),
    });
    _decide(paperId, 'done');
    _signatures.remove(paperId);
    final sent = _get(SyncTable.papers, paperId)!;
    if (details['signature'] case final Json signature) {
      _sign(paperId, signature, us: true);
    }
    _note(
      sent,
      'sent',
      who: _me,
      facts: {
        'how': details['how'],
        'email': email,
        'total': paper.amounts.total,
        'currency': paper.currency,
      },
    );
    final lead = _get(SyncTable.leads, paper.leadId);
    if (paper.kind == PaperKind.proposal &&
        const {'fresh', 'contacted'}.contains(lead?['stage'])) {
      _write(SyncTable.leads, paper.leadId, workspace, {
        'stage': 'proposalSent',
        'stage_at': _at,
      });
    }
    _refresh(paperId);
    return SentPaper({
      'ok': true,
      'number': number,
      'link': link,
      'message': message,
      'send_at': sendAt,
    });
  }

  String _number(PaperKind kind, PaperSettings settings) {
    final prefix = switch (kind) {
      PaperKind.proposal => 'P-',
      PaperKind.contract => 'C-',
      PaperKind.invoice => settings.prefix,
    };
    var last = kind == PaperKind.invoice ? settings.firstInvoice - 1 : 0;
    for (final p in _backend.tables[SyncTable.papers]!.values) {
      if (p['kind'] != kind.name) continue;
      final n = int.tryParse(
        '${p['number'] ?? ''}'.split(RegExp('[^0-9]')).last,
      );
      if (n != null && n > last) last = n;
    }
    return '$prefix${'${last + 1}'.padLeft(4, '0')}';
  }

  @override
  Future<String?> change(
    String paperId,
    PaperAction action, [
    Json details = const {},
  ]) async {
    final row = _get(SyncTable.papers, paperId);
    if (row == null) return 'gone';
    final p = Paper(paperId, row);
    void set(Json fields) =>
        _write(SyncTable.papers, paperId, row['workspace_id'], fields);
    switch (action) {
      case PaperAction.sign:
        if (p.kind != PaperKind.contract || p.status != PaperStatus.signed) {
          return 'state';
        }
        if (!_goodSignature(details)) return 'signature';
        _sign(paperId, details, us: true);
        _complete(paperId);
        return null;
      case PaperAction.takeBack:
        if (!p.canTakeBack) return 'state';
        set({
          'status': 'draft',
          if (p.endsOn?.isBefore(DateTime.parse(_today)) ?? false)
            'ends_on': null,
        });
        _note(row, 'withdrawn', who: _me);
      case PaperAction.cancel:
        if (!p.canVoid) return 'state';
        set({'status': 'void', 'answered_at': _at});
        _gone(paperId, row['workspace_id']);
        _note(row, 'voided', who: _me, facts: {'reason': details['reason']});
      case PaperAction.linkOff || PaperAction.linkOn:
        set({'link_on': action == PaperAction.linkOn});
        _note(row, action.stored, who: _me);
      case PaperAction.linkReset:
        _keys[paperId] = _key();
        _note(row, action.stored, who: _me);
    }
    return null;
  }

  @override
  Future<String?> key(String paperId) async => _keys[paperId];

  @override
  Future<PortalState> portal(String clientId, String action) async {
    final client = _get(SyncTable.clients, clientId);
    if (action == 'on' && client?['marketplace'] != null) {
      return const PortalState(refused: 'marketplace');
    }
    if (action == 'on') {
      _portals.putIfAbsent(clientId, () => (key: _key(), opened: null));
    } else if (action == 'off') {
      _portals.remove(clientId);
    } else if (action == 'reset') {
      _portals[clientId] = (key: _key(), opened: null);
    }
    final portal = _portals[clientId];
    return PortalState(
      on: portal != null,
      key: portal?.key,
      openedAt: portal?.opened,
    );
  }

  @override
  Uri? signedCopy(String key) => null;

  @override
  Json? record(String paperId) {
    final signatures = _signatures[paperId];
    if (signatures == null) return null;
    final events =
        _all(SyncTable.paperEvents)
            .where((e) => e['paper_id'] == paperId)
            .toList()
          ..sort((a, b) => '${a['at']}'.compareTo('${b['at']}'));
    return {
      'hash': 'Made in the demo, without a server',
      'seal': 'Made in the demo, without a server',
      'signatures': signatures,
      'events': [
        for (final e in events)
          {'at': e['at'], 'words': '${e['what']} ${e['who']}'.trim()},
      ],
    };
  }

  // The client in the demo -----------------------------------------------------

  /// Does what a click of the client on their page does.
  void play(String paperId, ClientStep step) {
    final row = _get(SyncTable.papers, paperId)!;
    final p = Paper(paperId, row);
    final workspace = row['workspace_id'];
    final who = p.toName.isEmpty ? '${p.frozen?['to']}' : p.toName;
    void set(Json fields) =>
        _write(SyncTable.papers, paperId, workspace, fields);
    if (step != ClientStep.open && p.viewedAt == null) {
      play(paperId, ClientStep.open);
    }
    switch (step) {
      case ClientStep.open:
        set({
          'views': p.views + 1,
          'viewed_at': row['viewed_at'] ?? _at,
          if (p.status == PaperStatus.sent) 'status': 'viewed',
        });
        _note(row, 'opened');
        if (p.viewedAt == null) _tell(row, 'Opened: ${p.number} $who');
      case ClientStep.ask:
        const words = 'Can we start one week later?';
        _note(row, 'asked', who: who, facts: {'text': words});
        _tell(row, 'Question about ${p.number}: $words');
      case ClientStep.saysPaid:
        _note(row, 'saysPaid', who: who);
        _tell(
          row,
          '$who says that ${p.number} is paid. Check your account and '
          'record it.',
        );
      case ClientStep.decline:
        set({'status': 'declined', 'answered_at': _at});
        _note(row, 'declined', who: who, facts: {'reason': 'price'});
        _tell(row, 'Declined: ${p.number} $who');
      case ClientStep.accept:
        set({'status': 'accepted', 'answered_at': _at});
        _note(
          row,
          'accepted',
          who: who,
          facts: {'total': p.amounts.total, 'currency': p.currency},
        );
        _tell(row, 'Accepted: ${p.number} $who');
        _accepted(paperId);
      case ClientStep.sign:
        set({'status': 'signed', 'answered_at': _at});
        _sign(
          paperId,
          {'name': who, 'typed': who},
          us: false,
          email: p.toEmail ?? '',
        );
        _tell(row, 'Signed: ${p.number} $who');
        if (_signatures[paperId]!.any((s) => s['side'] == 'us')) {
          _complete(paperId);
        }
    }
  }

  /// Won: the client is made as in clientFromLead of the app.
  void _win(String paperId) {
    final p = _get(SyncTable.papers, paperId)!;
    final lead = _get(SyncTable.leads, p['lead_id']);
    if (lead == null) return;
    final workspace = p['workspace_id'];
    var client = p['client_id'] ?? lead['client_id'];
    if (client == null) {
      client = _add(SyncTable.clients, workspace, {
        'name': lead['client_company'] ?? lead['client_name'] ?? lead['title'],
        'kind': lead['client_company'] == null ? 'individual' : 'company',
        'country': lead['client_country'],
        'currency': p['currency'],
        'won_from': lead['id'],
        'tags': const <String>[],
      });
      _add(SyncTable.contacts, workspace, {
        'client_id': client,
        'name': p['to_name'] ?? lead['client_name'] ?? '',
        'email': p['to_email'] ?? lead['client_email'],
        'is_primary': true,
        'gets_invoices': true,
      });
    }
    if (lead['stage'] != 'won') {
      _write(SyncTable.leads, lead['id'], workspace, {
        'stage': 'won',
        'stage_at': _at,
        'closed_at': _at,
        'client_id': client,
        'won_minor': p['total_minor'],
        'won_currency': p['currency'],
      });
    }
    if (p['client_id'] == null) {
      _write(SyncTable.papers, paperId, workspace, {'client_id': client});
    }
  }

  void _accepted(String paperId) {
    _win(paperId);
    final p = _get(SyncTable.papers, paperId)!;
    if (_manual(p['workspace_id'])) return;
    final content = p['content']! as Json;
    switch (content['next'] ?? 'contract') {
      case 'contract':
        _prepare(p, PaperKind.contract, {
          for (final MapEntry(:key, :value) in content.entries)
            if (!const {'next', 'terms', 'notes'}.contains(key)) key: value,
          'sections': _settings(p['workspace_id']).clauses ?? const <Object?>[],
          'scope': content['sections'],
          'items': _chosen(content),
        });
      case 'invoice':
        _startWork(paperId);
    }
  }

  static List<Json> _chosen(Json content) => [
    for (final item in jsonList(content['items']))
      if (Amounts.counts(item))
        item
          ..remove('optional')
          ..remove('picked'),
  ];

  void _complete(String paperId) {
    final row = _get(SyncTable.papers, paperId)!;
    _write(SyncTable.papers, paperId, row['workspace_id'], {
      'status': 'complete',
      'answered_at': _at,
    });
    _note(row, 'complete');
    _win(paperId);
    _startWork(paperId);
  }

  void _startWork(String paperId) {
    var p = _get(SyncTable.papers, paperId)!;
    final workspace = p['workspace_id'];
    if (_manual(workspace)) return;
    final content = p['content']! as Json;
    final amounts = Amounts.of(content);
    if (!_all(SyncTable.projects).any((x) => x['paper_id'] == paperId)) {
      final project = _add(SyncTable.projects, workspace, {
        'name': p['title'],
        'client_id': p['client_id'],
        'lead_id': p['lead_id'],
        'paper_id': paperId,
        'status': 'active',
        'notes': '',
        'currency': p['currency'],
        'budget_minor': amounts.total == 0 ? null : amounts.total,
        'starts_on': _today,
        'milestones': const <Object?>[],
        'shared': true,
      });
      _write(SyncTable.papers, paperId, workspace, {'project_id': project});
      p = _get(SyncTable.papers, paperId)!;
    }
    if (amounts.total == 0) return;
    final deposit = amounts.deposit > 0;
    final settings = _settings(workspace);
    _prepare(p, PaperKind.invoice, {
      'items': deposit
          ? [
              {
                'id': 'deposit',
                'name': 'Deposit for ${p['title']}',
                if (amounts.taxes.isNotEmpty)
                  'details':
                      'A part of the agreed '
                      '${const Formats().money(Money(amounts.total, '${p['currency']}'))}, '
                      'taxes included',
                'qty': 1000,
                'price': amounts.deposit,
              },
            ]
          : _chosen(content),
      if (!deposit) ...{
        'discount': ?content['discount'],
        'taxes': ?content['taxes'],
      },
      'is_deposit': deposit,
      'reverse': ?content['reverse'],
      'reverse_note': ?content['reverse_note'],
      'pay': ?payFor(settings.pay, '${p['currency']}'),
      if (settings.notes.isNotEmpty) 'notes': settings.notes,
      if (settings.terms.isNotEmpty) 'terms': settings.terms,
    });
  }

  void _prepare(Json p, PaperKind kind, Json content) {
    final workspace = p['workspace_id'];
    if (_all(SyncTable.papers)
        .any((x) => x['from_id'] == p['id'] && x['kind'] == kind.name)) {
      return;
    }
    final client = _get(SyncTable.clients, p['client_id']);
    final fields = <String, Object?>{
      'kind': kind.name,
      'status': 'draft',
      'lead_id': p['lead_id'],
      'client_id': p['client_id'],
      'project_id': p['project_id'],
      'from_id': p['id'],
      'title': p['title'],
      'currency': p['currency'],
      'content': content,
      'days': kind == PaperKind.invoice
          ? (client?['payment_days'] ?? _settings(workspace).days)
          : null,
      'ends_on': kind == PaperKind.contract
          ? dayText(_now().add(const Duration(days: 30)))
          : null,
      'to_email': p['to_email'],
      'to_name': p['to_name'],
    };
    final made = _add(SyncTable.papers, workspace, {
      ...fields,
      ..._sums(fields),
    });
    _add(SyncTable.approvals, workspace, {
      'kind': kind.name,
      'client_id': p['client_id'],
      'subject_id': made,
      'title': p['title'],
      'made_by': 'papers',
      'state': 'waiting',
    });
    _add(SyncTable.activity, workspace, {
      'what': 'documentMade',
      'facts': {'title': p['title'], 'kind': kind.name},
      'by_kind': 'app',
      'by_name': '',
      'client_id': p['client_id'],
      'at': _at,
    });
  }
}
