import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tapish/core/server/supabase_call.dart';
import 'package:tapish/features/team/domain/team.dart';

/// The functions of supabase/migrations/20270106000015_team.sql.
class SupabaseTeam implements TeamServer {
  SupabaseTeam(this._client);

  final SupabaseClient _client;

  static const _reasons = {
    'no_seats', 'enough_today', 'wait', 'stopped', 'over', 'owns_enough', //
    'not_on_team', 'joined', 'declined', 'cancelled', 'ended', 'closed', 'gone',
  };

  Future<T> _call<T>(String name, [Map<String, Object?> values = const {}]) =>
      callSupabase(() async {
        try {
          return await _client.rpc<T>(name, params: values);
        } on PostgrestException catch (error) {
          if (_reasons.contains(error.message)) {
            throw TeamRefused(error.message);
          }
          rethrow;
        }
      });

  @override
  Future<TeamState> state(String workspaceId) async => TeamState(
    await _call<Map<String, Object?>>('team_state', {'workspace': workspaceId}),
  );

  @override
  Future<void> closeWelcome(String workspaceId) =>
      _call<void>('close_welcome', {'workspace': workspaceId});

  @override
  Future<Map<String, String>> invite(
    String workspaceId,
    List<String> addresses,
    MemberRole role,
    String note,
  ) async => (await _call<Map<String, Object?>>('invite_people', {
    'workspace': workspaceId,
    'addresses': addresses,
    'as_role': role.name,
    'note': note,
  })).cast<String, String>();

  Future<void> _change(String id, String action) =>
      _call<void>('change_invitation', {'invitation': id, 'action': action});

  @override
  Future<void> inviteAgain(String invitationId) =>
      _change(invitationId, 'again');

  @override
  Future<void> cancelInvitation(String invitationId) =>
      _change(invitationId, 'cancel');

  @override
  Future<InvitationView> look(String key) async => InvitationView(
    await _call<Map<String, Object?>>('see_invitation', {'key': key}),
  );

  @override
  Future<void> stopInvitations(String key, {required bool all}) async {
    if (!await _call<bool>('stop_invitations', {
      'key': key,
      'all_of_them': all,
    })) {
      throw const TeamRefused('broken');
    }
  }

  @override
  Future<List<InvitationView>> mine() async => [
    for (final row in await _call<List<Object?>>('my_invitations'))
      InvitationView(row! as Map<String, Object?>),
  ];

  @override
  Future<String?> answer(String invitationId, {required bool join}) =>
      _call<String?>('answer_invitation', {
        'invitation': invitationId,
        'join_it': join,
      });

  @override
  Future<void> changeRole(
    String workspaceId,
    String personId,
    MemberRole role,
  ) => _call<void>('change_role', {
    'workspace': workspaceId,
    'person': personId,
    'new_role': role.name,
  });

  @override
  Future<void> remove(String workspaceId, String personId, {String? heir}) =>
      _call<void>('remove_person', {
        'workspace': workspaceId,
        'person': personId,
        'heir': heir,
      });

  @override
  Future<void> leave(String workspaceId) =>
      _call<void>('leave_workspace', {'workspace': workspaceId});

  @override
  Future<void> askOwner(String workspaceId, String? personId) => _call<void>(
    'ask_ownership',
    {'workspace': workspaceId, 'person': personId},
  );

  @override
  Future<void> answerOwner(String workspaceId, {required bool accept}) =>
      _call<void>('answer_ownership', {
        'workspace': workspaceId,
        'accept': accept,
      });

  @override
  Future<List<WorkspaceLine>> workspaces() async => [
    for (final row in await _call<List<Object?>>('my_workspaces'))
      WorkspaceLine(row! as Map<String, Object?>),
  ];
}
