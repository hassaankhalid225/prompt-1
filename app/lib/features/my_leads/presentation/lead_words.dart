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
  /// Only the ways in that exist so far have their own words.
  String word(Strings s) => switch (this) {
    LeadSource.pasted => s.capturedPasted,
    LeadSource.shared => s.capturedShared,
    LeadSource.booking => s.originBooking,
    _ => s.capturedTyped,
  };

  TapishIconData get icon => switch (this) {
    LeadSource.pasted => TapishIcons.copy,
    LeadSource.shared => TapishIcons.share,
    LeadSource.booking => TapishIcons.calendar,
    _ => TapishIcons.edit,
  };
}
