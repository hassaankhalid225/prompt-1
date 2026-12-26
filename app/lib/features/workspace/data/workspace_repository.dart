import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:uuid/uuid.dart';

/// Where the device is, as far as it says.
typedef DevicePlace = ({String timeZone, String? country});

/// Opens the workspace of a person and makes it at their first sign-in.
class WorkspaceRepository {
  const WorkspaceRepository(this._server);

  final RowServer _server;

  static const _uuid = Uuid();

  /// Opens [wanted] when the person is in it, and otherwise the workspace they
  /// joined first.
  Future<MyWorkspace> open(
    Account account,
    DevicePlace place, {
    String? wanted,
  }) async {
    var person = (await _server.read(
      'accounts',
      where: {'id': account.id},
    )).firstOrNull;
    // The account was deleted while this device was still signed in.
    if (person == null) throw const SignInNeeded();
    if (person['deletion_requested_at'] case final String asked) {
      throw DeletionAsked(DateTime.parse(asked).add(const Duration(days: 30)));
    }
    final joined = await _joined(account, wanted);
    var id = joined?.id;
    if (id == null) {
      // A person starts with the usual formats of the place they are in.
      if (regions[place.country] case (_, final formats)) {
        final fields = {'region': place.country, ...formats.toRow()};
        await saveAccount(account.id, fields);
        person = {...person, ...fields};
      }
      id = await _create(account, person['name']! as String, place);
    }
    final own = {'workspace_id': id};
    final [workspaces, entitlements, setup, goals, facts, samples, rules] =
        await (
          _server.read('workspaces', where: {'id': id}),
          _server.read('entitlements', where: own),
          _server.read('onboarding', where: own),
          _server.read('goals', where: own),
          _server.read('profile_facts', where: own),
          _server.read('writing_samples', where: {...own, 'is_default': true}),
          _server.read('scoring_rules', where: own),
        ).wait.then(
          (all) => [all.$1, all.$2, all.$3, all.$4, all.$5, all.$6, all.$7],
        );
    // Access can end between the two reads.
    if (workspaces.isEmpty) throw const AccessEnded();
    final kinds = FactKind.values.asNameMap();
    final held =
        [
          for (final row in facts)
            if (row['deleted_at'] == null &&
                (row['state'] ?? 'confirmed') == 'confirmed' &&
                kinds.containsKey(row['kind']))
              row,
        ]..sort((a, b) {
          final order = (a['position']! as int).compareTo(
            b['position']! as int,
          );
          // Ids made one after the other sort in that order.
          return order != 0
              ? order
              : (a['id']! as String).compareTo(b['id']! as String);
        });
    final sample = samples
        .where((row) => row['deleted_at'] == null)
        .firstOrNull;
    final latest = rules.isEmpty ? null : latestRules(rules);
    return MyWorkspace(
      role: joined?.role ?? MemberRole.owner,
      savedRules: latest?['rules'] as Map<String, Object?>?,
      rulesVersion: latest?['version'] as int? ?? 0,
      person: person,
      workspace: workspaces.single,
      trialEndsAt: DateTime.parse(
        entitlements.single['trial_ends_at']! as String,
      ),
      setup: setup.single,
      goals: goals.single,
      facts: [
        for (final row in held)
          Fact(
            row['id']! as String,
            kinds[row['kind']]!,
            row['fields']! as Map<String, Object?>,
          ),
      ],
      sample: sample == null
          ? null
          : (id: sample['id']! as String, body: sample['body']! as String),
    );
  }

  Future<({String id, MemberRole role})?> _joined(
    Account account,
    String? wanted,
  ) async {
    final rows = await _server.read(
      'memberships',
      where: {'account_id': account.id, 'state': 'active'},
    );
    rows.sort(
      (a, b) =>
          (a['joined_at']! as String).compareTo(b['joined_at']! as String),
    );
    final row =
        rows.where((row) => row['workspace_id'] == wanted).firstOrNull ??
        rows.firstOrNull;
    return row == null
        ? null
        : (
            id: row['workspace_id']! as String,
            role: MemberRole.parse(row['role']),
          );
  }

  Future<String> _create(
    Account account,
    String accountName,
    DevicePlace place, {
    String? id,
    String? name,
  }) async {
    // Always the same id for a person, so two devices that sign in for the
    // first time together make one workspace, not two. Someone who left it
    // for good gets another one.
    id ??= _uuid.v5(account.id, 'first workspace');
    Future<void> create(String timeZone) => _server.createWorkspace(
      id: id!,
      name: name ?? WorkspaceName.startingFrom(accountName, account.email),
      timeZone: timeZone,
      country: place.country,
    );
    try {
      await create(place.timeZone);
    } on ValueRefused {
      // A zone the server does not know. The person can change it later.
      await create('UTC');
    }
    if (regions[place.country] case (_, final formats)) {
      await saveWorkspace(id, {
        'date_style': formats.date.name,
        'number_style': formats.number.name,
      });
    }
    return id;
  }

  /// One more workspace of the person's own. Returns its id.
  Future<String> create(
    Account account,
    DevicePlace place,
    String name, {
    required String currency,
    required bool team,
  }) async {
    final id = await _create(account, '', place, id: _uuid.v4(), name: name);
    await saveWorkspace(id, {'currency': currency, 'works_with_team': team});
    return id;
  }

  static Map<String, Object?> latestRules(List<Map<String, Object?>> rows) =>
      rows.reduce(
        (a, b) => (b['version']! as int) > (a['version']! as int) ? b : a,
      );

  /// Every kept version of the scoring rules, the newest first.
  Future<List<Map<String, Object?>>> rulesHistory(String workspaceId) async =>
      (await _server.read(
        'scoring_rules',
        where: {'workspace_id': workspaceId},
      ))..sort(
        (a, b) => (b['version']! as int).compareTo(a['version']! as int),
      );

  /// Throws [ValueRefused] when somebody else saved this version first.
  Future<void> saveRules(
    String workspaceId,
    int version,
    Map<String, Object?> rules,
  ) => _server.insert('scoring_rules', {
    'workspace_id': workspaceId,
    'version': version,
    'rules': rules,
  });

  // Saving -----------------------------------------------------------------

  Future<void> saveAccount(String id, Map<String, Object?> fields) =>
      _server.update('accounts', where: {'id': id}, fields: fields);

  Future<void> saveWorkspace(String id, Map<String, Object?> fields) =>
      _server.update('workspaces', where: {'id': id}, fields: fields);

  Future<void> saveSetup(String id, Map<String, Object?> fields) =>
      _server.update('onboarding', where: {'workspace_id': id}, fields: fields);

  Future<void> saveGoals(String id, Map<String, Object?> fields) =>
      _server.update('goals', where: {'workspace_id': id}, fields: fields);

  Future<Fact> addFact(
    String workspaceId,
    FactKind kind,
    Map<String, Object?> fields,
    int position,
  ) async {
    final id = _uuid.v7();
    await _server.insert('profile_facts', {
      'id': id,
      'workspace_id': workspaceId,
      'kind': kind.name,
      'fields': fields,
      'use_in_proposals': kind.useInProposals,
      'position': position,
    });
    return Fact(id, kind, fields);
  }

  Future<void> saveFact(String id, Map<String, Object?> fields) => _server
      .update('profile_facts', where: {'id': id}, fields: {'fields': fields});

  Future<void> removeFact(String id, {required bool removed}) => _server.update(
    'profile_facts',
    where: {'id': id},
    fields: {'deleted_at': removed ? _now() : null},
  );

  Future<({String id, String body})> addSample(
    String workspaceId,
    String name,
    String body,
  ) async {
    final id = _uuid.v7();
    await _server.insert('writing_samples', {
      'id': id,
      'workspace_id': workspaceId,
      'name': name,
      'body': body,
      'is_default': true,
    });
    return (id: id, body: body);
  }

  Future<void> saveSample(String id, String? body) => _server.update(
    'writing_samples',
    where: {'id': id},
    fields: body == null ? {'deleted_at': _now()} : {'body': body},
  );

  static String _now() => DateTime.now().toUtc().toIso8601String();
}
