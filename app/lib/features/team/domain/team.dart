import 'package:flutter/foundation.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/billing/domain/billing.dart';

/// The roles of a workspace, the strongest first.
enum MemberRole {
  owner,
  admin,
  member;

  static MemberRole parse(Object? name) =>
      values.firstWhere((role) => role.name == name, orElse: () => member);

  /// The ones a person can be given.
  static const List<MemberRole> given = [admin, member];

  bool get manages => this != member;
}

@immutable
class TeamPerson {
  const TeamPerson(this._json);

  final Map<String, Object?> _json;

  String get id => _json['id']! as String;
  String get name => _json['name'] as String? ?? '';

  /// Told to managers, and to the person about themselves.
  String? get email => _json['email'] as String?;
  MemberRole get role => MemberRole.parse(_json['role']);
  bool get paused => _json['state'] == 'paused';
  int get openLeads => _json['open_leads'] as int? ?? 0;
  int get openTasks => _json['open_tasks'] as int? ?? 0;
  int get sequences => _json['sequences'] as int? ?? 0;
}

/// An invitation that waits, as the managers see it.
@immutable
class Invitation {
  const Invitation(this._json);

  final Map<String, Object?> _json;

  String get id => _json['id']! as String;
  String get email => _json['email']! as String;
  MemberRole get role => MemberRole.parse(_json['role']);
  String get by => _json['by'] as String? ?? '';
  DateTime get endsAt => DateTime.parse(_json['ends_at']! as String);
  DateTime get sentAt => DateTime.parse(_json['sent_at']! as String);
}

/// The people of the open workspace, as the signed-in person may see them.
@immutable
class TeamState {
  const TeamState(this.json);

  final Map<String, Object?> json;

  static const empty = TeamState({'plan': 'free', 'role': 'owner'});

  List<Map<String, Object?>> _list(String key) =>
      (json[key] as List<Object?>? ?? const []).cast<Map<String, Object?>>();

  PlanName get plan => PlanName.parse(json['plan']) ?? PlanName.free;
  bool get onTeam => plan == PlanName.team;
  MemberRole get role => MemberRole.parse(json['role']);
  int get used => json['used'] as int? ?? 1;
  int get seats => json['seats'] as int? ?? 5;
  int get left => seats - used;
  List<TeamPerson> get people => [
    for (final p in _list('people')) TeamPerson(p),
  ];
  List<Invitation> get invitations => [
    for (final i in _list('invitations')) Invitation(i),
  ];

  /// The people who can have leads and tasks now.
  List<TeamPerson> get active => [
    for (final p in people)
      if (!p.paused) p,
  ];

  /// The name of somebody who is or was here.
  ({String name, bool here})? who(String id) {
    for (final p in people) {
      if (p.id == id) return (name: p.name, here: true);
    }
    final former = json['former'] as Map<String, Object?>?;
    return switch (former?[id]) {
      final String name => (name: name, here: false),
      _ => null,
    };
  }

  /// Somebody is asked to become the owner.
  ({String to, String by, DateTime endsAt})? get ownerAsk =>
      switch (json['owner_ask']) {
        {
          'to': final String to,
          'by': final String by,
          'ends_at': final String at,
        } =>
          (to: to, by: by, endsAt: DateTime.parse(at)),
        _ => null,
      };

  /// Who invited the person, until they closed the welcome.
  String? get welcomeBy => switch (json['welcome']) {
    {'by': final String by} => by,
    _ => null,
  };
}

/// An invitation as the invited person sees it.
@immutable
class InvitationView {
  const InvitationView(this._json);

  final Map<String, Object?> _json;

  /// waiting, joined, declined, cancelled, ended, closed, gone or broken.
  String get state => _json['state']! as String;
  String get id => _json['id'] as String? ?? '';
  String get workspace => _json['workspace'] as String? ?? '';
  String get by => _json['by'] as String? ?? '';
  MemberRole get role => MemberRole.parse(_json['role']);

  /// The signed-in person is the invited one.
  bool get forMe => _json['for_me'] == true;
  String get email => _json['email'] as String? ?? '';
}

/// A workspace of the person, for the list to switch between.
@immutable
class WorkspaceLine {
  const WorkspaceLine(this._json);

  final Map<String, Object?> _json;

  String get id => _json['id']! as String;
  String get name => _json['name']! as String;
  MemberRole get role => MemberRole.parse(_json['role']);
  bool get paused => _json['paused'] == true;
  PlanName get plan => PlanName.parse(_json['plan']) ?? PlanName.free;
  bool get trial => _json['trial'] == true;
  String get owner => _json['owner'] as String? ?? '';
  int get unread => _json['unread'] as int? ?? 0;
}

/// The server said no and why: no_seats, enough_today, wait, stopped, over,
/// owns_enough, not_on_team, or the state of an invitation.
class TeamRefused extends ServerTrouble {
  const TeamRefused(this.why);

  final String why;
}

/// The people of a workspace, and the workspaces of a person. Each call throws
/// a [SyncFailure] when it fails.
abstract interface class TeamServer {
  Future<TeamState> state(String workspaceId);
  Future<void> closeWelcome(String workspaceId);

  /// What happened to each address: sent, not_an_address, yours, member,
  /// invited or stopped.
  Future<Map<String, String>> invite(
    String workspaceId,
    List<String> addresses,
    MemberRole role,
    String note,
  );
  Future<void> inviteAgain(String invitationId);
  Future<void> cancelInvitation(String invitationId);

  /// Works without signing in.
  Future<InvitationView> look(String key);
  Future<void> stopInvitations(String key, {required bool all});
  Future<List<InvitationView>> mine();

  /// Returns the workspace that was joined.
  Future<String?> answer(String invitationId, {required bool join});

  Future<void> changeRole(String workspaceId, String personId, MemberRole role);
  Future<void> remove(String workspaceId, String personId, {String? heir});
  Future<void> leave(String workspaceId);

  /// Null takes the question back.
  Future<void> askOwner(String workspaceId, String? personId);
  Future<void> answerOwner(String workspaceId, {required bool accept});

  Future<List<WorkspaceLine>> workspaces();
}

/// The addresses in a text, separated by commas, spaces or new lines. Each
/// stands in it once.
List<String> addressesIn(String text) => {
  for (final part in text.toLowerCase().split(RegExp(r'[\s,;]+')))
    if (part.isNotEmpty) part,
}.toList();
