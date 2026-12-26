import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension RelationshipWords on Relationship {
  String word(Strings s) => switch (this) {
    Relationship.pastClient => s.knowPast,
    Relationship.referral => s.reasonReferral,
    Relationship.contactedMe => s.knowContacted,
    Relationship.invitedMe => s.knowInvited,
    Relationship.publicPost => s.knowPublic,
    Relationship.notSure => s.knowUnsure,
  };
}

extension SourceWords on LeadSource {
  String word(Strings s) => switch (this) {
    LeadSource.pasted => s.capturedPasted,
    LeadSource.shared => s.capturedShared,
    LeadSource.booking => s.originBooking,
    LeadSource.form => s.cameForm,
    LeadSource.webhook => s.cameHook,
    LeadSource.email => s.cameMail,
    LeadSource.import => s.cameImport,
    LeadSource.api => s.cameApi,
    LeadSource.jobBoard => s.cameBoard,
    _ => s.capturedTyped,
  };

  TapishIconData get icon => switch (this) {
    LeadSource.pasted => TapishIcons.copy,
    LeadSource.shared => TapishIcons.share,
    LeadSource.booking => TapishIcons.calendar,
    LeadSource.form => TapishIcons.form,
    LeadSource.webhook || LeadSource.api => TapishIcons.link,
    LeadSource.email => TapishIcons.mail,
    LeadSource.import => TapishIcons.download,
    LeadSource.jobBoard => TapishIcons.search,
    _ => TapishIcons.edit,
  };
}
