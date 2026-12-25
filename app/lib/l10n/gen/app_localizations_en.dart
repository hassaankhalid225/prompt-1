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

  @override
  String get welcomeHeading => 'Every lead in one place.';

  @override
  String get welcomeLine1 => 'See which leads are worth your time.';

  @override
  String get welcomeLine2 =>
      'Tapish prepares the proposals, follow-ups and invoices. You approve what goes out.';

  @override
  String get createFree => 'Create free account';

  @override
  String get createFreeLine =>
      'Pro features are free for 21 days. No card needed. After that you stay on the Free plan unless you choose to pay.';

  @override
  String get signIn => 'Sign in';

  @override
  String get welcomeOffline =>
      'You are offline. You can still try the sample data.';

  @override
  String get welcomeNoBackend =>
      'This build runs on sample data only. Accounts are not set up in it.';

  @override
  String get needsConnection => 'Needs a connection';

  @override
  String get createTitle => 'Create your account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordHelp => 'At least 10 characters.';

  @override
  String get show => 'Show';

  @override
  String get hide => 'Hide';

  @override
  String get createAccount => 'Create account';

  @override
  String get emailLinkInstead => 'Email me a sign-in link instead';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get newHere => 'New here? Create an account';

  @override
  String get trySample => 'Try with sample data';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get emailLink => 'Email me a sign-in link';

  @override
  String get noticePage => 'Sign in to open that page.';

  @override
  String get noticeSignedOut => 'You are signed out.';

  @override
  String get emailEmpty => 'Enter your email address.';

  @override
  String get emailInvalid => 'This does not look like an email address.';

  @override
  String get passwordEmpty => 'Enter your password.';

  @override
  String get passwordShort => 'Use at least 10 characters.';

  @override
  String get passwordLong => 'Use 72 characters or fewer.';

  @override
  String get passwordLeaked =>
      'This password has appeared in a data leak, so it is not safe. Please choose another.';

  @override
  String get capsLock => 'Caps Lock is on.';

  @override
  String get noServer =>
      'We could not reach Tapish. Check your connection and try again.';

  @override
  String get somethingWrong =>
      'Something went wrong on our side. Try again in a few minutes.';

  @override
  String get tooMany =>
      'Too many tries. Please wait a few minutes and try again.';

  @override
  String get wrongPassword =>
      'The email or password is not right. Try again, or use an email link.';

  @override
  String get checkEmail => 'Check your email';

  @override
  String checkEmailText(String email) {
    return 'We sent a 6-digit code and a link to $email. Enter the code here, or open the link on this device. Both work for 15 minutes.';
  }

  @override
  String get code => 'Code';

  @override
  String get continueLabel => 'Continue';

  @override
  String get sendAgain => 'Send again';

  @override
  String sendAgainIn(String time) {
    return 'Send again in $time';
  }

  @override
  String get sentAgain => 'We sent a new email.';

  @override
  String get differentEmail => 'Use a different email';

  @override
  String get codeWrong => 'That code is not right. Check it and try again.';

  @override
  String get codeExpired => 'That code has expired.';

  @override
  String get codeCancelled => 'Too many wrong codes. Ask for a new one.';

  @override
  String get sendNewCode => 'Send a new code';

  @override
  String get emailLimit =>
      'We have sent several emails already. Please wait an hour before asking again.';

  @override
  String sampleMail(String code) {
    return 'This build has no email service. The code is $code.';
  }

  @override
  String signInAs(String email) {
    return 'Sign in as $email?';
  }

  @override
  String get linkExpired =>
      'This link has expired or was already used. A link works once and for 15 minutes.';

  @override
  String get sendNewLink => 'Send a new link';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get sendReset => 'Send reset email';

  @override
  String resetSent(String email) {
    return 'If there is an account for $email, we have sent an email with a link to set a new password. The link works for 15 minutes.';
  }

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get setPasswordTitle => 'Set a new password';

  @override
  String get choosePasswordTitle => 'Choose your password';

  @override
  String get choosePasswordText =>
      'Your account is ready. Choose a password to sign in with, or skip this and use an email code each time.';

  @override
  String get saveAndSignIn => 'Save and sign in';

  @override
  String get savePassword => 'Save password';

  @override
  String get skip => 'Skip for now';

  @override
  String get sendNewReset => 'Send a new reset email';

  @override
  String get account => 'Account';

  @override
  String signedInAs(String email) {
    return 'You are signed in as $email.';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get working => 'Working…';

  @override
  String get startLoading => 'Opening your workspace…';

  @override
  String get couldNotLoad =>
      'We could not load this. Check your connection and try again.';

  @override
  String get notSaved => 'We could not save your change. It is still here.';

  @override
  String get saved => 'Saved';

  @override
  String counter(String count, String limit) {
    return '$count of $limit';
  }

  @override
  String cutText(String limit) {
    return 'This was longer than $limit characters. The rest was left out.';
  }

  @override
  String stepOf(int n, int all) {
    return 'Step $n of $all';
  }

  @override
  String get skipSetup => 'Skip setup';

  @override
  String get back => 'Back';

  @override
  String get aboutTitle => 'What do you do?';

  @override
  String get yourName => 'Your name';

  @override
  String get iWork => 'I work';

  @override
  String get onMyOwn => 'On my own';

  @override
  String get withTeam => 'With a team';

  @override
  String get teamName => 'Team or company name';

  @override
  String get nameRules =>
      'Use 2 to 80 letters, digits, spaces and . , & \' - ( )';

  @override
  String get yourRole => 'Your role';

  @override
  String get roleHint => 'For example: Web developer';

  @override
  String get yourSkills => 'Your skills';

  @override
  String get addSkill => 'Add a skill';

  @override
  String get skillsHelp =>
      'Proposals only mention skills you list here. You can add levels and years later.';

  @override
  String get typeSkills => 'Type your skills and press Enter.';

  @override
  String get alreadyInList => 'This is already in your list.';

  @override
  String listFull(int limit) {
    return 'You have reached $limit. Delete one to add another.';
  }

  @override
  String removed(String name) {
    return '$name removed.';
  }

  @override
  String get undo => 'Undo';

  @override
  String removeItem(String name) {
    return 'Remove $name';
  }

  @override
  String addItem(String name) {
    return 'Add $name';
  }

  @override
  String get moreAboutWork => 'More about your work (optional)';

  @override
  String get whatYouSell => 'What you sell';

  @override
  String get addService => 'Add a service';

  @override
  String get workLink => 'A link to your work';

  @override
  String get linkInvalid => 'This does not look like a web address.';

  @override
  String get myWork => 'My work';

  @override
  String get writingSample => 'A sample of your writing';

  @override
  String get writingHelp =>
      'Paste a short proposal or email you wrote yourself. Tapish copies the style, never the facts.';

  @override
  String get sampleShort => 'Add a little more: at least 50 characters.';

  @override
  String get myStyle => 'My style';

  @override
  String get ratesTitle => 'Your rates';

  @override
  String get ratesText =>
      'Tapish uses these to score leads. A job below your minimum loses points. Clients never see them unless you choose to show them.';

  @override
  String get currency => 'Currency';

  @override
  String get more => 'More';

  @override
  String get searchCurrencies => 'Search currencies';

  @override
  String get noCurrency => 'No currency matches.';

  @override
  String currencyRow(String code, String name) {
    return '$code · $name';
  }

  @override
  String get notConverted => 'The amounts were not converted. Check them.';

  @override
  String get minimumProject => 'Smallest project you would take';

  @override
  String get hourlyRate => 'Your hourly rate';

  @override
  String get weeklyHours => 'Hours a week you can give to new work';

  @override
  String forExample(String value) {
    return 'For example $value';
  }

  @override
  String get goalsTitle => 'Your goals (optional)';

  @override
  String get goalsText =>
      'Only people in your workspace see these. They never change a score and never appear in a proposal.';

  @override
  String get incomeGoal => 'Income you are aiming for each month';

  @override
  String get projectsGoal => 'Projects you want to win each month';

  @override
  String amountNotNumber(String example) {
    return 'Enter the amount as a number, for example $example.';
  }

  @override
  String amountDecimals(String currency, int n) {
    return '$currency has $n decimal places.';
  }

  @override
  String get amountPositive =>
      'Enter an amount above zero, or leave this empty.';

  @override
  String amountTooLarge(String most) {
    return 'Enter $most or less.';
  }

  @override
  String numberRange(String max) {
    return 'Enter a number from 1 to $max.';
  }

  @override
  String numberRangeOrEmpty(String max) {
    return 'Enter a number from 1 to $max, or leave this empty.';
  }

  @override
  String get originsTitle => 'Where do your leads come from?';

  @override
  String get originsText =>
      'Pick all that apply. Picking a place connects nothing and signs in nowhere.';

  @override
  String get originReferrals => 'Referrals and past clients';

  @override
  String get originWebsite => 'My website';

  @override
  String get originEmail => 'Email enquiries';

  @override
  String get originBoards => 'Job boards';

  @override
  String get originSocial => 'Social media';

  @override
  String get originOther => 'Other';

  @override
  String get originOtherName => 'What is it called?';

  @override
  String get originsMarketplace =>
      'Leads from a marketplace stay on that marketplace for messages and payment.';

  @override
  String trialLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Pro trial. $n days left.',
      one: 'Pro trial. 1 day left.',
    );
    return '$_temp0 No card on file and nothing will be charged.';
  }

  @override
  String get trialOver => 'Your trial has ended. You are on Free.';

  @override
  String get finishSetup => 'Finish setting up';

  @override
  String accountWindow(String screen) {
    return '$screen · Tapish';
  }

  @override
  String get sync => 'Sync';

  @override
  String get synced => 'Synced';

  @override
  String get syncing => 'Syncing…';

  @override
  String get syncProblem => 'Sync problem';

  @override
  String get allSynced => 'All changes synced';

  @override
  String waitingToSync(int count) {
    return 'Waiting to sync ($count)';
  }

  @override
  String get waitsToSync => 'Waiting to sync';

  @override
  String get syncSignIn =>
      'Your sign-in ran out. Sign in again to sync. Your changes are safe on this device.';

  @override
  String get syncAccessEnded => 'You are no longer a member of this workspace.';

  @override
  String changesNeedYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes need your attention.',
      one: '1 change needs your attention.',
    );
    return '$_temp0';
  }

  @override
  String changesWait(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes are waiting.',
      one: '1 change is waiting.',
    );
    return '$_temp0';
  }

  @override
  String changesWaitOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count changes are waiting. They will sync when you\'re back online.',
      one: '1 change is waiting. It will sync when you\'re back online.',
    );
    return '$_temp0';
  }

  @override
  String get syncFailed => 'Sync didn\'t finish. We\'ll keep trying.';

  @override
  String get offlineNow => 'You\'re offline.';

  @override
  String get offlineText => 'Changes will sync when you\'re back.';

  @override
  String everythingSynced(String age) {
    return 'Everything is synced. Last synced: $age.';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String get unsyncedChanges => 'Unsynced changes';

  @override
  String get nothingWaits =>
      'Nothing is waiting. Every change is on the server.';

  @override
  String get browserMayClear =>
      'This browser may clear saved data if you don\'t visit for a while. A change is safe once it shows as synced.';

  @override
  String changeNewLead(String title) {
    return 'New lead “$title”';
  }

  @override
  String changeLeadDeleted(String title) {
    return 'Deleted lead “$title”';
  }

  @override
  String changeLead(String title) {
    return 'Changes to “$title”';
  }

  @override
  String changeNote(String title) {
    return 'Note on “$title”';
  }

  @override
  String changeNoteDeleted(String title) {
    return 'Deleted note on “$title”';
  }

  @override
  String changeStage(String title, String stage) {
    return 'Stage of “$title”: $stage';
  }

  @override
  String get refusedPermission =>
      'You no longer have permission to change this.';

  @override
  String get refusedDeleted => 'This lead was deleted.';

  @override
  String get refusedValue => 'The server did not accept a value in it.';

  @override
  String get triedOften => 'We tried several times. We\'ll keep trying.';

  @override
  String get sending => 'Sending';

  @override
  String get waiting => 'Waiting';

  @override
  String get open => 'Open';

  @override
  String get copyText => 'Copy my text';

  @override
  String get copied => 'Copied';

  @override
  String get discard => 'Discard';

  @override
  String get changeDiscarded => 'Change discarded.';

  @override
  String leadDiscarded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Discarded the new lead and $count changes that belonged to it.',
      one: 'Discarded the new lead and 1 change that belonged to it.',
    );
    return '$_temp0';
  }

  @override
  String signOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes haven\'t synced yet',
      one: '1 change hasn\'t synced yet',
    );
    return '$_temp0';
  }

  @override
  String get signOutText =>
      'If you sign out now, you lose what has not synced.';

  @override
  String get syncThenSignOut => 'Sync now and sign out';

  @override
  String get seeChanges => 'See the changes';

  @override
  String signOutLose(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sign out and lose $count changes',
      one: 'Sign out and lose 1 change',
    );
    return '$_temp0';
  }

  @override
  String loseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lose $count changes?',
      one: 'Lose 1 change?',
    );
    return '$_temp0';
  }

  @override
  String get loseText => 'This can\'t be undone.';

  @override
  String get loseConfirm => 'Lose changes and sign out';

  @override
  String get addLead => 'Add lead';

  @override
  String get editLead => 'Edit lead';

  @override
  String get deleteLead => 'Delete lead';

  @override
  String get leadAdded => 'Lead added.';

  @override
  String get leadDeleted => 'Lead deleted.';

  @override
  String get leadTitle => 'Title';

  @override
  String get leadTitleHint => 'For example: Website for a bakery';

  @override
  String get leadTitleEmpty => 'Add a title for this lead.';

  @override
  String get clientName => 'Client name (optional)';

  @override
  String get budgetOptional => 'Budget (optional)';

  @override
  String get deadline => 'Deadline';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get clearDate => 'Clear the date';

  @override
  String get datePassed => 'This date has passed.';

  @override
  String get linkField => 'Link';

  @override
  String keepOnMarketplace(String name) {
    return 'Keep messages and payment on $name.';
  }

  @override
  String get aboutLead => 'What it is about';

  @override
  String get moreDetails => 'More details';

  @override
  String get company => 'Company';

  @override
  String get phone => 'Phone';

  @override
  String get saveChanges => 'Save';

  @override
  String get discardTitle => 'Discard what you typed?';

  @override
  String get discardText => 'It has not been saved.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get setStage => 'Set stage';

  @override
  String movedTo(String stage) {
    return 'Moved to $stage.';
  }

  @override
  String copyItem(String name) {
    return 'Copy $name';
  }

  @override
  String get notes => 'Notes';

  @override
  String get note => 'Note';

  @override
  String get newNote => 'New note';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get noteDeleted => 'Note deleted.';

  @override
  String get leadGone => 'This lead does not exist or was deleted.';

  @override
  String get noLeadsTitle => 'No leads yet';

  @override
  String get noLeadsText =>
      'Add someone who asked about work, a referral or a post you found. It works offline too.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String conflictTwoDevices(String what) {
    return 'You changed $what on two devices. The later one was kept.';
  }

  @override
  String conflictLost(String name, String what) {
    return '$name changed $what after you did. $name\'s change was kept.';
  }

  @override
  String conflictWon(String name, String what) {
    return 'You and $name both changed $what. Yours was kept.';
  }

  @override
  String conflictField(String field, String title) {
    return 'the $field of “$title”';
  }

  @override
  String conflictNote(String title) {
    return 'a note on “$title”';
  }

  @override
  String get someone => 'Someone';

  @override
  String get someoneElse => 'someone else';

  @override
  String conflictsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '1 change',
    );
    return '$_temp0 met a change made somewhere else.';
  }

  @override
  String get conflictView => 'View';

  @override
  String get restoreMine => 'Restore mine';

  @override
  String restoreTheirs(String name) {
    return 'Restore $name\'s';
  }

  @override
  String get restoreEarlier => 'Restore the earlier one';

  @override
  String get restoreThis => 'Restore this value';

  @override
  String get restored => 'Restored.';

  @override
  String get restoreLead => 'Restore lead';

  @override
  String get leadSinceDeleted => 'This lead has since been deleted.';

  @override
  String get conflictKept => 'Kept';

  @override
  String get conflictReplaced => 'Replaced';

  @override
  String get conflictCurrent => 'Current value';

  @override
  String conflictBy(String name, String time) {
    return '$name, $time';
  }

  @override
  String get you => 'You';

  @override
  String get emptyValue => 'Empty';

  @override
  String get addedWords => 'Underlined words were added.';

  @override
  String get removedWords => 'Struck words were removed.';

  @override
  String get recentConflicts => 'Changes that met';

  @override
  String get closeWord => 'Close';

  @override
  String get fieldTitle => 'title';

  @override
  String get fieldStage => 'stage';

  @override
  String get fieldLink => 'link';

  @override
  String get fieldAbout => 'description';

  @override
  String get fieldClient => 'client name';

  @override
  String get fieldCompany => 'company';

  @override
  String get fieldEmail => 'email';

  @override
  String get fieldPhone => 'phone';

  @override
  String get fieldBudget => 'budget';

  @override
  String get fieldDeadline => 'deadline';

  @override
  String get fieldOther => 'details';

  @override
  String get notLoadedTitle => 'Your leads are not on this device yet';

  @override
  String get notLoadedText =>
      'Connect once to load your workspace. You can already add a lead.';

  @override
  String noticeUnsent(String email, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sign in again as $email to sync $count changes that are still on this device.',
      one:
          'Sign in again as $email to sync 1 change that is still on this device.',
    );
    return '$_temp0';
  }

  @override
  String otherTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This device holds $count unsynced changes from another account',
      one: 'This device holds 1 unsynced change from another account',
    );
    return '$_temp0';
  }

  @override
  String get otherText =>
      'That account must sync or discard them before you can go on here.';

  @override
  String get otherSignIn => 'Sign in as that account';

  @override
  String get discardTheirs => 'Discard their changes';

  @override
  String get otherLoseText =>
      'They belong to someone else and were never saved anywhere else. This can\'t be undone.';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get newVersion => 'A new version is ready.';

  @override
  String get newVersionText => 'Your unsynced changes are kept.';

  @override
  String get reload => 'Reload';

  @override
  String get storageCleared => 'This browser cleared Tapish\'s saved data.';

  @override
  String get storageClearedText =>
      'We\'re loading your workspace again from the server. Everything that had synced is safe. Changes made offline in this browser that never synced are gone.';

  @override
  String get storageNotKept =>
      'This browser forgets Tapish\'s data when you close it.';

  @override
  String get storageNotKeptText => 'Stay online so nothing is lost.';

  @override
  String get storageOneTab => 'Use Tapish in one tab only.';

  @override
  String get storageOneTabText =>
      'This browser cannot share its data between tabs.';

  @override
  String get settings => 'Settings';

  @override
  String get settingsYou => 'You';

  @override
  String get settingsWork => 'Your work';

  @override
  String settingsWorkspace(String name) {
    return 'Workspace: $name';
  }

  @override
  String get workspace => 'Workspace';

  @override
  String get backToSettings => 'Back to Settings';

  @override
  String get backToProfile => 'Back to Profile';

  @override
  String versionLine(String version) {
    return 'Tapish $version';
  }

  @override
  String get notSet => 'Not set';

  @override
  String get security => 'Security';

  @override
  String get securityLine => 'Password and signed-in devices';

  @override
  String get regionFormats => 'Region and formats';

  @override
  String get regionText =>
      'How Tapish shows dates, times and numbers to you. This applies on all your devices.';

  @override
  String get appearance => 'Appearance';

  @override
  String get followsDevice => 'Follows your device';

  @override
  String get profile => 'Profile';

  @override
  String profileLine(int skills, int services) {
    String _temp0 = intl.Intl.pluralLogic(
      skills,
      locale: localeName,
      other: '$skills skills',
      one: '1 skill',
      zero: 'No skills yet',
    );
    String _temp1 = intl.Intl.pluralLogic(
      services,
      locale: localeName,
      other: '$services services',
      one: '1 service',
      zero: 'no services yet',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get profileText =>
      'This is what Tapish knows about your work. Proposals can only use what is here.';

  @override
  String get profileAbout => 'What you do';

  @override
  String get profileRates => 'Rates and goals';

  @override
  String get profileSources => 'Where your leads come from';

  @override
  String anHour(String amount) {
    return '$amount an hour';
  }

  @override
  String fromAmount(String amount) {
    return 'projects from $amount';
  }

  @override
  String placesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: '1 place',
      zero: 'Not set',
    );
    return '$_temp0';
  }

  @override
  String get workspaceDetails => 'Workspace details';

  @override
  String get workspaceName => 'Workspace name';

  @override
  String get country => 'Country';

  @override
  String get defaultCurrency => 'Default currency';

  @override
  String get defaultCurrencyHelp =>
      'New leads start in this currency. Existing ones do not change.';

  @override
  String get timeZone => 'Time zone';

  @override
  String get searchZones => 'Search time zones';

  @override
  String get noZone => 'No time zone matches.';

  @override
  String get data => 'Data';

  @override
  String get dataLine => 'Export or delete';

  @override
  String get nameHelp => 'The people you work with in Tapish see this name.';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get confirmTitle => 'Confirm it is you';

  @override
  String confirmSent(String email) {
    return 'We sent a 6-digit code to $email. Enter it here.';
  }

  @override
  String confirmWhy(String action) {
    return 'This is needed to $action.';
  }

  @override
  String get toChangePassword => 'change your password';

  @override
  String get toDeleteAccount => 'delete your account';

  @override
  String get passwordText =>
      'Set a password or change the one you have. Every other device is then signed out.';

  @override
  String get passwordChanged => 'Your password is changed.';

  @override
  String get devices => 'Signed-in devices';

  @override
  String get devicesText =>
      'If you lost a device, or see something you do not recognise, sign out everywhere else and change your password.';

  @override
  String get signOutOthers => 'Sign out on all other devices';

  @override
  String get othersSignedOut =>
      'Every other device is signed out within 15 minutes.';

  @override
  String get textSize => 'Text size';

  @override
  String get textSizeDevice =>
      'Tapish follows the text size set on your device. To make text larger or smaller, change it in your device\'s display settings.';

  @override
  String get textSizeWeb =>
      'Tapish follows your browser\'s text size and zoom.';

  @override
  String get textSizeSample => 'This is how text in Tapish looks now.';

  @override
  String get motion => 'Motion';

  @override
  String get motionText =>
      'Tapish follows your device\'s “reduce motion” setting.';

  @override
  String get region => 'Region';

  @override
  String get searchRegions => 'Search countries and regions';

  @override
  String get noRegion => 'No country or region matches.';

  @override
  String get dateFormat => 'Date format';

  @override
  String get clock => 'Clock';

  @override
  String get numberFormat => 'Number format';

  @override
  String get weekStart => 'First day of the week';

  @override
  String get monday => 'Monday';

  @override
  String get sunday => 'Sunday';

  @override
  String get saturday => 'Saturday';

  @override
  String formatsSet(String region) {
    return 'Formats set to the usual ones for $region.';
  }

  @override
  String get export => 'Export';

  @override
  String get exportText =>
      'Take everything with you. The workspace is a ZIP file with tables for a spreadsheet and complete JSON files. The account file has your name, email, settings and workspaces.';

  @override
  String get exportWorkspace => 'Export this workspace';

  @override
  String get exportAccount => 'Export my account data';

  @override
  String get exportFailed =>
      'The export could not be finished. Nothing is wrong with your data. Try again.';

  @override
  String get deleteLine =>
      'Your account and your workspace are deleted for good after 30 days. Until then you can sign in and keep them.';

  @override
  String get deleteTitle => 'Delete your account?';

  @override
  String deleteText(String workspace) {
    return 'Your account and the workspace $workspace, with every lead and note in it, close now on all your devices. Changes that have not synced are lost. For 30 days you can sign in and choose “Keep my account”. After that everything is deleted for good.';
  }

  @override
  String get deleteFailed => 'Your account was not deleted. Try again.';

  @override
  String get deleteHasPeople =>
      'Other people work in your workspace. Give it to one of them or remove them first.';

  @override
  String get noticeDeleting =>
      'Your account will be deleted in 30 days. Sign in before then to keep it.';

  @override
  String get keepTitle => 'Keep your account?';

  @override
  String keepText(String date) {
    return 'This account is set to be deleted on $date.';
  }

  @override
  String get keepAccount => 'Keep my account';
}
