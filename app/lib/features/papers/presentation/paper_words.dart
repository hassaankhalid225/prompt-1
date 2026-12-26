import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/papers/domain/new_paper.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension KindWords on PaperKind {
  String word(Strings s) => switch (this) {
    PaperKind.proposal => s.proposalWord,
    PaperKind.contract => s.contractWord,
    PaperKind.invoice => s.invoiceWord,
  };

  /// The word where a line begins with it.
  String title(Strings s) => switch (this) {
    PaperKind.proposal => s.proposalTitle,
    PaperKind.contract => s.contractTitle,
    PaperKind.invoice => s.invoiceTitle,
  };

  TapishIconData get icon => switch (this) {
    PaperKind.proposal => TapishIcons.proposals,
    PaperKind.contract => TapishIcons.contracts,
    PaperKind.invoice => TapishIcons.receipt,
  };
}

extension PaperStatusWords on PaperStatus {
  String word(Strings s) => switch (this) {
    PaperStatus.draft => s.paperDraft,
    PaperStatus.sent => s.paperSent,
    PaperStatus.viewed => s.paperViewed,
    PaperStatus.accepted => s.paperAccepted,
    PaperStatus.declined => s.paperDeclined,
    PaperStatus.expired => s.paperExpired,
    PaperStatus.signed => s.paperYourTurn,
    PaperStatus.complete => s.paperSigned,
    PaperStatus.partial => s.paperPartial,
    PaperStatus.paid => s.paperPaid,
    PaperStatus.overdue => s.overdue,
    PaperStatus.cancelled => s.paperVoid,
  };

  TapishIconData get glyph => switch (this) {
    PaperStatus.draft => TapishIcons.glyphDocDraft,
    PaperStatus.sent => TapishIcons.glyphDocSent,
    PaperStatus.viewed => TapishIcons.glyphDocViewed,
    PaperStatus.accepted => TapishIcons.glyphDocAccepted,
    PaperStatus.declined => TapishIcons.glyphDocDeclined,
    PaperStatus.expired => TapishIcons.glyphDocExpired,
    PaperStatus.signed || PaperStatus.complete => TapishIcons.glyphDocSigned,
    PaperStatus.partial => TapishIcons.glyphDocPartial,
    PaperStatus.paid => TapishIcons.glyphDocPaid,
    PaperStatus.overdue => TapishIcons.glyphDocOverdue,
    PaperStatus.cancelled => TapishIcons.glyphDocDeclined,
  };
}

extension EveryWords on Every {
  String word(Strings s) => switch (this) {
    Every.week => s.everyWeek,
    Every.twoWeeks => s.everyTwoWeeks,
    Every.month => s.everyMonth,
    Every.quarter => s.everyQuarter,
    Every.year => s.everyYear,
  };
}

/// "INV-0004", or what it is before it has a number.
String paperName(Strings s, Paper paper) =>
    paper.number ?? s.paperDraftOf(paper.kind.word(s));

/// The day that matters next. Null when nothing is waited for.
String? paperDay(Strings s, Formats f, Paper p) {
  final ends = p.endsOn;
  if (p.kind == PaperKind.invoice && p.isDraft) {
    return p.days == null ? null : s.dueAfter(p.days!);
  }
  if (p.paidOn case final day?) return s.paidOnDay(f.day(day));
  if (ends == null || p.isOver) return null;
  return switch (p.kind) {
    PaperKind.proposal => s.validUntil(f.day(ends)),
    PaperKind.contract => s.signBy(f.day(ends)),
    PaperKind.invoice => s.dueOn(f.day(ends)),
  };
}

/// Why a paper was not sent. Null when the reason is about the email.
String? paperRefused(Strings s, String? reason) => switch (reason) {
  'gone' => s.sendGone,
  'sent' => s.sendAlready,
  'noClient' => s.sendNoClient,
  'marketplace' => s.sendMarketplace,
  'noTitle' => s.sendNoTitle,
  'noItems' => s.sendNoItems,
  'noText' => s.sendNoText,
  'fillIn' => s.sendFillIn,
  'noItemName' => s.sendNoItemName,
  'belowZero' || 'deposit' => s.sendBelowZero,
  'dateOver' => s.sendDateOver,
  'noPay' => s.sendNoPay,
  'plan' => s.sendPlan,
  'signature' => s.sendSignature,
  'site' => s.sendNoSite,
  'total' => s.sendTotal,
  'state' => s.sendState,
  _ => null,
};

/// One line of the history.
String eventWords(Strings s, Formats f, PaperEvent e, Paper p) {
  String? money(String name) => switch (e.facts[name]) {
    final num minor => f.money(Money(minor.toInt(), p.currency)),
    _ => null,
  };
  return switch (e.what) {
    'sent' =>
      e.fact('email').isEmpty ? s.eventLinkMade : s.eventSent(e.fact('email')),
    'opened' => s.eventOpened,
    'accepted' => s.eventAccepted(e.who),
    'declined' => s.eventDeclined(e.who),
    'asked' => s.eventAsked(e.who, e.fact('text')),
    'codeSent' => s.eventCodeSent,
    'codeRight' => s.eventCodeRight,
    'signed' => s.eventSigned(e.who),
    'signedByUs' => s.eventSignedByUs(e.who),
    'complete' => s.eventComplete,
    'withdrawn' => s.eventWithdrawn,
    'voided' => s.eventVoided,
    'expired' => s.eventExpired,
    'overdue' => s.eventOverdue,
    'reminded' => s.eventReminded,
    'saysPaid' => s.eventSaysPaid(e.who),
    'paid' => switch (money('minor')) {
      final paid? => s.eventPaid(paid),
      null => s.eventPaidAll,
    },
    'linkOff' => s.eventLinkOff,
    'linkOn' => s.eventLinkOn,
    _ => s.eventLinkReset,
  };
}

String quantityText(int thousandths, Formats f) =>
    decimalText(thousandths, 3, f.number);

String rateText(int rate, Formats f) => '${decimalText(rate, 3, f.number)}%';

/// "10%" or "EUR 50.00".
String cutText(Object? cut, String currency, Formats f) => switch (cut) {
  {'percent': final num percent} =>
    '${decimalText(percent.toInt(), 2, f.number)}%',
  {'minor': final num minor} => f.money(Money(minor.toInt(), currency)),
  _ => '',
};
