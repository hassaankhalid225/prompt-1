import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/billing/presentation/billing_words.dart';
import 'package:tapish/features/support/presentation/support_words.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String stageWord(Strings s, Object? stage) =>
    LeadStage.values.asNameMap()[stage]?.word(s) ?? '';
String bandWord(Strings s, Object? band) =>
    HeatBand.values.asNameMap()[band]?.word(s) ?? '';

extension StartWords on StartKind {
  String word(Strings s) => switch (this) {
    StartKind.leadCaptured => s.startLeadCaptured,
    StartKind.bandReached => s.startBandReached,
    StartKind.belowLine => s.autoDismiss,
    StartKind.stageChanged => s.startStageChanged,
    StartKind.noReply => s.startNoReply,
    StartKind.replied => s.startReplied,
    StartKind.booked => s.startBooked,
    StartKind.taskOverdue => s.startTaskOverdue,
    StartKind.proposalAccepted => s.startProposalAccepted,
    StartKind.contractSigned => s.startContractSigned,
    StartKind.invoiceSent => s.startInvoiceSent,
    StartKind.invoicePaid => s.startInvoicePaid,
    StartKind.invoiceOverdue => s.startInvoiceOverdue,
  };
}

extension ActionWords on ActionKind {
  String word(Strings s) => switch (this) {
    ActionKind.wait => s.doWait,
    ActionKind.task => s.doTask,
    ActionKind.notify => s.doNotify,
    ActionKind.tag => s.doTag,
    ActionKind.stage => s.doStage,
    ActionKind.sequence => s.doSequence,
    ActionKind.webhook => s.doHook,
    ActionKind.onlyIf => s.doOnlyIf,
    ActionKind.dismiss => s.autoDismiss,
  };

  TapishIconData get icon => switch (this) {
    ActionKind.wait => TapishIcons.time,
    ActionKind.task => TapishIcons.check,
    ActionKind.notify => TapishIcons.bell,
    ActionKind.tag => TapishIcons.leads,
    ActionKind.stage => TapishIcons.pipeline,
    ActionKind.sequence => TapishIcons.mail,
    ActionKind.webhook => TapishIcons.link,
    ActionKind.onlyIf || ActionKind.dismiss => TapishIcons.eye,
  };
}

extension ConditionWords on ConditionField {
  String word(Strings s) => switch (this) {
    ConditionField.direct => s.condDirect,
    ConditionField.client => s.condClient,
    ConditionField.band => s.condBand,
    ConditionField.stage => s.condStage,
    ConditionField.tag => s.condTag,
  };

  String valueWord(Strings s, String value) => switch ((this, value)) {
    (ConditionField.direct, 'yes') => s.condDirectYes,
    (ConditionField.direct, _) => s.condDirectNo,
    (ConditionField.client, 'new') => s.condClientNew,
    (ConditionField.client, _) => s.condClientReturning,
    (ConditionField.band, _) => bandWord(s, value),
    (ConditionField.stage, _) => stageWord(s, value),
    (ConditionField.tag, _) => value,
  };
}

/// Name and explanation of the ones that ship with the app.
(String, String) builtInWords(Strings s, Automation automation) =>
    switch (automation.builtIn) {
      'tellHot' => (s.autoTellHot, s.autoTellHotText),
      'quietLead' => (s.autoQuiet, s.autoQuietText),
      'followProposal' => (s.autoFollow, s.autoFollowText),
      'dismissBelow' => (s.autoDismiss, s.autoDismissText),
      _ => (automation.name, ''),
    };

String doneWords(Strings s, Done done) {
  final title = done.fact('title');
  final name = done.fact('name');
  return switch (done.what) {
    'emailSent' => s.doneEmail(title, name),
    'taskMade' => s.doneTask(title),
    'tagged' => s.doneTagged(title, done.fact('tag')),
    'moved' => s.doneMoved(title, stageWord(s, done.fact('stage'))),
    'dismissed' => s.doneDismissed(title),
    'documentMade' => s.doneDocumentMade(title),
    'documentSent' => s.doneDocumentSent(title, name),
    'asked' => s.doneAsked(title, name),
    'sequenceStarted' => s.doneStarted(title, name),
    'followUpsStopped' => s.doneStopped(title, name),
    'followUpsFinished' => s.doneFinished(title, name),
    _ => s.doneFailed(title),
  };
}

/// Notices about the plan say what happened and when, or which plan.
String _planNotice(Strings s, Formats f, String words) {
  final at = words.indexOf(':');
  if (at < 0) return words;
  final about = words.substring(at + 1);
  final day = switch (DateTime.tryParse(about)) {
    final time? => f.day(time.toLocal()),
    _ => about,
  };
  final plan = planWord(s, PlanName.parse(about) ?? PlanName.pro);
  return switch (words.substring(0, at)) {
    'trialEnds' => s.noticeTrialEnds(day),
    'trialOver' => s.noticeTrialOver,
    'renews' => s.noticeRenews(day),
    'problem' => s.noticeProblem(day),
    'bought' => s.noticeBought(plan),
    'ended' => s.noticeEnded(plan),
    _ => words,
  };
}

String noticeWords(Strings s, Formats f, Notice notice) =>
    switch (notice.kind) {
      'lead' => leadNotice(s, notice.words),
      'team' => teamNotice(s, notice.words),
      'support' => supportNotice(s, notice.words),
      'plan' => _planNotice(s, f, notice.words),
      'replied' => s.noticeReplied(notice.words),
      'approval' => s.noticeApproval(notice.words),
      'bounced' => s.noticeBounced(notice.words),
      'automation' => s.noticeAutomation(notice.words),
      _ => notice.words,
    };
