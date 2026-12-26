import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:uuid/uuid.dart';

/// The rules of supabase/migrations/20270106000015_team.sql in memory, for the
/// demo, for tests and for a build with sample accounts. It sends no email: an
/// invitation shows in the list of workspaces of the invited person.
class MemoryTeam implements TeamServer {
  MemoryTeam(
    this._backend,
    this._rows,
    this._email, {
    this._now = DateTime.now,
  });

  final MemoryBackend _backend;
  final MemoryRows _rows;

  /// The address of the signed-in person.
  final String? Function() _email;
  final DateTime Function() _now;

  /// Addresses by account, as far as they were seen here.
  final Map<String, String> emails = {};
  final Map<String, String> _asks = {};
  final Set<String> _stopped = {};

  List<Map<String, Object?>> _table(String name) =>
      _rows.tables.putIfAbsent(name, () => []);
  String get _me {
    if (_rows.failure case final failure?) throw failure;
    final me = _rows.person();
    if (me == null) throw const SignInNeeded();
    if (_email() case final email?) emails[me] = email;
    return me;
  }

  Map<String, Object?>? _member(String workspaceId, String? person) =>
      _table('memberships')
          .where(
            (m) =>
                m['workspace_id'] == workspaceId &&
                m['account_id'] == person &&
                m['state'] != 'removed',
          )
          .firstOrNull;
  MemberRole _role(String workspaceId) {
    final row = _member(workspaceId, _me);
    if (row == null) throw const AccessEnded();
    return MemberRole.parse(row['role']);
  }

  void _manages(String workspaceId) {
    if (!_role(workspaceId).manages) throw const AccessEnded();
  }

  String _name(String person) {
    final row = _table('accounts').where((a) => a['id'] == person).firstOrNull;
    final name = row?['name'] as String? ?? '';
    return name.isEmpty ? (emails[person] ?? '').split('@').first : name;
  }

  PlanName _plan(String workspaceId) {
    final e = _table('entitlements')
        .firstWhere((row) => row['workspace_id'] == workspaceId);
    final until = e['access_until'] as String?;
    final paid = PlanName.parse(e['paid_plan']) ?? PlanName.free;
    if (paid != PlanName.free &&
        (until == null || DateTime.parse(until).isAfter(_now()))) {
      return paid;
    }
    return DateTime.parse(e['trial_ends_at']! as String).isAfter(_now())
        ? PlanName.pro
        : PlanName.free;
  }

  Iterable<Map<String, Object?>> _waiting(String workspaceId) => _table(
    'invitations',
  ).where((i) => i['workspace_id'] == workspaceId && i['state'] == 'waiting');
  List<Map<String, Object?>> _in(String workspaceId) => [
    for (final m in _table('memberships'))
      if (m['workspace_id'] == workspaceId && m['state'] != 'removed') m,
  ];
  Iterable<Map<String, Object?>> _open(
    SyncTable table,
    String workspaceId,
    String person,
  ) => _backend.tables[table]!.values.where(
    (r) =>
        r['workspace_id'] == workspaceId &&
        r['assigned_to'] == person &&
        r['deleted_at'] == null &&
        r['closed_at'] == null &&
        r['done_at'] == null,
  );

  @override
  Future<TeamState> state(String workspaceId) async {
    final role = _role(workspaceId);
    final me = _me;
    final people = _in(workspaceId);
    final ask = _asks[workspaceId];
    final mine = _member(workspaceId, me)!;
    return TeamState({
      'plan': _plan(workspaceId).name,
      'role': role.name,
      'used': people.length + _waiting(workspaceId).length,
      'seats': 5,
      'people': [
        for (final m in people)
          {
            'id': m['account_id'],
            'name': _name(m['account_id']! as String),
            'role': m['role'],
            'state': m['state'],
            if (role.manages || m['account_id'] == me)
              'email': emails[m['account_id']],
            if (role.manages) ...{
              'open_leads': _open(
                SyncTable.leads,
                workspaceId,
                m['account_id']! as String,
              ).length,
              'open_tasks': _open(
                SyncTable.tasks,
                workspaceId,
                m['account_id']! as String,
              ).length,
            },
          },
      ],
      'former': {
        for (final m in _table('memberships'))
          if (m['workspace_id'] == workspaceId && m['state'] == 'removed')
            m['account_id']! as String: _name(m['account_id']! as String),
      },
      'invitations': role.manages ? _waiting(workspaceId).toList() : const [],
      'owner_ask': ask != null && (role.manages || ask == me)
          ? {
              'to': ask,
              'by': people.firstWhere(
                (m) => m['role'] == 'owner',
              )['account_id'],
              'ends_at': _now().add(const Duration(days: 7)).toIso8601String(),
            }
          : null,
      'welcome': mine['invited_by'] != null && mine['welcomed_at'] == null
          ? {'by': _name(mine['invited_by']! as String)}
          : null,
    });
  }

  @override
  Future<void> closeWelcome(String workspaceId) async =>
      _member(workspaceId, _me)!['welcomed_at'] = _now().toIso8601String();

  @override
  Future<Map<String, String>> invite(
    String workspaceId,
    List<String> addresses,
    MemberRole role,
    String note,
  ) async {
    _manages(workspaceId);
    if (_plan(workspaceId) != PlanName.team) {
      throw const TeamRefused('not_on_team');
    }
    final members = {for (final m in _in(workspaceId)) emails[m['account_id']]};
    final answers = {
      for (final one in addresses)
        one: !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s.]+$').hasMatch(one)
            ? 'not_an_address'
            : one == emails[_me]
            ? 'yours'
            : members.contains(one)
            ? 'member'
            : _waiting(workspaceId).any((i) => i['email'] == one)
            ? 'invited'
            : _stopped.contains(one)
            ? 'stopped'
            : 'sent',
    };
    final good = [
      for (final MapEntry(:key, :value) in answers.entries)
        if (value == 'sent') key,
    ];
    if (good.length >
        5 - _in(workspaceId).length - _waiting(workspaceId).length) {
      throw const TeamRefused('no_seats');
    }
    for (final one in good) {
      _table('invitations').add({
        'id': const Uuid().v4(),
        'workspace_id': workspaceId,
        'email': one,
        'role': role.name,
        'by': _name(_me),
        'by_id': _me,
        'state': 'waiting',
        'sent_at': _now().toIso8601String(),
        'ends_at': _now().add(const Duration(days: 7)).toIso8601String(),
      });
    }
    return answers;
  }

  Map<String, Object?> _invitation(String id) =>
      _table('invitations').firstWhere((i) => i['id'] == id);

  @override
  Future<void> inviteAgain(String invitationId) async {
    final i = _invitation(invitationId);
    _manages(i['workspace_id']! as String);
    if (_now().difference(DateTime.parse(i['sent_at']! as String)).inMinutes <
        60) {
      throw const TeamRefused('wait');
    }
    i
      ..['sent_at'] = _now().toIso8601String()
      ..['ends_at'] = _now().add(const Duration(days: 7)).toIso8601String();
  }

  @override
  Future<void> cancelInvitation(String invitationId) async {
    final i = _invitation(invitationId);
    _manages(i['workspace_id']! as String);
    i['state'] = 'cancelled';
  }

  InvitationView _view(Map<String, Object?> i) => InvitationView({
    'id': i['id'],
    'workspace': _table('workspaces')
        .firstWhere((w) => w['id'] == i['workspace_id'])['name'],
    'by': i['by'],
    'role': i['role'],
    'state': i['state'],
    'for_me': i['email'] == _email(),
    'email': i['email'],
  });

  /// Here the id of an invitation is its key.
  @override
  Future<InvitationView> look(String key) async {
    if (_rows.failure case final failure?) throw failure;
    final i = _table('invitations').where((i) => i['id'] == key).firstOrNull;
    return i == null ? const InvitationView({'state': 'broken'}) : _view(i);
  }

  @override
  Future<void> stopInvitations(String key, {required bool all}) async {
    final i = _table('invitations').where((i) => i['id'] == key).firstOrNull;
    if (i == null) throw const TeamRefused('broken');
    _stopped.add(i['email']! as String);
    i['state'] = 'declined';
  }

  @override
  Future<List<InvitationView>> mine() async {
    _me;
    return [
      for (final i in _table('invitations'))
        if (i['email'] == _email() && i['state'] == 'waiting') _view(i),
    ];
  }

  @override
  Future<String?> answer(String invitationId, {required bool join}) async {
    final me = _me;
    final i = _invitation(invitationId);
    if (i['email'] != _email()) throw const AccessEnded();
    if (i['state'] != 'waiting') throw TeamRefused(i['state']! as String);
    i['state'] = join ? 'joined' : 'declined';
    if (!join) return null;
    final id = i['workspace_id']! as String;
    if (!_table('accounts').any((a) => a['id'] == me)) {
      _table('accounts').add({'id': me, 'name': ''});
    }
    _table('memberships')
      ..removeWhere((m) => m['workspace_id'] == id && m['account_id'] == me)
      ..add({
        'workspace_id': id,
        'account_id': me,
        'role': i['role'],
        'state': 'active',
        'joined_at': _now().toUtc().toIso8601String(),
        'invited_by': i['by_id'],
      });
    return id;
  }

  Map<String, Object?> _other(String workspaceId, String personId) {
    final row = _member(workspaceId, personId);
    if (row == null || row['role'] == 'owner') throw const ValueRefused();
    return row;
  }

  @override
  Future<void> changeRole(
    String workspaceId,
    String personId,
    MemberRole role,
  ) async {
    _manages(workspaceId);
    _other(workspaceId, personId)['role'] = role.name;
  }

  void _takeOut(String workspaceId, String personId, String? heir) {
    for (final table in [SyncTable.leads, SyncTable.tasks]) {
      for (final row in _open(table, workspaceId, personId).toList()) {
        _backend.serverWrites(table, row['id']! as String, workspaceId, {
          'assigned_to': heir,
        });
      }
    }
    _asks.removeWhere((_, person) => person == personId);
    _member(workspaceId, personId)!['state'] = 'removed';
  }

  @override
  Future<void> remove(
    String workspaceId,
    String personId, {
    String? heir,
  }) async {
    _manages(workspaceId);
    _other(workspaceId, personId);
    _takeOut(workspaceId, personId, heir);
  }

  String _owner(String workspaceId) =>
      _in(workspaceId).firstWhere((m) => m['role'] == 'owner')['account_id']!
          as String;

  @override
  Future<void> leave(String workspaceId) async {
    if (_role(workspaceId) == MemberRole.owner) throw const AccessEnded();
    _takeOut(workspaceId, _me, _owner(workspaceId));
  }

  @override
  Future<void> askOwner(String workspaceId, String? personId) async {
    if (_role(workspaceId) != MemberRole.owner) throw const AccessEnded();
    personId == null
        ? _asks.remove(workspaceId)
        : _asks[workspaceId] = personId;
  }

  @override
  Future<void> answerOwner(String workspaceId, {required bool accept}) async {
    if (_asks[workspaceId] != _me) throw const AccessEnded();
    _asks.remove(workspaceId);
    if (!accept) return;
    _member(workspaceId, _owner(workspaceId))!['role'] = 'admin';
    _member(workspaceId, _me)!['role'] = 'owner';
  }

  @override
  Future<List<WorkspaceLine>> workspaces() async {
    final me = _me;
    return [
      for (final m in _table('memberships'))
        if (m['account_id'] == me && m['state'] != 'removed')
          WorkspaceLine({
            'id': m['workspace_id'],
            'name': _table('workspaces')
                .firstWhere((w) => w['id'] == m['workspace_id'])['name'],
            'role': m['role'],
            'paused': m['state'] == 'paused',
            'plan': _plan(m['workspace_id']! as String).name,
            'owner': _name(_owner(m['workspace_id']! as String)),
          }),
    ];
  }
}
