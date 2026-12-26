import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String topicWord(Strings s, SupportTopic topic) => switch (topic) {
  SupportTopic.problem => s.helpProblem,
  SupportTopic.howto => s.helpHowTo,
  SupportTopic.plan => s.helpPlan,
  SupportTopic.account => s.helpAccount,
  SupportTopic.abuse => s.helpAbuse,
  SupportTopic.idea => s.helpIdea,
};

String supportProblem(Strings s, SyncFailure failure) => switch (failure) {
  SupportRefused(why: 'words') => s.helpTooShort,
  SupportRefused(why: 'address') => s.helpAddressWrong,
  SupportRefused(why: 'too_many') => s.helpTooMany,
  NoConnection() => s.helpOffline,
  _ => s.helpFailed,
};

/// A notice from support. The server writes what staff did in full.
String supportNotice(Strings s, String words) {
  final at = words.indexOf(':');
  final (what, rest) = at < 0
      ? (words, '')
      : (words.substring(0, at), words.substring(at + 1));
  return switch (what) {
    'asked' => s.supportNoticeAsked(rest),
    'ended' => s.supportNoticeEnded,
    'answered' => s.supportNoticeAnswered(rest),
    _ => rest.isEmpty ? words : rest,
  };
}

/// The kind of a record in the audit log.
String auditKind(Strings s, String kind) => switch (kind) {
  'leads' => s.auditLead,
  'clients' => s.auditClient,
  'papers' => s.auditPaper,
  'projects' => s.auditProject,
  'payments' => s.auditPayment,
  'costs' => s.auditCost,
  'schedules' => s.auditSchedule,
  'automations' => s.auditAutomation,
  'sequences' => s.auditSequence,
  'templates' => s.auditTemplate,
  'workspaces' => s.auditWorkspace,
  'memberships' => s.auditMember,
  'autopilot' => s.auditAutopilot,
  'paper_settings' => s.auditPaperSettings,
  'mail_settings' => s.auditMailSettings,
  'scoring_rules' => s.auditScoring,
  'approvals' => s.auditApproval,
  'suppressions' => s.auditBlocked,
  'booking_pages' => s.auditBooking,
  'goals' => s.auditGoal,
  'audit' => s.auditLog,
  'lead_forms' => s.auditForm,
  'lead_hooks' => s.auditHook,
  'api_keys' => s.auditKey,
  'endpoints' => s.auditEndpoint,
  _ => kind.replaceAll('_', ' '),
};

String _did(Strings s, String action) => switch (action) {
  'give_plan' => s.didGivePlan,
  'extend_trial' => s.didExtendTrial,
  'limit' => s.didLimit,
  'end_limit' => s.didEndLimit,
  'pause_sending' => s.didPause,
  'resume_sending' => s.didResume,
  'suspend' => s.didSuspend,
  'restore' => s.didRestore,
  'flag_room' => s.didFeature,
  _ => action.replaceAll('_', ' '),
};

/// What support opened: a list, or one record with its title.
String lookWords(Strings s, SupportLook look) {
  final [kind, ...rest] = look.what.split(':');
  final name = auditKind(s, kind);
  return rest.firstOrNull == 'list'
      ? s.accessLookedList(name)
      : look.title.isEmpty
      ? name
      : s.auditNamed(name, look.title);
}

String auditWords(Strings s, AuditRow row) {
  if (row.what == 'support') {
    return switch (row.kind) {
      'looked' => s.auditSupportLooked(row.title),
      'ask_access' => s.auditSupportAsked(row.title),
      _ => s.auditSupportDid(_did(s, row.kind), row.title),
    };
  }
  final kind = auditKind(s, row.kind);
  final name = row.title.isEmpty ? kind : s.auditNamed(kind, row.title);
  return switch (row.what) {
    'created' => s.auditCreated(name),
    'deleted' => s.auditDeleted(name),
    'restored' => s.auditRestored(name),
    'exported' => s.auditExported(name),
    _ => s.auditChanged(name),
  };
}
