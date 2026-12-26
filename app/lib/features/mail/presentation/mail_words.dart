import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension ChannelWords on Channel {
  String word(Strings s) => switch (this) {
    Channel.email => s.channelEmail,
    Channel.marketplace => s.channelMarketplace,
    Channel.whatsapp => s.channelWhatsapp,
    Channel.phone => s.channelPhone,
    Channel.person => s.channelPerson,
    Channel.other => s.channelOther,
  };
}

extension ReasonWords on WriteReason {
  String word(Strings s) => switch (this) {
    WriteReason.asked => s.whyAsked,
    WriteReason.worked => s.whyWorked,
    WriteReason.business => s.whyBusiness,
  };
}

/// Where a message is. Null for what needs no word, such as an answer.
String? statusWords(Strings s, Formats f, Message m, DateTime now) =>
    switch (m.status) {
      MailStatus.draft => s.mailDraft,
      MailStatus.review => s.mailReview,
      MailStatus.queued => switch (m.sendAt?.toLocal()) {
        final at? when at.difference(now) > const Duration(minutes: 1) =>
          s.mailQueued(momentWords(s, f, at, now)),
        _ => s.mailSoon,
      },
      MailStatus.sending => s.mailSending,
      MailStatus.sent => s.mailSent,
      MailStatus.delivered => s.mailDelivered,
      MailStatus.delayed => s.mailDelayed,
      MailStatus.bounced => s.mailBounced,
      MailStatus.complained => s.mailComplained,
      MailStatus.notSent => s.mailNotSent,
      MailStatus.cancelled => s.mailCancelled,
      MailStatus.logged => s.loggedBy((m.channel ?? Channel.other).word(s)),
      MailStatus.received => null,
    };

String? heldWords(Strings s, String? held) => switch (held) {
  'quietHours' => s.heldQuiet,
  'dailyLimit' || 'personLimit' => s.heldLimit,
  'paused' || 'autopilotPaused' => s.heldPaused,
  _ => null,
};

String blockedWords(Strings s, String? reason) => switch (reason) {
  'bounced' => s.blockedBounced,
  'complained' => s.blockedComplained,
  'unsubscribed' => s.blockedUnsubscribed,
  'askedToStop' => s.blockedAsked,
  _ => s.blockedByYou,
};

/// Why the server did not take an email or a sequence.
String refusedWords(Strings s, Formats f, MailAnswer answer) {
  final look = answer.look;
  return switch (answer.refused) {
    'noAddress' => s.errNoAddress,
    'noSubject' => s.errNoSubject,
    'noMessage' => s.errNoMessage,
    'fillIn' => s.errFillIn,
    'missing' => s.errMissing,
    'badTime' => s.errBadTime,
    'tooLong' => s.errTooLong,
    'nameReserved' => s.errNameReserved,
    'marketplace' => s.errMarketplace(look.marketplace ?? ''),
    'blocked' => blockedWords(s, look.blocked),
    'noPostalAddress' => s.errPostal,
    'paused' => s.errPaused(
      f.day((look.pausedUntil ?? DateTime.now()).toLocal()),
    ),
    'dailyLimit' => s.errDaily(look.today),
    'firstLimit' => s.errFirst(look.firstLimit),
    'off' => s.errOff,
    'ended' => s.errEnded,
    'plan' => s.errPlanSequences,
    'offline' => s.errOffline,
    _ => s.errGone,
  };
}

String endWords(Strings s, Enrolment e) => switch (e.reason) {
  _ when e.state == EnrolmentState.finished => s.endDone,
  'replied' || 'markedReplied' => s.endReplied,
  'unsubscribed' ||
  'askedToStop' ||
  'complained' ||
  'doNotContact' => s.endUnsubscribed,
  'bounced' => s.endFailed,
  'moved' => s.endMoved,
  'notReviewed' => s.endNotReviewed,
  'removed' || 'sequenceDeleted' => s.endByYou,
  _ => s.endLead,
};

/// How an email of a sequence will be sent.
String asksWords(Strings s, String? asks) => switch (asks) {
  null => s.stepAuto,
  'firstEmail' => s.stepFirst,
  'fillIn' || 'missing' => s.stepFill,
  _ => s.stepAsks,
};
