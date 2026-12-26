import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:uuid/uuid.dart';

/// The same in memory, for the demo, for tests and for a build with sample
/// accounts. Nothing arrives here by itself: there is no address on the web.
class MemoryWays implements WaysServer {
  MemoryWays(this._backend, this._rows, {this._now = DateTime.now});

  final MemoryBackend _backend;
  final MemoryRows _rows;
  final DateTime Function() _now;

  final List<Json> forms = [];
  final List<Json> hooks = [];
  final List<Json> held = [];
  final List<Json> mails = [];
  final List<Json> imports = [];
  final List<Json> log = [];
  final Json mail = {
    'address': 'leads-k7m2q9x4c3b8t5nd@in.example.com',
    'open': false,
    'senders': <String>[],
  };
  Json? handout;

  /// Overrides the plan that the rows say.
  String? plan;

  /// What the demo starts with.
  void learn() {
    String ago(Duration time) =>
        _now().subtract(time).toUtc().toIso8601String();
    const draft = {
      'heading': 'Tell us about your project',
      'intro': 'We answer within one working day.',
      'button': 'Send enquiry',
      'thanks_title': 'Thank you',
      'thanks': 'Your message was sent. We will reply soon.',
      'fields': [
        {'id': 'name', 'kind': 'name', 'label': 'Your name', 'required': true},
        {'id': 'email', 'kind': 'email', 'label': 'Email', 'required': true},
        {
          'id': 'service',
          'kind': 'service',
          'label': 'What do you need?',
          'required': false,
          'options': ['Website', 'Mobile app', 'Brand design'],
        },
        {
          'id': 'budget',
          'kind': 'budget',
          'label': 'Budget',
          'required': false,
          'currency': 'USD',
          'options': [
            {'label': 'Up to USD 2,000.00', 'to': 200000},
            {
              'label': 'USD 2,000.00 – USD 8,000.00',
              'from': 200000,
              'to': 800000,
            },
            {'label': 'USD 8,000.00 or more', 'from': 800000},
          ],
        },
        {
          'id': 'message',
          'kind': 'message',
          'label': 'About the project',
          'required': true,
        },
      ],
    };
    forms.add({
      'id': 'demo-form',
      'key': 'q7m3x9k2c4b8t5nd6pwz',
      'name': 'Website contact form',
      'state': 'live',
      'draft': draft,
      'live': draft,
      'tags': ['website'],
      'tell': [_rows.person()],
      'by_email': true,
      'entries': 6,
      'last_at': ago(const Duration(hours: 5)),
    });
    held.addAll([
      {
        'id': 'demo-held-1',
        'kind': 'email',
        'reason': 'sender',
        'sender': 'marta@example.org',
        'title': 'Quote for a booking website',
        'words':
            'Hello,\nwe run a small guest house and need a site where people '
            'can book a room. Could you send us a price?\nMarta',
        'via': '',
        'site': null,
        'at': ago(const Duration(hours: 3)),
      },
      {
        'id': 'demo-held-2',
        'kind': 'form',
        'reason': 'spam',
        'sender': 'offers@example.net',
        'title': 'Enquiry from Best Offers',
        'words': 'Rank first today! http://a.example http://b.example',
        'via': 'Website contact form',
        'site': null,
        'at': ago(const Duration(days: 1)),
      },
    ]);
    mails.add({
      'at': ago(const Duration(hours: 3)),
      'sender': 'marta@example.org',
      'subject': 'Quote for a booking website',
      'result': 'held',
      'lead': null,
    });
  }

  String get _stamp => _now().toUtc().toIso8601String();
  List<Json> _table(String name) => _rows.tables.putIfAbsent(name, () => []);

  MemberRole _role(String workspaceId) {
    if (_rows.failure case final failure?) throw failure;
    final mine = _table('memberships').where(
      (m) =>
          m['workspace_id'] == workspaceId &&
          m['account_id'] == _rows.person() &&
          m['state'] == 'active',
    );
    if (mine.isEmpty) throw const AccessEnded();
    return MemberRole.parse(mine.first['role']);
  }

  void _manages(String workspaceId) {
    if (!_role(workspaceId).manages) throw const AccessEnded();
  }

  String _plan(String workspaceId) {
    if (plan case final plan?) return plan;
    final e = _table('entitlements')
        .where((e) => e['workspace_id'] == workspaceId)
        .firstOrNull;
    final paid = e?['paid_plan'] as String? ?? 'free';
    final trial = DateTime.tryParse('${e?['trial_ends_at']}');
    return paid != 'free'
        ? paid
        : trial != null && trial.isAfter(_now())
        ? 'pro'
        : 'free';
  }

  Iterable<Json> _of(List<Json> all, String workspaceId) => all.where(
    (r) =>
        (r['workspace_id'] ?? workspaceId) == workspaceId &&
        r['deleted_at'] == null,
  );

  Json _find(List<Json> all, String? id) => all.firstWhere(
    (r) => r['id'] == id,
    orElse: () => throw const WayRefused('gone'),
  );

  @override
  Future<LeadWays> all(String workspaceId) async {
    final manages = _role(workspaceId).manages;
    return LeadWays({
      'plan': _plan(workspaceId),
      'mail': {...mail},
      'forms': [
        for (final f in _of(forms, workspaceId)) {...f},
      ],
      'hooks': [
        if (manages)
          for (final h in _of(hooks, workspaceId)) {...h},
      ],
      'held': _of(held, workspaceId).toList(),
      'mails': _of(mails, workspaceId).toList(),
      'imports': [
        for (final i in _of(imports, workspaceId))
          {...i, 'mine': i['account'] == _rows.person()},
      ].reversed.toList(),
      'handout': handout,
    });
  }

  @override
  Future<LeadForm> changeForm(
    String workspaceId,
    String action, {
    String? id,
    Json data = const {},
  }) async {
    _manages(workspaceId);
    final free = _plan(workspaceId) == 'free';
    final others = _of(forms, workspaceId).where((f) => f['id'] != id);
    if (free &&
        (action == 'copy' ||
            const {'new', 'restore'}.contains(action) && others.isNotEmpty ||
            const {'resume', 'publish'}.contains(action) &&
                others.any((f) => f['state'] == 'live'))) {
      throw const WayRefused('plan');
    }
    Json make(String name, Object? draft, [Json more = const {}]) {
      final made = {
        'workspace_id': workspaceId,
        'id': const Uuid().v4(),
        'key': const Uuid().v4().replaceAll('-', '').substring(0, 20),
        'name': name,
        'state': 'draft',
        'draft': draft,
        'live': null,
        'tags': <String>[],
        'tell': [_rows.person()],
        'by_email': false,
        ...more,
      };
      forms.add(made);
      return made;
    }

    if (action == 'new') {
      return LeadForm({...make(data['name']! as String, data['draft'])});
    }
    final form = _find(forms, id);
    switch (action) {
      case 'copy':
        return LeadForm({
          ...make('${form['name']} 2', form['draft'], {
            'tags': form['tags'],
            'tell': form['tell'],
            'by_email': form['by_email'],
          }),
        });
      case 'save':
        form.addAll(data);
      case 'publish':
        final draft = form['draft']! as Json;
        final kinds = [
          for (final f in (draft['fields']! as List).cast<Json>()) f['kind'],
        ];
        if (!kinds.contains('name') || !kinds.contains('email')) {
          throw const WayRefused('name_and_email');
        }
        form.addAll({'live': draft, 'state': 'live'});
      case 'discard':
        form['draft'] = form['live'] ?? form['draft'];
      case 'pause':
        form['state'] = 'paused';
      case 'resume':
        form['state'] = 'live';
      case 'delete':
        form['deleted_at'] = _stamp;
      case 'restore':
        form['deleted_at'] = null;
    }
    return LeadForm({...form});
  }

  @override
  Future<HookKeys?> changeHook(
    String workspaceId,
    String action, {
    String? id,
    String? label,
  }) async {
    _manages(workspaceId);
    if (_plan(workspaceId) == 'free' &&
        !const {'delete', 'off'}.contains(action)) {
      throw const WayRefused('plan');
    }
    HookKeys keys(String id) => (
      id: id,
      token: 'tlh_${const Uuid().v4().replaceAll('-', '')}',
      secret: 'whsec_${const Uuid().v4().replaceAll('-', '')}',
    );
    if (action == 'new') {
      if (_of(hooks, workspaceId).length >= 5) throw const WayRefused('most');
      final made = const Uuid().v4();
      hooks.add({
        'workspace_id': workspaceId,
        'id': made,
        'label': label,
        'is_on': true,
        'signed': true,
      });
      return keys(made);
    }
    final hook = _find(hooks, id);
    switch (action) {
      case 'renew':
        return keys(id!);
      case 'name':
        hook['label'] = label;
      case 'on' || 'off':
        hook['is_on'] = action == 'on';
      case 'signed' || 'unsigned':
        hook['signed'] = action == 'signed';
      case 'delete':
        hooks.remove(hook);
    }
    return null;
  }

  @override
  Future<List<HookRequest>> hookLog(String id) async => [
    for (final row in log)
      if (row['hook'] == id) HookRequest(row),
  ];

  @override
  Future<void> changeMail(
    String workspaceId,
    String action, [
    String? value,
  ]) async {
    _manages(workspaceId);
    final senders = mail['senders']! as List<String>;
    switch (action) {
      case 'renew':
        final key = const Uuid().v4().replaceAll('-', '').substring(0, 16);
        mail['address'] = 'leads-$key@in.example.com';
      case 'open' || 'close':
        mail['open'] = action == 'open';
      case 'allow':
        final address = value!.trim().toLowerCase();
        if (!address.contains(RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s.]+$'))) {
          throw const WayRefused('email');
        }
        if (senders.contains(address)) throw const WayRefused('again');
        senders.add(address);
      case 'forget':
        senders.remove(value);
    }
  }

  void _arrive(String workspaceId, String id, Json fields) =>
      _backend.serverWrites(SyncTable.leads, id, workspaceId, {
        'stage': 'fresh',
        'stage_at': _stamp,
        ...fields,
      });

  @override
  Future<String?> takeHeld(String id, String action) async {
    final item = _find(held, id);
    final workspaceId =
        item['workspace_id'] as String? ??
        _table('workspaces').first['id']! as String;
    _role(workspaceId);
    switch (action) {
      case 'delete':
        item['deleted_at'] = _stamp;
      case 'undo':
        item['deleted_at'] = null;
      case 'allow' || 'add':
        if (action == 'allow') {
          await changeMail(workspaceId, 'allow', item['sender']! as String);
        }
        held.remove(item);
        final made = const Uuid().v4();
        _arrive(workspaceId, made, {
          'title': item['title'],
          'description': item['words'],
          'captured_text': item['words'],
          'source': item['kind'],
          'via': item['via'] ?? '',
          'client_email': item['site'] == null ? item['sender'] : null,
          'marketplace': item['site'],
          'address_state': item['kind'] == 'form' ? 'typed' : 'sender',
        });
        return made;
    }
    return null;
  }

  @override
  Future<int> clearHeld(String workspaceId) async {
    _manages(workspaceId);
    final all = _of(held, workspaceId).toList();
    for (final item in all) {
      item['deleted_at'] = _stamp;
    }
    return all.length;
  }

  @override
  Future<void> startImport(
    String workspaceId, {
    required String id,
    required String file,
    required int total,
    required String tag,
    required bool contacted,
    required String declaration,
  }) async {
    _role(workspaceId);
    imports.add({
      'workspace_id': workspaceId,
      'id': id,
      'file_name': file,
      'account': _rows.person(),
      'person': '',
      'at': _stamp,
      'total': total,
      'added': 0,
      'skipped': 0,
      'last': 0,
      'tag': tag,
      'stage': contacted ? 'contacted' : 'fresh',
    });
  }

  @override
  Future<void> importRows(String id, List<Json> rows) async {
    if (_rows.failure case final failure?) throw failure;
    final run = _find(imports, id);
    for (final row in rows) {
      final number = row['n']! as int;
      if (number <= (run['last']! as int)) continue;
      if (row['skip'] == true) {
        run['skipped'] = (run['skipped']! as int) + 1;
      } else {
        final fields = row['fields']! as Json;
        _arrive(run['workspace_id']! as String, const Uuid().v4(), {
          ...fields,
          'tags': [...?fields['tags'] as List?, run['tag']],
          'source': 'import',
          'via': run['file_name'],
          'stage': run['stage'],
          'import_id': id,
        });
        run['added'] = (run['added']! as int) + 1;
      }
      run['last'] = number;
    }
  }

  @override
  Future<({int removed, int kept})> undoImport(
    String id, {
    bool again = false,
  }) async {
    final run = _find(imports, id);
    final leads = _backend.tables[SyncTable.leads]!.values
        .where((l) => l['import_id'] == id)
        .toList();
    var removed = 0;
    for (final lead in leads) {
      final goes = again
          ? lead['deleted_at'] == run['undone_at']
          : lead['deleted_at'] == null && lead['stage'] == run['stage'];
      if (!goes) continue;
      removed++;
      run['undone_at'] ??= _stamp;
      _backend.serverWrites(
        SyncTable.leads,
        lead['id']! as String,
        run['workspace_id']! as String,
        {'deleted_at': again ? null : run['undone_at']},
      );
    }
    run['undone_at'] = again ? null : run['undone_at'] ?? _stamp;
    final kept = again ? 0 : (run['added']! as int) - removed;
    run.addAll({'removed': removed, 'kept': kept});
    return (removed: removed, kept: kept);
  }

  @override
  Future<void> setHandout(
    String workspaceId,
    HandoutMode mode,
    List<String> people,
  ) async {
    _manages(workspaceId);
    handout = {'mode': mode.name, 'people': people};
  }
}
