import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension AlertKindWord on AlertKind {
  String word(Strings s) => switch (this) {
    AlertKind.hot => s.alertHot,
    AlertKind.lead => s.kindLead,
    AlertKind.assigned => s.alertAssigned,
    AlertKind.replied => s.kindReplied,
    AlertKind.approval => s.kindApproval,
    AlertKind.booked => s.kindBooked,
    AlertKind.document => s.alertDocument,
    AlertKind.opened => s.alertOpened,
    AlertKind.paid => s.kindPaid,
    AlertKind.words => s.kindWords,
    AlertKind.bounced => s.kindBounced,
    AlertKind.automation => s.kindAutomation,
    AlertKind.team => s.noticeKindTeam,
    AlertKind.connection => s.alertConnection,
  };
}

String alertRefusal(Strings s, String why) => switch (why) {
  'expired' || 'unknown' => s.alertCodeOld,
  _ => s.alertSlackFailed,
};
