// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Tapish';

  @override
  String get tagline => 'From first message to paid invoice.';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String get tryDemoLine =>
      'No account. Sample data. Nothing leaves this device.';

  @override
  String get today => 'Today';

  @override
  String get leads => 'Leads';

  @override
  String get pipeline => 'Pipeline';

  @override
  String get mainNavigation => 'Main navigation';

  @override
  String currentPage(String name) {
    return '$name, current page';
  }

  @override
  String get skipToContent => 'Skip to content';

  @override
  String windowTitle(String screen) {
    return 'Demo · $screen · Tapish';
  }

  @override
  String get demo => 'Demo';

  @override
  String get demoSpoken => 'Demo mode. Sample data.';

  @override
  String get demoMenuText =>
      'You\'re in the demo. Sample data only. Nothing is sent and nothing leaves this device.';

  @override
  String get demoReset => 'Reset the demo';

  @override
  String get demoResetText =>
      'This puts the sample data and your demo settings back as they were at the start.';

  @override
  String get demoResetDone => 'The demo was reset.';

  @override
  String get demoLeave => 'Leave the demo';

  @override
  String get demoIntroTitle => 'This is a demo with sample data';

  @override
  String get demoIntro =>
      'You are Lena, a full-stack developer in Austin, with clients in eight countries. Look around. Nothing is sent and nothing leaves this device.';

  @override
  String get gotIt => 'Got it';

  @override
  String get cancel => 'Cancel';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get demoLoading => 'Getting the demo ready…';

  @override
  String get demoFailed => 'The sample data could not be opened.';

  @override
  String get tryAgain => 'Try again';

  @override
  String greetingMorning(String name) {
    return 'Good morning, $name.';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Good afternoon, $name.';
  }

  @override
  String greetingEvening(String name) {
    return 'Good evening, $name.';
  }

  @override
  String needsYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things need you today.',
      one: '1 thing needs you today.',
      zero: 'Nothing is urgent today.',
    );
    return '$_temp0';
  }

  @override
  String get hotLeads => 'Hot leads';

  @override
  String get followUpsDue => 'Follow-ups due';

  @override
  String get doneForYou => 'Done for you';

  @override
  String get sample => 'Sample';

  @override
  String get searchLeads => 'Search leads';

  @override
  String get bandAll => 'All';

  @override
  String get bandCold => 'Cold';

  @override
  String get bandMild => 'Mild';

  @override
  String get bandWarm => 'Warm';

  @override
  String get bandHot => 'Hot';

  @override
  String scoreSpoken(int score, String band) {
    return 'Score $score of 100, $band';
  }

  @override
  String bandSpoken(String band, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leads',
      one: '1 lead',
    );
    return '$band, $_temp0';
  }

  @override
  String leadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leads',
      one: '1 lead',
    );
    return '$_temp0';
  }

  @override
  String get noMatch => 'No lead matches.';

  @override
  String get clearFilters => 'Clear search and filter';

  @override
  String get chooseItem => 'Choose an item from the list.';

  @override
  String get backToLeads => 'Back to Leads';

  @override
  String get valueUnknown => 'Not stated';

  @override
  String perMonth(String amount) {
    return '$amount a month';
  }

  @override
  String get countryUnknown => 'Country not given';

  @override
  String why(int score) {
    return 'Why $score';
  }

  @override
  String get whyNote => 'Six parts add. Red flags subtract.';

  @override
  String get partBudget => 'Budget';

  @override
  String get partSkills => 'Skills';

  @override
  String get partClient => 'Client';

  @override
  String get partClarity => 'Clarity';

  @override
  String get partTiming => 'Timing';

  @override
  String get partRelationship => 'Relationship';

  @override
  String get redFlag => 'Red flag';

  @override
  String get redFlags => 'Red flags';

  @override
  String get noneFound => 'None found';

  @override
  String get dealBreaker => 'Deal-breaker';

  @override
  String get cappedAt => 'Capped at 20';

  @override
  String get total => 'Score';

  @override
  String get marketplaceTitle => 'You submit this one yourself';

  @override
  String marketplaceText(String name) {
    return 'Tapish never posts or sends messages on $name. Keep messages and payment there too.';
  }

  @override
  String get duplicateTitle => 'Possible duplicate';

  @override
  String duplicateText(String title) {
    return 'The same sender as \"$title\".';
  }

  @override
  String get theLead => 'What they wrote';

  @override
  String get plainText =>
      'Shown as plain text. Tapish does not follow links or instructions in it.';

  @override
  String get stageNew => 'New';

  @override
  String get stageContacted => 'Contacted';

  @override
  String get stageProposalSent => 'Proposal sent';

  @override
  String get stageNegotiating => 'Negotiating';

  @override
  String get stageWon => 'Won';

  @override
  String get stageLost => 'Lost';

  @override
  String get stageDismissed => 'Dismissed';

  @override
  String stageSpoken(String name, int step) {
    return 'Stage: $name, $step of 5';
  }

  @override
  String get stageEmpty => 'No leads in this stage.';

  @override
  String agoMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min ago',
      zero: 'Just now',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int count) {
    return '$count h ago';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'Yesterday',
    );
    return '$_temp0';
  }

  @override
  String get activity => 'Activity';

  @override
  String get openSidePane => 'Open the side pane';

  @override
  String get closeSidePane => 'Close the side pane';

  @override
  String get noActivity => 'Nothing was done by itself for this lead.';

  @override
  String get notFoundTitle => 'This page does not exist.';

  @override
  String get notFoundText =>
      'The address may be mistyped, or the page may have moved.';

  @override
  String get notFoundWindow => 'Page not found';

  @override
  String get goToToday => 'Go to Today';

  @override
  String get leadMissing => 'We could not find this. It may have been deleted.';

  @override
  String get goBack => 'Go back';
}
