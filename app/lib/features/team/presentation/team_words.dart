import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension RoleWords on MemberRole {
  String word(Strings s) => switch (this) {
    MemberRole.owner => s.roleOwner,
    MemberRole.admin => s.roleAdmin,
    MemberRole.member => s.roleMember,
  };

  String line(Strings s) => switch (this) {
    MemberRole.owner => s.roleOwnerLine,
    MemberRole.admin => s.roleAdminLine,
    MemberRole.member => s.roleMemberLine,
  };
}

/// How a person is called in lists.
String personName(Strings s, TeamPerson person) =>
    person.name.isNotEmpty ? person.name : person.email ?? s.teamNewMember;

/// Who a record belongs to, also when they have left. Null when nobody does.
String? assignedName(Strings s, TeamState? team, String? id) {
  if (id == null || team == null) return null;
  return switch (team.who(id)) {
    (:final name, here: true) => name.isEmpty ? s.teamNewMember : name,
    (:final name, here: false) => s.personGone(name),
    null => null,
  };
}

String teamProblem(Strings s, SyncFailure failure, {int left = 0}) =>
    switch (failure) {
      NoConnection() => s.noServer,
      TeamRefused(why: 'no_seats') => s.teamTooMany(left),
      TeamRefused(why: 'enough_today') => s.teamEnoughToday,
      TeamRefused(why: 'wait') => s.teamWaitHour,
      TeamRefused(why: 'owns_enough') => s.teamOwnsEnough,
      TeamRefused(why: 'not_on_team') => s.teamNoPlan,
      _ => s.teamFailed,
    };

/// What happened to an address, in words. Null when the invitation went out.
String? addressProblem(Strings s, String email, String answer) =>
    switch (answer) {
      'sent' => null,
      'yours' => s.teamIsYours,
      'member' => s.teamIsMember(email),
      'invited' => s.teamIsInvited(email),
      'stopped' => s.teamIsStopped(email),
      _ => s.teamNotAddress(email),
    };

String teamNotice(Strings s, String words) {
  final at = words.indexOf(':');
  final about = words.substring(at + 1);
  return switch (at < 0 ? '' : words.substring(0, at)) {
    'lead' => s.noticeLeadYours(about),
    'task' => s.noticeTaskYours(about),
    'joined' => s.noticeJoined(about),
    'declined' => s.noticeDeclined(about),
    'left' => s.noticeLeft(about),
    'role' => s.noticeRole(MemberRole.parse(about).word(s)),
    'keyMade' => s.noticeKeyMade(about),
    'keyGone' => s.noticeKeyGone(about),
    'hookStopped' => s.noticeHookStopped(about),
    'chatStopped' => s.noticeChatStopped(about),
    'calendarStopped' => s.noticeCalendarStopped(about),
    'setupLeft' => s.noticeSetupLeft(about),
    'owner_ask' => s.noticeOwnerAsk(about),
    'owner_yes' => s.noticeOwnerYes(about),
    'owner_no' => s.noticeOwnerNo(about),
    _ => words,
  };
}
