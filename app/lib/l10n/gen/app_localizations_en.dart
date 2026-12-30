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
  String get hotLeads => 'Hot leads';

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
  String get valueUnknown => 'Budget not stated';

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
  String get closeSidePane => 'Close the side pane';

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
  String get securityLine => 'Password, two-step verification, devices';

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
  String get othersSignedOut => 'Every other device is signed out.';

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

  @override
  String pointsOf(int points, int most) {
    return '+$points of $most';
  }

  @override
  String get reasonBudgetAtTarget => 'Budget at or above your target';

  @override
  String get reasonBudgetAboveMinimum => 'Budget above your minimum';

  @override
  String get reasonBudgetBelowMinimum => 'Budget below your minimum';

  @override
  String get reasonBudgetFarBelow => 'Budget far below your minimum';

  @override
  String get reasonBudgetNotConfirmed => 'Budget not confirmed';

  @override
  String get reasonBudgetNotStated => 'Budget not stated';

  @override
  String get reasonBudgetNoMinimum => 'No minimum set';

  @override
  String get reasonBudgetNotCompared => 'Budget could not be compared';

  @override
  String reasonSkillsAll(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'All $n skills match',
      one: 'The skill matches',
    );
    return '$_temp0';
  }

  @override
  String reasonSkillsSome(int m, int n) {
    return '$m of $n skills match';
  }

  @override
  String reasonSkillsNone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'None of the $n skills match',
      one: 'The skill does not match',
    );
    return '$_temp0';
  }

  @override
  String get reasonSkillsNotStated => 'Skills not stated';

  @override
  String get reasonSkillsNoProfile => 'Add your skills to compare';

  @override
  String get reasonClientStrong => 'Strong client history';

  @override
  String get reasonClientMixed => 'Mixed client signals';

  @override
  String get reasonClientWeak => 'Weak client signals';

  @override
  String get reasonClientNotStated => 'Client details not stated';

  @override
  String get reasonClarityClear => 'Clear scope';

  @override
  String get reasonClarityPartly => 'Partly clear scope';

  @override
  String get reasonClarityUnclear => 'Unclear scope';

  @override
  String get reasonClarityNoText => 'No description to judge';

  @override
  String get reasonTimingFresh => 'Fresh and open';

  @override
  String get reasonTimingFair => 'Timing is fair';

  @override
  String get reasonTimingLate => 'Late or crowded';

  @override
  String get reasonOverdue => 'Past client with an overdue invoice';

  @override
  String get reasonPastClient => 'Past client';

  @override
  String get reasonReferral => 'Referral';

  @override
  String get reasonKnown => 'You know this client';

  @override
  String get reasonContactedMe => 'They contacted you';

  @override
  String get reasonInvitedMe => 'They invited you';

  @override
  String get reasonPublic => 'Public post';

  @override
  String get reasonNotStated => 'Relationship not stated';

  @override
  String get countsHalf => 'This counts as half.';

  @override
  String get eachCountsHalf => 'Each counts as half.';

  @override
  String fullAtTarget(String budget, String target) {
    return '$budget is at or above your target of $target.';
  }

  @override
  String fullAboveMinimum(String budget, String least, String target) {
    return '$budget is above your minimum of $least and below your target of $target.';
  }

  @override
  String fullBelowMinimum(String budget, String least) {
    return '$budget is below your minimum of $least.';
  }

  @override
  String fullFarBelow(String budget, String least) {
    return '$budget is less than half your minimum of $least.';
  }

  @override
  String fullNotConfirmed(String budget, String counted) {
    return '$budget is not confirmed, so it was counted as $counted. Confirm the budget to count it in full.';
  }

  @override
  String get fullBudgetNotStated => 'Not stated.';

  @override
  String fullNoMinimum(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'hourly':
          'You have not set an hourly rate, so the budget was not compared.',
      'other': 'You have not set a minimum for a project, so the budget was not compared.',
    });
    return '$_temp0';
  }

  @override
  String fullNotCompared(String currency) {
    return 'The budget is in $currency, and there is no exchange rate for it on this device, so it was not compared.';
  }

  @override
  String fullSkillsAll(String list) {
    return 'You have what is asked for: $list.';
  }

  @override
  String fullSkillsSome(int m, int n, String list) {
    return 'You have $m of the $n skills asked for. Missing: $list.';
  }

  @override
  String fullSkillsNone(String list) {
    return 'You have none of the skills asked for: $list.';
  }

  @override
  String get fullNoProfile =>
      'Your profile has no skills yet, so skills were not compared.';

  @override
  String mentionsKeywords(String list) {
    return 'Mentions your preferred keywords: $list.';
  }

  @override
  String get paymentVerified => 'Payment verified.';

  @override
  String get paymentNotVerified => 'Payment not verified.';

  @override
  String pastHires(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n past hires.',
      one: '1 past hire.',
      zero: 'No past hires.',
    );
    return '$_temp0';
  }

  @override
  String hireRateIs(int n) {
    return 'Hire rate $n%.';
  }

  @override
  String spentAbout(String amount) {
    return '$amount spent.';
  }

  @override
  String ratingIs(String rating) {
    return 'Rating $rating of 5.';
  }

  @override
  String notStatedList(String list) {
    return 'Not stated: $list.';
  }

  @override
  String get itemPayment => 'payment';

  @override
  String get itemHires => 'past hires';

  @override
  String get itemSpent => 'total spent';

  @override
  String get itemRating => 'rating';

  @override
  String hasList(String list) {
    return 'Has: $list.';
  }

  @override
  String missingList(String list) {
    return 'Missing: $list.';
  }

  @override
  String get itemDetail => 'enough detail';

  @override
  String get itemBudget => 'a budget';

  @override
  String get itemDeadline => 'a deadline';

  @override
  String get itemSkills => 'named skills';

  @override
  String get itemDeliverables => 'clear deliverables';

  @override
  String get fullNoText => 'There is no description to judge.';

  @override
  String postedIs(String when) {
    return 'Posted: $when.';
  }

  @override
  String deadlineIs(String when) {
    return 'Deadline: $when.';
  }

  @override
  String applicantsIs(String n) {
    return 'Applicants so far: $n.';
  }

  @override
  String get notStatedWord => 'not stated';

  @override
  String get fullPublic => 'You have no link to this client yet.';

  @override
  String get flagFreeWork => 'Asks for free work';

  @override
  String flagOffMarketplace(String name) {
    return 'Wants to move off $name';
  }

  @override
  String get flagOffAny => 'Wants to move off the marketplace';

  @override
  String get flagDeadline => 'Deadline too close';

  @override
  String get flagLittle => 'Very little detail';

  @override
  String get flagAi => 'Contains instructions aimed at AI tools';

  @override
  String get flagPayment => 'Suspicious payment method';

  @override
  String flagQuote(String name, String quote) {
    return '$name: “$quote”';
  }

  @override
  String flagDeadlineText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Deadline too close: $n days left.',
      one: 'Deadline too close: 1 day left.',
      zero: 'Deadline too close: it is today.',
    );
    return '$_temp0';
  }

  @override
  String get notProblem => 'Not a problem';

  @override
  String flagCleared(String name) {
    return '$name. You said this is not a problem.';
  }

  @override
  String get bringFlagBack => 'Count it again';

  @override
  String get breakBelow => 'Budget is below my minimum';

  @override
  String get breakHourly => 'Hourly work';

  @override
  String get breakFixed => 'Fixed-price work';

  @override
  String get breakPayment => 'Client’s payment method is not verified';

  @override
  String get breakKeyword => 'Contains one of my blocked keywords';

  @override
  String get breakCountry => 'Client is in a country on my list';

  @override
  String get breakPassed => 'Deadline has passed';

  @override
  String dealBreakerIs(String name) {
    return 'Deal-breaker: $name';
  }

  @override
  String get holdsBack => 'What holds this score back';

  @override
  String get nothingHoldsBack => 'Nothing important is holding this lead back.';

  @override
  String lostPoints(int n, String what) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n points',
      one: '1 point',
    );
    return '$_temp0: $what.';
  }

  @override
  String get adviceBudget => 'Add the budget if you know it.';

  @override
  String get adviceConfirm => 'Check the budget, then tap “Confirm budget”.';

  @override
  String get adviceMinimum => 'Set your minimum in your rates.';

  @override
  String get adviceSkills => 'Add the skills this work needs.';

  @override
  String get adviceProfile => 'Add your skills to your profile.';

  @override
  String get adviceClient => 'Add what you know about the client.';

  @override
  String get adviceRelationship => 'Say how you know this client.';

  @override
  String get adviceDescription => 'Add a short description.';

  @override
  String get adviceFlag =>
      'If this is not a problem here, tap “Not a problem”.';

  @override
  String get adviceBreaker =>
      'This comes from your own rules. You can change them in Scoring rules.';

  @override
  String get scoringRules => 'Scoring rules';

  @override
  String sumFlags(int parts, int flags) {
    return '$parts from the six parts, minus $flags for red flags.';
  }

  @override
  String amountRange(String low, String high) {
    return '$low to $high';
  }

  @override
  String get addLeadTitle => 'Add a lead';

  @override
  String get addLeadText => 'Share or paste any job post or enquiry.';

  @override
  String get pasteLead => 'Paste a lead';

  @override
  String get pasteLeadHelp =>
      'A job post, a message or an email. Tapish reads the budget, skills and dates.';

  @override
  String get typeLead => 'Type a lead';

  @override
  String get typeLeadHelp => 'For work you heard about in person or by phone.';

  @override
  String get pasteHint => 'Paste the job post, message or email here';

  @override
  String get pasteButton => 'Paste from clipboard';

  @override
  String get clipboardEmpty => 'There is no text to paste.';

  @override
  String charsOf(String n) {
    return '$n of 20,000 characters';
  }

  @override
  String get textCut =>
      'This text was longer than 20,000 characters. Tapish kept the first 20,000.';

  @override
  String get stayHere => 'Stay here to add another';

  @override
  String get openIt => 'Open';

  @override
  String leadFrom(String site) {
    return 'Lead from $site';
  }

  @override
  String get linkNotOpened =>
      'Tapish does not open links. Paste the text of the post, or type the details.';

  @override
  String get needsDetails => 'Needs details';

  @override
  String get needsDetailsText =>
      'Tapish found no budget and no skills in the text. Add what you know, and the score gets better.';

  @override
  String refusedSite(String site) {
    return 'Tapish cannot take content from $site because its terms forbid it. You can type a lead in your own words.';
  }

  @override
  String noticeTitle(String site) {
    return 'Before you save leads from $site';
  }

  @override
  String noticePrivate(String site) {
    return 'You are saving text you copied from $site. Tapish keeps it private to your workspace. It is never shown to other users and never used to train AI. Tapish never logs in to $site, never reads its pages and never sends anything there.';
  }

  @override
  String noticeRisk(String site) {
    return 'One risk remains. $site’s terms do not clearly say that copying a post into your own tool is allowed. The choice is yours.';
  }

  @override
  String noticeKeep(String site) {
    return 'Keep all messages and payment with this client on $site.';
  }

  @override
  String get noticeAccept => 'I understand, save the lead';

  @override
  String get noticeRefuse => 'Don’t save';

  @override
  String get haveLeadTitle => 'You may already have this lead';

  @override
  String haveLeadLine(String stage, String when) {
    return '$stage · $when';
  }

  @override
  String get openExisting => 'Open existing lead';

  @override
  String get saveAsNew => 'Save as new lead';

  @override
  String get howKnow => 'How do you know them?';

  @override
  String get knowPast => 'Past client';

  @override
  String get knowContacted => 'They contacted me';

  @override
  String get knowInvited => 'They invited me';

  @override
  String get knowPublic => 'I found a public post';

  @override
  String get knowUnsure => 'Not sure';

  @override
  String get budgetKind => 'How it is paid';

  @override
  String get fixedPrice => 'Fixed price';

  @override
  String get hourly => 'Hourly';

  @override
  String get budgetUpTo => 'Up to (optional)';

  @override
  String get budgetOrder => 'This must be more than the first amount.';

  @override
  String get skillsNeeded => 'Skills it needs';

  @override
  String get addSkillNeeded => 'Add a skill';

  @override
  String get tags => 'Tags';

  @override
  String get addTag => 'Add a tag';

  @override
  String get clientHistory => 'What the post says about the client';

  @override
  String get paymentField => 'Payment method verified';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get hiresField => 'Past hires';

  @override
  String get spentField => 'Total spent';

  @override
  String get ratingField => 'Rating, 0 to 5';

  @override
  String get applicantsField => 'Applicants so far';

  @override
  String get wholeNumber => 'Enter a whole number.';

  @override
  String ratingWrong(String example) {
    return 'Enter a rating from 0 to 5, for example $example.';
  }

  @override
  String get notStated => 'Not stated';

  @override
  String get readByRules => 'Read from the text';

  @override
  String currencyAssumed(String code) {
    return 'Currency assumed: $code';
  }

  @override
  String get checkDate => 'Check this date';

  @override
  String get originalText => 'Original text';

  @override
  String get originalHelp => 'Exactly as it came in. Links here do not open.';

  @override
  String get showAll => 'Show all';

  @override
  String get showLess => 'Show less';

  @override
  String get detailsTitle => 'Details';

  @override
  String openSite(String site) {
    return 'Open $site in your browser';
  }

  @override
  String get capturedPasted => 'Pasted';

  @override
  String get capturedTyped => 'Typed';

  @override
  String get capturedShared => 'Shared';

  @override
  String addedAgo(String how, String when) {
    return '$how · $when';
  }

  @override
  String get changeRules => 'Change your scoring rules';

  @override
  String get sortScore => 'Highest score first';

  @override
  String get sortNewest => 'Newest first';

  @override
  String sortIs(String order) {
    return 'Order: $order. Tap to change.';
  }

  @override
  String get targetFixedField => 'Target for a project (optional)';

  @override
  String get targetHourlyField => 'Target for an hour (optional)';

  @override
  String targetHelp(String amount) {
    return 'Empty means $amount.';
  }

  @override
  String get targetNoMinimum =>
      'Set your minimum first, so budgets can be compared.';

  @override
  String get targetTooLow => 'Your target must be higher than your minimum.';

  @override
  String get numbersTitle => 'Your numbers';

  @override
  String numbersText(String project, String rate) {
    return 'Smallest project: $project. Lowest rate: $rate.';
  }

  @override
  String get changeRates => 'Change your rates';

  @override
  String get rulesText =>
      'You decide what makes a good lead. A change counts after you save.';

  @override
  String get rulesLine => 'What makes a good lead for you';

  @override
  String get weightsTitle => 'What matters most';

  @override
  String get weightsText => 'The six parts always add up to 100.';

  @override
  String weightSpoken(String part, int n) {
    return '$part, $n of 100';
  }

  @override
  String lockWeight(String part) {
    return 'Keep $part as it is';
  }

  @override
  String unlockWeight(String part) {
    return 'Let $part change';
  }

  @override
  String get allLocked => 'Unlock another part to change this one.';

  @override
  String get noticeField => 'Shortest notice I accept, in days';

  @override
  String get noticeWrong => 'Enter a number of days from 0 to 60.';

  @override
  String get keywordsTitle => 'Keywords';

  @override
  String get preferredTitle => 'Keywords I like';

  @override
  String get blockedTitle => 'Keywords I do not want';

  @override
  String get addKeyword => 'Add a keyword';

  @override
  String get flagsTitle => 'Red flags';

  @override
  String get flagsText => 'Each one takes points away.';

  @override
  String flagChoice(String name, int points) {
    return '$name (−$points)';
  }

  @override
  String get breakersTitle => 'Deal-breakers';

  @override
  String get breakersText => 'A lead that hits one cannot score above 20.';

  @override
  String get countriesTitle => 'Countries on my list';

  @override
  String get addCountry => 'Add a country';

  @override
  String get previewTitle => 'What would change';

  @override
  String previewText(int n, int up, int down, int same) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n leads',
      one: 'lead',
    );
    return 'Your last $_temp0: $up would move up a band, $down would move down, $same would stay.';
  }

  @override
  String get previewEmpty => 'Add a lead to see what your rules do.';

  @override
  String previewRow(int before, int after) {
    return 'Now $before, then $after';
  }

  @override
  String get saveRules => 'Save rules';

  @override
  String get resetRules => 'Reset to defaults';

  @override
  String rulesSaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n leads',
      one: '1 lead',
    );
    return 'Rules saved. $_temp0 scored again.';
  }

  @override
  String get rulesTaken =>
      'Someone else changed the rules while you were editing. Their version is saved now. Save again to replace it with yours.';

  @override
  String get rulesOffline =>
      'Your changes are kept on this screen. Save when you are back online.';

  @override
  String get unsavedChanges => 'Unsaved changes';

  @override
  String get rulesHistory => 'Earlier versions';

  @override
  String rulesVersion(int n, String when) {
    return 'Version $n, $when';
  }

  @override
  String get useVersion => 'Use this version';

  @override
  String get showVersions => 'Show earlier versions';

  @override
  String yourSkillsAre(String list) {
    return 'Skills come from your profile: $list';
  }

  @override
  String get changeSkills => 'Change your skills';

  @override
  String get noneYet => 'none yet';

  @override
  String get fieldSkills => 'skills';

  @override
  String get fieldTags => 'tags';

  @override
  String get fieldRelationship => 'relationship';

  @override
  String get fieldCountry => 'country';

  @override
  String get linkNotShown => 'This link could not be opened.';

  @override
  String get keepWord => 'Keep';

  @override
  String get lengthShort => 'Short reply';

  @override
  String get lengthStandard => 'Standard';

  @override
  String get lengthDetailed => 'Detailed';

  @override
  String lengthRange(String length, int least, int most) {
    return '$length ($least to $most words)';
  }

  @override
  String get angleProblem => 'Their problem';

  @override
  String get angleProblemText => 'Leads with what the client needs solved.';

  @override
  String get angleSimilar => 'Similar work';

  @override
  String get angleSimilarText =>
      'Leads with a result from your profile that is close to this job.';

  @override
  String get angleQuestion => 'A sharp question';

  @override
  String get angleQuestionText =>
      'Leads with a question that shows you read the post.';

  @override
  String get anglePlan => 'A clear plan';

  @override
  String get anglePlanText => 'Leads with the steps you would take.';

  @override
  String get toneDirect => 'Plain and direct';

  @override
  String get toneWarm => 'Warm and friendly';

  @override
  String get toneFormal => 'Formal';

  @override
  String toneLike(String name) {
    return 'Like “$name”';
  }

  @override
  String get toneAddSample =>
      'Add a sample of your own writing to get drafts that sound like you.';

  @override
  String get madeAi => 'AI draft';

  @override
  String get madeAiForYou => 'AI draft, written for you';

  @override
  String get madeAiChange => 'AI change';

  @override
  String get madePerson => 'Edited by hand';

  @override
  String get madeTemplate => 'From a template';

  @override
  String get madeOpening => 'Opening swapped';

  @override
  String madeRewritten(String angle) {
    return 'Rewritten as $angle';
  }

  @override
  String get madeRestored => 'Restored from an earlier version';

  @override
  String madeRestoredFrom(int number) {
    return 'Restored from version $number';
  }

  @override
  String get madeStopped => 'Stopped early';

  @override
  String get madeSample => 'Sample draft';

  @override
  String get madeKept => 'Other copy kept after a conflict';

  @override
  String get madeSubmitted => 'Submitted';

  @override
  String get labelAi => 'AI draft';

  @override
  String get labelAiForYou => 'AI draft, written for you';

  @override
  String get labelPerson => 'Edited by you';

  @override
  String get claimSkill => 'Skill';

  @override
  String get claimExperience => 'Experience';

  @override
  String get claimClient => 'Past client';

  @override
  String get claimResult => 'Result';

  @override
  String get claimNumber => 'Number';

  @override
  String get claimQualification => 'Qualification';

  @override
  String get claimRate => 'Rate';

  @override
  String get fromProfile => 'From your profile';

  @override
  String fromProfileFact(String fact) {
    return 'From your profile: $fact';
  }

  @override
  String get notInProfile => 'Not in your profile';

  @override
  String get notTicked => 'In your profile, but not ticked for this draft';

  @override
  String get matchesInstruction => 'This matches an instruction in the lead';

  @override
  String factHourly(String amount) {
    return '$amount an hour';
  }

  @override
  String factMinimum(String amount) {
    return 'Projects from $amount';
  }

  @override
  String factYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years of experience',
      one: '1 year of experience',
    );
    return '$_temp0';
  }

  @override
  String get aiOffline =>
      'You are offline. AI drafting and the claims check need a connection. You can still read, edit and copy.';

  @override
  String get aiPausedTitle => 'AI is paused';

  @override
  String get aiPaused =>
      'AI is paused for a short while so we can fix a problem. Everything else in Tapish keeps working.';

  @override
  String aiBudget(String day) {
    return 'AI is paused for this workspace until $day. It reached the safety budget we set for AI use each month. Everything else in Tapish keeps working.';
  }

  @override
  String get aiProductBudget =>
      'AI is paused for everyone right now. We reached our own monthly AI budget and are working on it. Everything else in Tapish keeps working.';

  @override
  String get aiOutage =>
      'AI isn’t available right now. Try again in a few minutes. Everything else in Tapish keeps working.';

  @override
  String get aiNotHere =>
      'AI drafting is not available right now. Nothing was taken from your monthly drafts. You can write by hand, start from a template or add snippets.';

  @override
  String get aiLimitTitle => 'No AI drafts left this month';

  @override
  String aiLimit(String most, String day) {
    return 'You have used all $most AI drafts for this month. You get $most more on $day. You can still write by hand, start from a template or add snippets.';
  }

  @override
  String get profileThin => 'Your profile has no skills or services yet';

  @override
  String get profileThinText =>
      'A draft would have nothing true to say about you. Add at least one first.';

  @override
  String get leadShort => 'This lead has almost no text';

  @override
  String get leadShortText =>
      'Add what the client asked for, so the draft can answer it.';

  @override
  String boardNoAi(String board) {
    return '$board does not let its text be read by AI';
  }

  @override
  String get boardNoAiText =>
      'Add your own points. A draft is then built from them and your profile.';

  @override
  String get thisSite => 'This site';

  @override
  String get tooFast => 'That was a lot of requests in a short time';

  @override
  String get tooFastText => 'Wait a few seconds and try again.';

  @override
  String get alreadyWriting => 'A draft is already being written for this lead';

  @override
  String get alreadyWritingText => 'It will appear here when it is ready.';

  @override
  String get aiRefused => 'The AI did not write a draft for this lead';

  @override
  String get aiRefusedText =>
      'Nothing was taken from your monthly drafts. You can write it yourself or start from a template.';

  @override
  String get aiLost => 'Connection lost';

  @override
  String get aiLostText =>
      'The draft is still being written on the server. It will appear here when you are back online.';

  @override
  String get aiFailed => 'The draft could not be written just now';

  @override
  String get aiFailedText =>
      'Nothing was taken from your monthly drafts. Try again, or write it yourself.';

  @override
  String get aiAskTitle => 'Turn on AI help?';

  @override
  String get aiAskText =>
      'Tapish can read leads and draft proposals using AI. To do that, the text involved is sent from our server to Anthropic, the company that makes the AI model. It is not used to train AI models. Anthropic keeps it for up to 30 days, then deletes it. Email addresses, phone numbers and street addresses that we can recognise are taken out before the text is sent. Payment details, passwords and signatures are never sent. Nothing AI writes is sent to a client until you have approved that exact text.';

  @override
  String get aiAskTextGrok =>
      'This is a test version of Tapish. It can read leads and draft proposals using AI. To do that, the text involved is sent from our server to xAI, the company that makes the AI model Grok. xAI may keep it under its own terms, so use made-up leads only. Email addresses, phone numbers and street addresses that we can recognise are taken out before the text is sent. Payment details, passwords and signatures are never sent. Nothing AI writes is sent to a client until you have approved that exact text.';

  @override
  String get aiSeeWhat => 'See exactly what is sent';

  @override
  String get notNow => 'Not now';

  @override
  String get aiTurnOn => 'Turn on AI help';

  @override
  String get aiSettings => 'AI help';

  @override
  String get aiSettingsText => 'What AI may do for you, and what it is told.';

  @override
  String get aiTestMode => 'AI is in test mode on this server';

  @override
  String get aiTestModeText =>
      'Results are simulated. Nothing is sent to an AI provider.';

  @override
  String get aiForMe => 'AI help for me';

  @override
  String get aiForWorkspace => 'Allow AI help in this workspace';

  @override
  String get aiThisMonth => 'This month';

  @override
  String aiResets(String day) {
    return 'Resets on $day.';
  }

  @override
  String get aiUseFailed => 'We couldn’t load your AI use.';

  @override
  String get meterDrafts => 'Proposal drafts';

  @override
  String get meterReadings => 'Lead readings';

  @override
  String usedOf(String used, String most) {
    return '$used of $most';
  }

  @override
  String get aiSent => 'What is sent to the AI provider';

  @override
  String get aiSentLead =>
      'The title, the text, the budget and the deadline of the lead you ask about';

  @override
  String get aiSentProfile =>
      'The profile facts ticked in the brief: skills, services, results and rates';

  @override
  String get aiSentSample =>
      'Your writing sample, when the draft should sound like you';

  @override
  String get aiSentAsk =>
      'Your points for the draft and what you ask to have changed';

  @override
  String get aiNeverSent => 'What is never sent';

  @override
  String get aiNeverContact =>
      'Email addresses, phone numbers and street addresses that we can recognise';

  @override
  String get aiNeverPrivate =>
      'Your notes, your password and your sign-in details';

  @override
  String get aiNeverPayment => 'Payment details and signatures';

  @override
  String get aiMissed =>
      'We take out the email addresses, phone numbers and street addresses we can recognise before text is sent. One written in an unusual way can be missed.';

  @override
  String get aiMaker => 'AI by Anthropic (Claude)';

  @override
  String get aiMakerGrok => 'AI by xAI (Grok), for tests';

  @override
  String get askChanges => 'Ask for changes';

  @override
  String get changesAll => 'This will change the whole draft.';

  @override
  String get whatToChange => 'What to change';

  @override
  String get sayWhatToChange => 'Say what to change, in your own words.';

  @override
  String get askShorter => 'Shorter';

  @override
  String get askWarmer => 'Warmer';

  @override
  String get askFormal => 'More formal';

  @override
  String get askSimpler => 'Simpler words';

  @override
  String get askFirstLine => 'Stronger first line';

  @override
  String get changeIt => 'Change it';

  @override
  String get addToProfile => 'Add to my profile';

  @override
  String get addToMyProfile => 'Add to my profile';

  @override
  String get addToProfileDo => 'Add to profile';

  @override
  String get addToProfileText =>
      'Proposals can use anything in your profile. Only add what is true.';

  @override
  String get addAs => 'Add as';

  @override
  String get groupService => 'Service';

  @override
  String get groupResult => 'Past result';

  @override
  String get groupSampleWork => 'Sample work';

  @override
  String get groupAbout => 'About you';

  @override
  String get groupRates => 'Rates';

  @override
  String get pastResults => 'Past results';

  @override
  String get whatIsTrue => 'What is true';

  @override
  String get thisIsTrue => 'This is true and I can show it if a client asks.';

  @override
  String get linkOptional => 'Link (optional)';

  @override
  String get rateAsNumber => 'Write the rate as a number, for example 60.';

  @override
  String get factNotSaved => 'The fact was not saved. Try again.';

  @override
  String get savingWord => 'Saving…';

  @override
  String get sendingWord => 'Sending…';

  @override
  String get beforeCopy => 'Before you copy';

  @override
  String get notCheckedOwn =>
      'Your own edits were not checked for claims. Read them once more before you submit.';

  @override
  String blanksLeft(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count blanks are still in the text, for example “$example”.',
      one: '1 blank is still in the text: “$example”.',
    );
    return '$_temp0';
  }

  @override
  String overLimit(String count, String limit) {
    return 'This is $count characters. Your limit is $limit.';
  }

  @override
  String neverSubmits(String name) {
    return 'Tapish does not log in to $name, submit proposals or send messages for you.';
  }

  @override
  String get checkAiAllowed =>
      'Check whether the client allows AI-written text. Say so if they ask.';

  @override
  String get showMe => 'Show me';

  @override
  String get copyAnyway => 'Copy anyway';

  @override
  String didYouSubmit(String name) {
    return 'Did you submit it on $name?';
  }

  @override
  String get onlyCopied =>
      'Tapish copied your proposal. It did not send anything.';

  @override
  String get yesSubmitted => 'Yes, I submitted it';

  @override
  String get notYet => 'Not yet';

  @override
  String get copyAgain => 'Copy again';

  @override
  String get reportDraft => 'Report a problem with this draft';

  @override
  String get reportUntrue => 'It says something untrue about me';

  @override
  String get reportUnsafe => 'It is offensive or unsafe';

  @override
  String get reportFollowed => 'It followed instructions hidden in the lead';

  @override
  String get reportOther => 'Something else';

  @override
  String get reportNote => 'Note (optional)';

  @override
  String get reportTexts =>
      'Include the draft and the lead text so support can read them.';

  @override
  String get sendReport => 'Send report';

  @override
  String get reportThanks => 'Thanks. We will look at it.';

  @override
  String get claimsEmpty => 'Claims appear here once there is a draft.';

  @override
  String get checkOffline => 'You are offline.';

  @override
  String get checkPaused => 'The check is paused for a few minutes.';

  @override
  String get simpleCheck =>
      'Simple check: it finds numbers and names that are not in your profile or the lead. Read the text yourself too.';

  @override
  String get checkUnavailable => 'The check is not available right now.';

  @override
  String get checkNow => 'Check now';

  @override
  String get checkingClaims => 'Checking claims…';

  @override
  String get claimsUnchecked => 'Claims could not be checked yet.';

  @override
  String get claimsUncheckedText =>
      'Tapish checks every AI draft against your profile before you can use it.';

  @override
  String get ownNotCheckedYet => 'Your own edits were not checked yet.';

  @override
  String ownNotChecked(String reason) {
    return 'Your own edits were not checked. $reason';
  }

  @override
  String get demoCheck => 'Demo Mode uses a simple check on this device.';

  @override
  String get noClaims =>
      'This draft makes no claims about you. That is fine for a short reply. A relevant result from your profile often helps.';

  @override
  String allTraced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count claims. Every claim is in your profile.',
      one: '1 claim. It is in your profile.',
    );
    return '$_temp0';
  }

  @override
  String claimsSummary(int count, int traced, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count claims',
      one: '1 claim',
    );
    return '$_temp0 · $traced from your profile · $open to decide';
  }

  @override
  String dismissedBy(String name) {
    return 'Dismissed by $name';
  }

  @override
  String get keptByYou => 'Kept by you';

  @override
  String get nowInProfile => 'Now in your profile';

  @override
  String get allowForDraft => 'Allow for this draft';

  @override
  String get removeWord => 'Remove';

  @override
  String get rewriteWord => 'Rewrite';

  @override
  String get editMyself => 'Edit it myself';

  @override
  String get notAboutMe => 'This is not about my experience';

  @override
  String lengthOff(int words, String length, int least, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words words',
      one: '1 word',
    );
    return 'This is $_temp0. A $length draft is $least to $most.';
  }

  @override
  String lengthRight(String length, int words) {
    String _temp0 = intl.Intl.pluralLogic(
      words,
      locale: localeName,
      other: '$words words',
      one: '1 word',
    );
    return 'Length is right: $length, $_temp0.';
  }

  @override
  String get openingRight => 'The opening is about the client’s problem.';

  @override
  String get openingYou =>
      'The opening talks about you first. Start with what the client needs.';

  @override
  String get openingJob =>
      'The opening does not mention what the client asked for.';

  @override
  String get hasQuestion => 'There is a question for the client.';

  @override
  String get needsQuestion =>
      'Add one question. It gives the client a reason to reply.';

  @override
  String openClaims(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count claims need your decision.',
      one: '1 claim needs your decision.',
    );
    return '$_temp0';
  }

  @override
  String get claimsNotChecked => 'Claims were not checked.';

  @override
  String get everyClaim => 'Every claim is in your profile.';

  @override
  String get noOpenClaims => 'No claim is open.';

  @override
  String dismissedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You dismissed $count flags.',
      one: 'You dismissed 1 flag.',
    );
    return '$_temp0';
  }

  @override
  String get noBlanks => 'No blanks left.';

  @override
  String get checklistEmpty => 'The checklist appears once there is a draft.';

  @override
  String get checkPass => 'Pass';

  @override
  String get checkFix => 'Fix';

  @override
  String get checkUnknown => 'Not checked';

  @override
  String get anglesEmpty =>
      'Angles appear here with your first draft. You can choose the angle for it in the brief.';

  @override
  String get anglesByHand =>
      'These angles belong to an AI draft. Write a draft to see them.';

  @override
  String get anglesIntro =>
      'One lead, several ways to answer it. Pick the angle that fits this client.';

  @override
  String get inThisDraft => 'In this draft';

  @override
  String get useOpening => 'Use this opening';

  @override
  String get rewriteThisWay => 'Rewrite the draft this way';

  @override
  String get noOtherAngle => 'No other angle is ready for this lead.';

  @override
  String get similarNot =>
      'Similar work: tick a past result in the brief to use this angle.';

  @override
  String get planNot => 'A clear plan: not used for a short reply.';

  @override
  String changesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count AI changes left for this draft',
      one: '1 AI change left for this draft',
      zero: 'No AI changes left for this draft',
    );
    return '$_temp0';
  }

  @override
  String get compareVersions => 'Compare in versions';

  @override
  String get openBrief => 'Open the brief';

  @override
  String get searchSnippets => 'Search snippets';

  @override
  String noSnippet(String query) {
    return 'No snippets match “$query”.';
  }

  @override
  String get snippetsEmpty =>
      'No snippets yet. A snippet is a piece of text you use again and again, such as how you run a project or how you take payment.';

  @override
  String get insertWord => 'Insert';

  @override
  String snippetAdded(String name) {
    return '“$name” added';
  }

  @override
  String get snippetTooLong =>
      'This snippet does not fit. The draft is near its 10,000 character limit.';

  @override
  String get newSnippet => 'New snippet';

  @override
  String get versionsEmpty =>
      'Versions appear here as you write. Every AI draft and every restore is kept.';

  @override
  String get oneEachAngle => 'One for each angle';

  @override
  String versionNumber(int number) {
    return 'Version $number';
  }

  @override
  String wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String characterCount(String count) {
    return '$count characters';
  }

  @override
  String get unpinWord => 'Stop keeping';

  @override
  String get versionsKept =>
      'Tapish keeps the 50 newest versions and any you keep.';

  @override
  String get versionRestored => 'Version restored. The text before it is kept.';

  @override
  String get viewText => 'Show the text';

  @override
  String get compareNow => 'Compare with current';

  @override
  String get restoreWord => 'Restore';

  @override
  String get thatVersion => 'That version';

  @override
  String get textNow => 'The text now';

  @override
  String get briefTitle => 'Brief';

  @override
  String get briefText =>
      'These choices shape the next draft. They never change the text you have.';

  @override
  String get briefLength => 'Length';

  @override
  String get briefLimit => 'Character limit (optional)';

  @override
  String get briefLimitHelp =>
      'Use this when the box you will paste into has a limit.';

  @override
  String get briefLimitWrong => 'Use a whole number from 200 to 10,000.';

  @override
  String get briefAngle => 'Angle';

  @override
  String get briefTone => 'Tone';

  @override
  String get briefPoints => 'Points to make';

  @override
  String get briefFacts => 'Profile facts to use';

  @override
  String moveUp(String item) {
    return 'Move “$item” up';
  }

  @override
  String get pointsFull => '6 points is the most a short reply can carry.';

  @override
  String get addPoint => 'Add a point';

  @override
  String get suggestedPoints => 'Suggested from this lead';

  @override
  String pointAnswer(String question) {
    return 'Answer: $question';
  }

  @override
  String pointDeadline(String day) {
    return 'Say whether $day works';
  }

  @override
  String pointBudget(String amount) {
    return 'Say what fits in $amount';
  }

  @override
  String get noFacts =>
      'Your profile has no facts yet. A draft can only say what is in your profile.';

  @override
  String get openProfile => 'Open my profile';

  @override
  String get searchFacts => 'Search facts';

  @override
  String get tickAll => 'Tick all';

  @override
  String get untickAll => 'Untick all';

  @override
  String get matchesLead => 'Matches this lead';

  @override
  String get panelClaims => 'Claims';

  @override
  String get panelChecklist => 'Checklist';

  @override
  String get panelAngles => 'Angles';

  @override
  String get panelSnippets => 'Snippets';

  @override
  String get panelVersions => 'Versions';

  @override
  String get openingDraft => 'Opening the draft…';

  @override
  String get changesUsed => 'This draft has used its 5 AI changes';

  @override
  String changesUsedText(int left) {
    return 'One more change uses 1 of your monthly drafts ($left left).';
  }

  @override
  String get useOneDraft => 'Use 1 draft';

  @override
  String get needsAccount => 'This needs an account';

  @override
  String get needsAccountText => 'Demo Mode builds sample drafts only.';

  @override
  String get sentenceRemoved => 'Sentence removed';

  @override
  String get copyFailed =>
      'The text could not be copied. Select it and copy it yourself.';

  @override
  String get markedSubmitted => 'Marked as submitted';

  @override
  String get startTemplate => 'Start from a template';

  @override
  String get templateKeeps => 'The text you have now is kept in Versions.';

  @override
  String get noTemplates =>
      'No reply templates here. Restore the starter set or make your own.';

  @override
  String get proposalTitle => 'Proposal';

  @override
  String get rewriteParagraph => 'Rewrite this paragraph';

  @override
  String get saveSnippet => 'Save selection as snippet';

  @override
  String get nextFlag => 'Next flag';

  @override
  String get iSubmitted => 'I submitted it';

  @override
  String get allowAi => 'Turn AI on for this lead';

  @override
  String get askedNoAi => 'The client asked for no AI';

  @override
  String get backToLead => 'Back to the lead';

  @override
  String get backToText => 'Back to the text';

  @override
  String get typeProposal => 'Type or paste your proposal';

  @override
  String get proposalText => 'Proposal text';

  @override
  String get draftFull => 'This draft is at the 10,000 character limit.';

  @override
  String get sampleLine =>
      'Sample draft. Built on this device from a template and the sample profile. It was not written by AI.';

  @override
  String get showClient => 'Show what the client wrote';

  @override
  String get hideClient => 'Hide what the client wrote';

  @override
  String get clientWrote => 'What the client wrote';

  @override
  String youSubmit(String name) {
    return 'You submit this yourself on $name';
  }

  @override
  String keepOn(String name) {
    return 'Tapish never submits, bids or sends messages for you. Keep messages and payment on $name.';
  }

  @override
  String leadClosed(String stage) {
    return 'This lead is marked $stage. Reopen it to write a new draft.';
  }

  @override
  String get aiOffForLead => 'AI drafting is off for this lead';

  @override
  String get noAiFound =>
      'This lead says the client does not want AI-written replies. You can write by hand, start from a template or add snippets.';

  @override
  String get noAiText =>
      'The client asked for no AI. You can write by hand, start from a template or add snippets.';

  @override
  String get readDifferently => 'I read it differently, turn AI on';

  @override
  String get changedElsewhere => 'This draft was changed on another device';

  @override
  String get changedElsewhereText => 'Both copies are kept in Versions.';

  @override
  String get viewWord => 'View';

  @override
  String get steeringFound =>
      'This lead contains text written to steer AI tools';

  @override
  String get steeringText =>
      'Tapish ignored it. Some clients add a line like this to check that a person read the post. Read it, and if you want to follow it, type that part yourself.';

  @override
  String get showText => 'Show the text';

  @override
  String get contactInDraft => 'There are contact details in this draft';

  @override
  String contactInDraftText(String name) {
    return 'Marketplaces usually do not allow contact details in a proposal. Check the rules of $name.';
  }

  @override
  String get leadCut =>
      'This lead is very long. The draft used the first 12,000 characters.';

  @override
  String pointsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
      zero: 'no points',
    );
    return '$_temp0';
  }

  @override
  String factsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count facts',
      one: '1 fact',
    );
    return '$_temp0';
  }

  @override
  String get changeWord => 'Change';

  @override
  String get briefChanged => 'Brief changed. Write again to use it.';

  @override
  String otherAngles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See $count other angles',
      one: 'See 1 other angle',
    );
    return '$_temp0';
  }

  @override
  String get noDraft => 'No draft yet';

  @override
  String get noDraftText =>
      'Tapish can write a first draft from this lead and your profile, or you can write it yourself.';

  @override
  String get writeDraft => 'Write a draft';

  @override
  String get writeMyself => 'Write it myself';

  @override
  String get writeAgain => 'Write it again';

  @override
  String get stageReading => 'Reading the lead and your profile';

  @override
  String get stageWriting => 'Writing';

  @override
  String get stageChecking => 'Checking claims against your profile';

  @override
  String get stageSample => 'Building a sample draft';

  @override
  String get stopWord => 'Stop';

  @override
  String get takesLonger => 'This is taking longer than usual.';

  @override
  String get keepWaiting => 'Keep waiting';

  @override
  String get meterDemo => 'Demo Mode: sample drafts only';

  @override
  String get meterNoKey => 'AI is in test mode here: sample drafts only';

  @override
  String meterLeft(String left, String most) {
    return '$left of $most AI drafts left this month';
  }

  @override
  String claimsToDecide(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count claims need your decision before you can copy.',
      one: '1 claim needs your decision before you can copy.',
    );
    return '$_temp0';
  }

  @override
  String get openClaimsPanel => 'Open Claims';

  @override
  String get copyProposalText => 'Copy text';

  @override
  String get copyProposal => 'Copy proposal';

  @override
  String get copyAndOpen => 'Copy and open the post';

  @override
  String countOf(int part, int all) {
    return '$part of $all';
  }

  @override
  String get templates => 'Templates';

  @override
  String get templatesLine => 'Replies, snippets and emails';

  @override
  String get templatesText =>
      'Text you write once and use again. There is no AI in it.';

  @override
  String get replyTemplates => 'Reply templates';

  @override
  String get newTemplate => 'New template';

  @override
  String get editTemplate => 'Edit template';

  @override
  String get editSnippet => 'Edit snippet';

  @override
  String textsFull(int most) {
    return 'This workspace has $most of these, which is the most it can hold. Delete one you no longer use.';
  }

  @override
  String get searchTexts => 'Search templates and snippets';

  @override
  String nothingMatches(String query) {
    return 'Nothing matches “$query”.';
  }

  @override
  String get starterWord => 'Starter';

  @override
  String duplicateItem(String item) {
    return 'Duplicate “$item”';
  }

  @override
  String copyOf(String name) {
    return '$name (copy)';
  }

  @override
  String textDeleted(String name) {
    return '“$name” deleted';
  }

  @override
  String get restoreStarters => 'Restore starter set';

  @override
  String get restoreStartersText =>
      'Adds back every starter that was deleted or edited, as a fresh copy. Nothing of yours is changed.';

  @override
  String get startersRestored => 'Starter set restored';

  @override
  String get backToTemplates => 'Back to templates';

  @override
  String get textGone => 'This text is not here any more.';

  @override
  String get nameWord => 'Name';

  @override
  String get nameMissing => 'Give it a name.';

  @override
  String get titleWord => 'Title';

  @override
  String get titleMissing => 'Give it a title.';

  @override
  String get textWord => 'Text';

  @override
  String get blanksHelp =>
      'Put [square brackets] around what you fill in each time, such as [their main goal].';

  @override
  String get snippetNeedsText => 'A snippet needs some text.';

  @override
  String get templateNeedsText => 'A template needs some text.';

  @override
  String get addField => 'Add a field';

  @override
  String get addFieldText => 'A field is filled in when you use the text.';

  @override
  String get fieldMyName => 'Your name';

  @override
  String get fieldBusiness => 'Your business name';

  @override
  String get fieldClientName => 'Client’s name';

  @override
  String get fieldClientFirst => 'Client’s first name';

  @override
  String get fieldClientCompany => 'Client’s company';

  @override
  String get fieldLeadTitle => 'Lead title';

  @override
  String get fieldToday => 'Today’s date';

  @override
  String get starterEdit =>
      'This is a starter. Your changes make it yours, and the starter set can be restored.';

  @override
  String get workProof => 'Results and clients';

  @override
  String get workProofText =>
      'What a proposal can prove. It never says more than this.';

  @override
  String workLine(int results, int clients) {
    String _temp0 = intl.Intl.pluralLogic(
      results,
      locale: localeName,
      other: '$results results',
      one: '1 result',
      zero: 'No results',
    );
    String _temp1 = intl.Intl.pluralLogic(
      clients,
      locale: localeName,
      other: '$clients clients',
      one: '1 client',
      zero: 'no clients',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get yearsField => 'Years of experience (optional)';

  @override
  String get yearsWrong => 'Use a whole number from 0 to 60.';

  @override
  String get resultsText =>
      'Use real numbers you can show. A proposal repeats them exactly as you type them.';

  @override
  String get resultsEmpty =>
      'No results yet. One real result with a number does more for a proposal than a list of skills.';

  @override
  String get addResult => 'Add a result';

  @override
  String get editResult => 'Edit result';

  @override
  String get resultTitleHelp =>
      'For example: Rebuilt the checkout for an online shop';

  @override
  String get whatYouDid => 'What you did';

  @override
  String get resultNumbers => 'Numbers (up to 3)';

  @override
  String numberLabel(int index) {
    return 'Number $index: what it is';
  }

  @override
  String numberValue(int index) {
    return 'Value $index';
  }

  @override
  String get yearOptional => 'Year (optional)';

  @override
  String yearWrong(String year) {
    return 'Enter a year from 1950 to $year.';
  }

  @override
  String get clientsToName => 'Clients you may name';

  @override
  String get clientsText =>
      'Only name a client who agreed to it. If you met a client on a marketplace, check its rules first.';

  @override
  String get clientsEmpty =>
      'No clients listed. Proposals will not name or describe any client.';

  @override
  String get addClient => 'Add a client';

  @override
  String get editClient => 'Edit client';

  @override
  String get clientNameField => 'Client’s name or company';

  @override
  String get clientDescribe => 'How to describe them without the name';

  @override
  String get clientDescribeHelp => 'For example: an online shop in the UK';

  @override
  String get clientNeedsText =>
      'Add a description, or this client will not be mentioned.';

  @override
  String get mayName => 'I may name them';

  @override
  String get mayDescribe => 'Describe them, do not name them';

  @override
  String get mayNot => 'Do not mention them';

  @override
  String get backToWork => 'Back to results and clients';

  @override
  String get onWord => 'On';

  @override
  String get offWord => 'Off';

  @override
  String changeDraft(String title) {
    return 'Proposal for “$title”';
  }

  @override
  String changeNewText(String title) {
    return 'New template: “$title”';
  }

  @override
  String changeText(String title) {
    return 'Template: “$title”';
  }

  @override
  String changeTextDeleted(String title) {
    return 'Template deleted: “$title”';
  }

  @override
  String get readWithAi => 'Read with AI';

  @override
  String get readWithAiText =>
      'Fills in what the text says and nobody has filled in yet.';

  @override
  String get readingNow => 'Reading…';

  @override
  String get aiReadDone =>
      'The details are filled in from the text. Check them.';

  @override
  String get aiReadFailed =>
      'The text could not be read just now. Nothing was counted. Fill in the fields by hand, or try again.';

  @override
  String readingsUsed(String most, String day) {
    return 'You have used all $most AI readings for this month. You get more on $day.';
  }

  @override
  String get aiNeedsConnection => 'You are offline. AI needs a connection.';

  @override
  String get readByAi => 'Read by AI';

  @override
  String get writeProposal => 'Write a proposal';

  @override
  String get clients => 'Clients';

  @override
  String get demoSettings => 'Demo settings. Changes stay in the demo.';

  @override
  String get tasks => 'Tasks';

  @override
  String thingsNeedYou(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n things need you today.',
      one: '1 thing needs you today.',
      zero: 'Nothing is urgent today.',
    );
    return '$_temp0';
  }

  @override
  String get overdue => 'Overdue';

  @override
  String get dueToday => 'Due today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get thisWeek => 'This week';

  @override
  String get later => 'Later';

  @override
  String get noDate => 'No date';

  @override
  String get backFromSnooze => 'Back from snooze';

  @override
  String get draftProposal => 'Draft proposal';

  @override
  String get allTasks => 'All tasks';

  @override
  String inboxMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new leads',
      one: '1 new lead',
    );
    return 'Inbox: $_temp0';
  }

  @override
  String pipelineOpen(int n) {
    return 'Pipeline: $n open';
  }

  @override
  String get quietTitle => 'All clear';

  @override
  String get quietText =>
      'Nothing is overdue, due or hot. New leads and tasks show here.';

  @override
  String get addTask => 'Add task';

  @override
  String get editTask => 'Edit task';

  @override
  String get deleteTask => 'Delete task';

  @override
  String get taskDeleted => 'Task deleted.';

  @override
  String get taskDone => 'Task done.';

  @override
  String get taskTitle => 'What needs to be done?';

  @override
  String get taskTitleEmpty => 'Give the task a title.';

  @override
  String get quickTask => 'Type a task and press Enter';

  @override
  String get noTasksTitle => 'No tasks';

  @override
  String get noTasksText =>
      'When you set a next step on a lead, it shows here.';

  @override
  String get noTasksHere => 'No tasks here yet.';

  @override
  String get noNextStepAsk => 'No next step. What happens next with this lead?';

  @override
  String get setNextStep => 'Set next step';

  @override
  String get nextStep => 'Next step';

  @override
  String get makeNextStep => 'Make this the next step';

  @override
  String nextStepNow(String title) {
    return 'Next step is now: $title';
  }

  @override
  String get belongsTo => 'Belongs to';

  @override
  String get nothing => 'Nothing';

  @override
  String get searchRecords => 'Search leads and clients';

  @override
  String get noRecord => 'No lead or client matches.';

  @override
  String get dueDate => 'Due date';

  @override
  String get timeField => 'Time';

  @override
  String get noTime => 'No time';

  @override
  String get repeatField => 'Repeat';

  @override
  String get repeatNever => 'Never';

  @override
  String get repeatDay => 'Every day';

  @override
  String get repeatWeekday => 'Every weekday';

  @override
  String get repeatWeek => 'Every week';

  @override
  String get repeatTwoWeeks => 'Every 2 weeks';

  @override
  String get repeatMonth => 'Every month';

  @override
  String get repeatYear => 'Every year';

  @override
  String get repeatUntil => 'Repeat until';

  @override
  String get repeats => 'Repeats';

  @override
  String get taskNotes => 'Notes (optional)';

  @override
  String overdueDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Overdue $n days',
      one: 'Overdue 1 day',
      zero: 'Overdue today',
    );
    return '$_temp0';
  }

  @override
  String dayAtTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String taskSpoken(String title, String state) {
    return '$title, $state';
  }

  @override
  String get done => 'done';

  @override
  String get notDone => 'not done';

  @override
  String get showDone => 'Show done';

  @override
  String doneAgo(String when) {
    return 'Done $when';
  }

  @override
  String get taskCancelled => 'Cancelled: lead lost';

  @override
  String get changeDate => 'Change date';

  @override
  String get nextWeek => 'Next week';

  @override
  String get pickDate => 'Pick a date';

  @override
  String moreFor(String title) {
    return 'More for $title';
  }

  @override
  String askNextStep(String title) {
    return 'What is the next step for “$title”?';
  }

  @override
  String get followUpThree => 'Follow up in 3 days';

  @override
  String get callThem => 'Call them';

  @override
  String get sendAProposal => 'Send a proposal';

  @override
  String get waitReply => 'Wait for their reply until…';

  @override
  String get somethingElse => 'Something else';

  @override
  String get noNextStep => 'No next step';

  @override
  String taskFollowUp(String name) {
    return 'Follow up with $name';
  }

  @override
  String taskCall(String name) {
    return 'Call $name';
  }

  @override
  String taskProposal(String name) {
    return 'Send a proposal to $name';
  }

  @override
  String taskCheckReply(String name) {
    return 'Check for a reply from $name';
  }

  @override
  String get backToToday => 'Back to Today';

  @override
  String get moveTo => 'Move to…';

  @override
  String moveTitle(String title) {
    return 'Move “$title”';
  }

  @override
  String stagePlace(int n, int count) {
    return '$n of $count';
  }

  @override
  String get currentStage => 'Current';

  @override
  String get stageNewBack => 'New (back to the inbox)';

  @override
  String lostTitle(String title) {
    return 'Mark “$title” as lost';
  }

  @override
  String get whyLost => 'Why was it lost?';

  @override
  String get lostNote => 'Anything to remember? (optional)';

  @override
  String get lostNoteOther => 'What happened?';

  @override
  String lostStops(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'This closes $n open tasks.',
      one: 'This closes 1 open task.',
    );
    return '$_temp0';
  }

  @override
  String get markLost => 'Mark as lost';

  @override
  String get markedLost => 'Marked as lost.';

  @override
  String get lostPrice => 'Price too high';

  @override
  String get lostSomeoneElse => 'Chose someone else';

  @override
  String get lostNoReply => 'No reply';

  @override
  String get lostTiming => 'Timing or budget changed';

  @override
  String get lostNotAFit => 'Not a good fit';

  @override
  String get lostCancelled => 'Project cancelled';

  @override
  String get lostDeclined => 'I decided not to go ahead';

  @override
  String get otherReason => 'Other';

  @override
  String get wonTitle => 'You won it';

  @override
  String get finalValue => 'Final value (optional)';

  @override
  String get wonNote => 'What won it? (optional)';

  @override
  String get client => 'Client';

  @override
  String useClient(String name) {
    return 'Use $name';
  }

  @override
  String newClientNamed(String name) {
    return 'Create a new client: $name';
  }

  @override
  String get sameEmail => 'Same email';

  @override
  String get samePhone => 'Same phone number';

  @override
  String get sameName => 'Same name';

  @override
  String get otherClient => 'Another client';

  @override
  String wonOnMarketplace(String name) {
    return 'This lead came from $name. Keep messages and payment on $name, as its terms require.';
  }

  @override
  String get markWon => 'Mark as won';

  @override
  String get markedWon => 'Marked as won.';

  @override
  String get pipelineEmpty => 'Nothing in your pipeline yet';

  @override
  String get pipelineEmptyText =>
      'A lead moves here when you contact the client or send a proposal.';

  @override
  String get goToLeads => 'Go to Leads';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String noNextStepCount(int n) {
    return '$n with no next step';
  }

  @override
  String overdueCount(int n) {
    return '$n overdue';
  }

  @override
  String quietCount(int n) {
    return '$n quiet';
  }

  @override
  String quietFor(int n) {
    return 'Quiet $n days';
  }

  @override
  String get searchPipeline => 'Search the pipeline';

  @override
  String showSnoozed(int n) {
    return 'Show snoozed ($n)';
  }

  @override
  String get sortNextStep => 'Next step first';

  @override
  String get sortValue => 'Highest value first';

  @override
  String get sortInStage => 'Longest in stage first';

  @override
  String get sortActivity => 'Latest activity first';

  @override
  String get orderCards => 'Order of cards';

  @override
  String daysInStage(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days in stage',
      one: '1 day in stage',
      zero: 'In stage since today',
    );
    return '$_temp0';
  }

  @override
  String get lastThirty => 'Last 30 days';

  @override
  String moreCurrencies(int n) {
    return '+$n more';
  }

  @override
  String get noClientName => 'No client name';

  @override
  String get noValue => 'No value';

  @override
  String snoozedUntil(String when) {
    return 'Snoozed until $when';
  }

  @override
  String pickedUp(String title, String stage, int n, int count) {
    return 'Picked up $title. $stage, $n of $count. Use the arrow keys to choose a stage.';
  }

  @override
  String overStage(String stage, int n, int count) {
    return '$stage, $n of $count';
  }

  @override
  String moveCancelled(String title, String stage) {
    return 'Move cancelled. $title is still in $stage.';
  }

  @override
  String get forecast => 'Forecast';

  @override
  String get forecastEmpty => 'No open leads with a value yet';

  @override
  String get forecastEmptyText => 'Add a value to a lead to see it here.';

  @override
  String get totalOpen => 'Total open';

  @override
  String weightedIs(String amount) {
    return 'Weighted: $amount';
  }

  @override
  String get weightedNote =>
      'Weighted = value × the chance you set for the stage. These are your own estimates.';

  @override
  String get noChance => 'No chance set';

  @override
  String withoutValue(int n) {
    return '$n without a value, not counted';
  }

  @override
  String get wonThisMonth => 'Won this month';

  @override
  String get wonLastMonth => 'Won last month';

  @override
  String get setChances => 'Set chances per stage';

  @override
  String get backToPipeline => 'Back to Pipeline';

  @override
  String get pipelineSettings => 'Pipeline';

  @override
  String get pipelineSettingsLine => 'Chances, quiet leads and lost reasons';

  @override
  String get chancesTitle => 'Chance to win, in percent';

  @override
  String get chancesText =>
      'Your own estimates. Leave a stage empty to count nothing for it.';

  @override
  String get chanceWrong => 'Enter a whole number from 0 to 100.';

  @override
  String get quietField =>
      'Mark a lead as quiet after this many days without activity';

  @override
  String get quietWrong => 'Enter a whole number from 1 to 60.';

  @override
  String get ownReasons => 'Your own lost reasons';

  @override
  String get addReason => 'Add a reason';

  @override
  String get snooze => 'Snooze';

  @override
  String get snoozeUntil => 'Snooze until';

  @override
  String get wakeUp => 'Wake up now';

  @override
  String get inThreeDays => 'In 3 days';

  @override
  String get nextMonday => 'Next Monday';

  @override
  String get noSnoozed => 'No snoozed leads';

  @override
  String get noClosed => 'No closed leads';

  @override
  String get noOpenLeads => 'No open leads';

  @override
  String clientCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients',
      one: '1 client',
    );
    return '$_temp0';
  }

  @override
  String get searchClients => 'Search clients';

  @override
  String get noClientsTitle => 'No clients yet';

  @override
  String get noClientsText =>
      'A client is added when you win a lead. You can also add one yourself.';

  @override
  String get noClientMatch => 'No client matches.';

  @override
  String showArchived(int n) {
    return 'Show archived ($n)';
  }

  @override
  String openLeads(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n open leads',
      one: '1 open lead',
      zero: 'No open leads',
    );
    return '$_temp0';
  }

  @override
  String get archived => 'Archived';

  @override
  String get doNotContact => 'Do not contact';

  @override
  String onMarketplace(String name) {
    return 'On $name';
  }

  @override
  String get backToClients => 'Back to Clients';

  @override
  String get clientGone => 'This client does not exist or was deleted.';

  @override
  String clientFrom(String name) {
    return 'This client came from $name';
  }

  @override
  String clientFromText(String name) {
    return 'Keep messages and payment on $name, as its terms require.';
  }

  @override
  String stopContactTitle(String name) {
    return 'Stop all contact with $name?';
  }

  @override
  String get stopContactText =>
      'Tapish will not write to anyone at this client. You can still add notes and tasks.';

  @override
  String contactStopped(String name) {
    return '$name will not be contacted.';
  }

  @override
  String noContactText(String when) {
    return 'Tapish will not write to anyone here. Set $when.';
  }

  @override
  String get allowContact => 'Allow contact again';

  @override
  String get archive => 'Archive';

  @override
  String get clientArchived => 'Client archived.';

  @override
  String get clientIsArchived => 'This client is archived.';

  @override
  String get restore => 'Restore';

  @override
  String get deleteClient => 'Delete client';

  @override
  String get clientDeleted => 'Client deleted.';

  @override
  String get clientInUse => 'This client has leads. Archive it instead.';

  @override
  String get openNow => 'Open now';

  @override
  String get people => 'People';

  @override
  String get addPerson => 'Add person';

  @override
  String get editPerson => 'Edit person';

  @override
  String get removePerson => 'Remove person';

  @override
  String get personRemoved => 'Person removed.';

  @override
  String get personName => 'Name';

  @override
  String get personNameEmpty => 'Enter a name.';

  @override
  String get personRole => 'Role (optional)';

  @override
  String get primaryContact => 'Primary contact';

  @override
  String get getsInvoices => 'Send invoices to this person';

  @override
  String get invoicesHere => 'Invoices go here';

  @override
  String get noPeople => 'No people yet.';

  @override
  String emailTaken(String name) {
    return 'This email is also on “$name”.';
  }

  @override
  String get clientNameEmpty => 'Give the client a name.';

  @override
  String get typeCompany => 'Company';

  @override
  String get typeIndividual => 'Individual';

  @override
  String get companyName => 'Company name (optional)';

  @override
  String get firstPerson => 'First person (optional)';

  @override
  String get howTheyPay => 'How they pay';

  @override
  String get payBank => 'Bank transfer';

  @override
  String get payLink => 'Payment link';

  @override
  String get payCash => 'Cash';

  @override
  String get payMarketplace => 'Through the marketplace';

  @override
  String get paymentTerms => 'Payment terms, in days';

  @override
  String get paymentTermsHelp => 'Empty means your usual terms.';

  @override
  String get paymentTermsWrong => 'Enter a whole number from 0 to 365.';

  @override
  String paymentTermsIs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Pays within $n days',
      one: 'Pays within 1 day',
      zero: 'Pays at once',
    );
    return '$_temp0';
  }

  @override
  String get paymentNotes => 'Payment notes';

  @override
  String get clientRate => 'Hourly rate';

  @override
  String get billingAddress => 'Billing address';

  @override
  String get taxId => 'Tax ID';

  @override
  String get taxIdHelp =>
      'For example a VAT, GST or EIN number. Tapish does not check it.';

  @override
  String get howWeWork => 'How we work';

  @override
  String get workDirect => 'Directly';

  @override
  String get workMarketplace => 'On a marketplace';

  @override
  String get marketplaceName => 'Which marketplace?';

  @override
  String get marketplaceEmpty => 'Enter the name of the marketplace.';

  @override
  String get mayBeSame => 'You may already have this client';

  @override
  String get addAnyway => 'Add anyway';

  @override
  String get clientAdded => 'Client added.';

  @override
  String get trackRecord => 'Track record';

  @override
  String leadsWon(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n leads won',
      one: '1 lead won',
    );
    return '$_temp0';
  }

  @override
  String leadsLost(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n leads lost',
      one: '1 lead lost',
    );
    return '$_temp0';
  }

  @override
  String wonFromLead(String title, String when) {
    return 'Won from “$title” $when';
  }

  @override
  String get history => 'History';

  @override
  String eventLead(String title) {
    return 'Lead added: $title';
  }

  @override
  String eventWon(String title) {
    return 'Won: $title';
  }

  @override
  String eventLost(String title) {
    return 'Lost: $title';
  }

  @override
  String eventTask(String title) {
    return 'Task done: $title';
  }

  @override
  String get eventClient => 'Client added';

  @override
  String get eventNote => 'Note added';

  @override
  String get noHistory => 'Nothing has happened with this client yet.';

  @override
  String changeTask(String title) {
    return 'Task “$title”';
  }

  @override
  String changeClient(String title) {
    return 'Client “$title”';
  }

  @override
  String changePerson(String title) {
    return 'Person “$title”';
  }

  @override
  String get newClient => 'Add client';

  @override
  String get changeClientTitle => 'Edit client';

  @override
  String get clientNameLabel => 'Name';

  @override
  String get markDone => 'Mark done';

  @override
  String showMore(int n) {
    return 'Show $n more';
  }

  @override
  String showAllCount(int n) {
    return 'Show all $n';
  }

  @override
  String shelfOpen(int n) {
    return 'Open $n';
  }

  @override
  String shelfSnoozed(int n) {
    return 'Snoozed $n';
  }

  @override
  String shelfClosed(int n) {
    return 'Closed $n';
  }

  @override
  String get messages => 'Messages';

  @override
  String get noMessages => 'No messages yet.';

  @override
  String get writeEmail => 'Write an email';

  @override
  String get logMessage => 'Log a message';

  @override
  String get startFollowUps => 'Start follow-ups';

  @override
  String mailToYou(String name) {
    return '$name wrote';
  }

  @override
  String mailFromYou(String name) {
    return 'You wrote to $name';
  }

  @override
  String mailBySequence(String name) {
    return 'From “$name”';
  }

  @override
  String get mailDraft => 'Draft';

  @override
  String get mailReview => 'Waits for your yes';

  @override
  String mailQueued(String when) {
    return 'Goes out $when';
  }

  @override
  String get mailSoon => 'Goes out in a few seconds';

  @override
  String get mailSending => 'Being sent';

  @override
  String get mailSent => 'Sent';

  @override
  String get mailDelivered => 'Delivered';

  @override
  String get mailDelayed => 'Delayed. The mail service keeps trying.';

  @override
  String get mailBounced => 'Did not arrive. The address does not work.';

  @override
  String get mailComplained => 'Marked as spam by the receiver';

  @override
  String get mailNotSent => 'Not sent';

  @override
  String get mailCancelled => 'Stopped before it was sent';

  @override
  String get mailSimulated =>
      'Not really sent. This server has no mail service.';

  @override
  String get mailDemo => 'Demo: not really sent';

  @override
  String get heldQuiet => 'Held back until working hours where they are';

  @override
  String get heldLimit => 'Held back by a sending limit';

  @override
  String get heldPaused => 'Held back because sending is paused';

  @override
  String get automaticReply => 'Automatic reply';

  @override
  String get junkMail => 'Looks like spam';

  @override
  String otherAddress(String email) {
    return 'From another address: $email';
  }

  @override
  String loggedBy(String channel) {
    return 'Noted by hand · $channel';
  }

  @override
  String get channelEmail => 'Email';

  @override
  String get channelMarketplace => 'Marketplace';

  @override
  String get channelWhatsapp => 'WhatsApp';

  @override
  String get channelPhone => 'Phone call';

  @override
  String get channelPerson => 'In person';

  @override
  String get channelOther => 'Other';

  @override
  String get readAll => 'Read all';

  @override
  String get stopSending => 'Stop';

  @override
  String get mailStopped => 'Stopped. Nothing was sent.';

  @override
  String get mailTooLate => 'Too late. It is already on its way.';

  @override
  String get openDraft => 'Continue';

  @override
  String get reviewIt => 'Look at it';

  @override
  String get deleteMessage => 'Delete message';

  @override
  String get messageDeleted => 'Message deleted.';

  @override
  String get answerIt => 'Answer';

  @override
  String composeTitle(String name) {
    return 'Email to $name';
  }

  @override
  String get composeNoName => 'New email';

  @override
  String get mailTo => 'To';

  @override
  String get mailToHelp => 'One person at a time.';

  @override
  String get otherEmail => 'Another address';

  @override
  String get mailSubject => 'Subject';

  @override
  String get mailBody => 'Message';

  @override
  String get useTemplate => 'Start from a template';

  @override
  String get whenToSend => 'When';

  @override
  String get sendNow => 'Now';

  @override
  String sendTomorrow(String time) {
    return 'Tomorrow at $time';
  }

  @override
  String get sendLater => 'Pick a day and time';

  @override
  String get sendIt => 'Send';

  @override
  String get scheduleIt => 'Schedule';

  @override
  String get saveDraft => 'Keep as a draft';

  @override
  String get draftKept => 'Kept as a draft.';

  @override
  String mailGoing(String name) {
    return 'Sending to $name…';
  }

  @override
  String mailScheduled(String when) {
    return 'Goes out $when.';
  }

  @override
  String get mailHow =>
      'It is sent from your Tapish address. Answers come back here and to your own mailbox.';

  @override
  String get firstReviewTitle => 'Check it once';

  @override
  String firstReviewText(String email) {
    return 'This is the first email to $email. Read it as they will get it.';
  }

  @override
  String get whyWrite => 'Why are you writing to them?';

  @override
  String get whyAsked => 'They asked me to, or gave me the address for this';

  @override
  String get whyWorked => 'We have worked together';

  @override
  String get whyBusiness =>
      'Their business may need what I do, and the address is public';

  @override
  String get lawNote =>
      'Laws about email differ by country. Write only to people who can expect it. A link to stop your emails and your postal address are added at the end.';

  @override
  String get followUpEnd =>
      'Your postal address and an unsubscribe link are added at the end.';

  @override
  String get sendThis => 'Send this email';

  @override
  String get backToWriting => 'Change it';

  @override
  String get errNoAddress =>
      'Enter an email address that works, such as name@example.com.';

  @override
  String get errNoSubject => 'Add a subject.';

  @override
  String get errNoMessage => 'Write a message.';

  @override
  String get errFillIn => 'Fill in the parts in [[double brackets]] first.';

  @override
  String get errMissing =>
      'A field has no value here. Replace the words in double curly brackets.';

  @override
  String get errBadTime => 'Pick a time that has not passed.';

  @override
  String get errTooLong => 'The text is too long.';

  @override
  String get errNameReserved =>
      'This name cannot be used to send emails. Change it in your account or workspace.';

  @override
  String errMarketplace(String name) {
    return 'This lead came from $name. Its rules keep the talk there, so Tapish does not email this client.';
  }

  @override
  String get errPostal =>
      'Add your postal address first. The law asks for it in emails to people who did not write to you.';

  @override
  String get addPostal => 'Add address';

  @override
  String errPaused(String day) {
    return 'Sending to new people is paused until $day, because some emails were reported or did not arrive.';
  }

  @override
  String errDaily(int n) {
    return 'You have sent $n emails today, which is the limit. Try again tomorrow.';
  }

  @override
  String errFirst(int n) {
    return 'You can write to $n new people a day. Try again tomorrow.';
  }

  @override
  String get errGone => 'This email is no longer here.';

  @override
  String get errOff => 'This sequence is switched off.';

  @override
  String get errEnded =>
      'This lead or client is closed, so nothing more is sent.';

  @override
  String get errOffline =>
      'You are offline. The draft is kept; send it when you are connected.';

  @override
  String get blockedBounced => 'Emails to this address did not arrive.';

  @override
  String get blockedComplained =>
      'This person marked an email from you as spam.';

  @override
  String get blockedUnsubscribed =>
      'This person stopped your follow-up emails. You can still answer them by hand.';

  @override
  String get blockedAsked => 'This person asked you not to email them.';

  @override
  String get blockedByYou => 'This address is on your do-not-email list.';

  @override
  String get logTitle => 'Log a message';

  @override
  String get logText =>
      'For calls, chats and messages that went another way. Your follow-ups stop when they have written.';

  @override
  String get theyWrote => 'They wrote or called';

  @override
  String get iWrote => 'I wrote or called';

  @override
  String get logChannel => 'How';

  @override
  String get logWhat => 'What was said';

  @override
  String get logSave => 'Save';

  @override
  String get messageLogged => 'Message saved.';

  @override
  String get logWhen => 'Day';

  @override
  String get seqTitle => 'Follow-ups';

  @override
  String get seqText =>
      'A sequence sends emails and makes tasks over some days. It stops when the person answers.';

  @override
  String seqRunning(String name) {
    return 'Follow-ups are on: $name';
  }

  @override
  String seqReview(String name) {
    return 'Follow-ups wait for you: $name';
  }

  @override
  String seqPaused(String name) {
    return 'Follow-ups are paused: $name';
  }

  @override
  String seqNext(int done, int n, String when) {
    return '$done of $n steps done. Next: $when.';
  }

  @override
  String seqProgress(int done, int n) {
    return '$done of $n steps done.';
  }

  @override
  String get seqPause => 'Pause';

  @override
  String get seqResume => 'Go on';

  @override
  String get seqRemove => 'Stop follow-ups';

  @override
  String get seqStopped => 'Follow-ups stopped.';

  @override
  String seqEnded(String name, String when, String reason) {
    return '$name ended $when: $reason';
  }

  @override
  String get endReplied => 'they answered';

  @override
  String get endLead => 'the lead was closed';

  @override
  String get endUnsubscribed => 'they do not want follow-ups';

  @override
  String get endFailed => 'the email did not arrive';

  @override
  String get endByYou => 'you stopped them';

  @override
  String get endMoved => 'another sequence started';

  @override
  String get endNotReviewed => 'a text waited 14 days for your yes';

  @override
  String get endDone => 'all steps are done';

  @override
  String startTitle(String name) {
    return 'Start follow-ups for $name';
  }

  @override
  String get startWhich => 'Sequence';

  @override
  String get startNone =>
      'No sequence is switched on for this. Make one in the settings.';

  @override
  String get startPlan => 'What will happen';

  @override
  String startStep(String when, String what) {
    return '$when · $what';
  }

  @override
  String get stepEmail => 'Email';

  @override
  String get stepTask => 'Task';

  @override
  String stepWait(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return 'Wait $_temp0';
  }

  @override
  String get stepAuto => 'Goes by itself';

  @override
  String get stepAsks => 'Asks you first';

  @override
  String get stepFirst =>
      'Asks you first, because it is the first email to this address';

  @override
  String get stepFill => 'Asks you first, because a part must be filled in';

  @override
  String get stepChange => 'Change for this person';

  @override
  String startReplaces(String name) {
    return 'This takes the place of “$name”.';
  }

  @override
  String get startYes => 'Start';

  @override
  String get startNote =>
      'When you press Start you say yes to these exact texts. Each automatic email waits 10 minutes in which you can stop it.';

  @override
  String get seqStarted => 'Follow-ups started.';

  @override
  String get approvals => 'Waiting for your yes';

  @override
  String approvalLine(String name, String subject) {
    return '$name · $subject';
  }

  @override
  String get approveTitle => 'Send this email?';

  @override
  String get approveYes => 'Send';

  @override
  String get approveSkip => 'Leave it out';

  @override
  String get approveSkipped => 'Left out. The next steps go on.';

  @override
  String get newSequence => 'New sequence';

  @override
  String get editSequence => 'Change sequence';

  @override
  String get backToSequences => 'Back to follow-ups';

  @override
  String get seqForLeads => 'For leads';

  @override
  String get seqForClients => 'For clients';

  @override
  String seqSteps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String get seqOn => 'Switched on';

  @override
  String get seqOffWord => 'Off';

  @override
  String get seqTarget => 'Who is it for';

  @override
  String get seqTime => 'Time of day';

  @override
  String get seqTimeHelp =>
      'Where the client is. Weekends and hours outside your sending times are skipped.';

  @override
  String get seqAddWait => 'Add a wait';

  @override
  String get seqAddEmail => 'Add an email';

  @override
  String get seqAddTask => 'Add a task';

  @override
  String get seqDays => 'Days';

  @override
  String get seqDaysBad => 'Enter 1 to 365.';

  @override
  String get seqTaskTitle => 'Task';

  @override
  String get seqAuto => 'Send by itself';

  @override
  String get seqAutoOff =>
      'This text has a part to fill in or a title from outside, so it always asks first.';

  @override
  String seqNumber(int n, String what) {
    return '$n. $what';
  }

  @override
  String get seqNotFinished => 'Fill in every step before you switch it on.';

  @override
  String get seqNoSteps => 'Add at least one step.';

  @override
  String seqDeleted(String name) {
    return '$name deleted. Its follow-ups have stopped.';
  }

  @override
  String deleteSequenceTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteSequenceText => 'Everyone in it stops getting follow-ups.';

  @override
  String get deleteSequence => 'Delete sequence';

  @override
  String get seqGone => 'This sequence is no longer here.';

  @override
  String seqRunningIn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n people are in it now. Changes reach only those who start later.',
      one: '1 person is in it now. Changes reach only those who start later.',
      zero: 'Nobody is in it now.',
    );
    return '$_temp0';
  }

  @override
  String get mailSettings => 'Email and automation';

  @override
  String get mailSettingsLine => 'How your emails look and when they go';

  @override
  String get mailOffServer =>
      'This server has no mail service yet, so emails are kept here and not really sent.';

  @override
  String get mailInDemo =>
      'In the demo nothing is really sent. You can try all of it safely.';

  @override
  String get mailFrom => 'Your emails';

  @override
  String mailFromText(String address) {
    return 'They come from $address.';
  }

  @override
  String get mailFromNone =>
      'They come from an address that Tapish makes for your workspace.';

  @override
  String get postalAddress => 'Postal address';

  @override
  String get postalHelp =>
      'Shown at the end of follow-ups and first emails, as the law asks.';

  @override
  String get withBusiness => 'Show the business name after my name';

  @override
  String get signature => 'Signature';

  @override
  String get signatureHelp =>
      'Added under every email. Your name and email address follow it.';

  @override
  String get copyReplies => 'Send me a copy of every answer';

  @override
  String mailToday(int today, int limit) {
    return '$today of $limit emails sent today.';
  }

  @override
  String get mailPausedTitle => 'Sending to new people is paused';

  @override
  String pausedSpam(String day) {
    return 'Some people marked your emails as spam. It starts again on $day. You can still answer people who wrote to you.';
  }

  @override
  String pausedBounces(String day) {
    return 'Too many emails did not arrive. It starts again on $day. You can still answer people who wrote to you.';
  }

  @override
  String get autopilotTitle => 'Automatic emails';

  @override
  String get autopilotText =>
      'They only go to people you put in a sequence, with the texts you said yes to.';

  @override
  String get autopilotPause => 'Pause everything automatic';

  @override
  String get autopilotFrom => 'Not before';

  @override
  String get autopilotUntil => 'Not after';

  @override
  String get autopilotDays => 'On these days';

  @override
  String get autopilotCancel => 'Time to stop one';

  @override
  String cancelMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minutes',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String get hoursBad => 'The end must be after the start.';

  @override
  String get blockedText => 'Nothing is sent to these addresses.';

  @override
  String get blockedNone => 'No address is on the list.';

  @override
  String get blockAdd => 'Add address';

  @override
  String blockRemoved(String email) {
    return '$email can be emailed again.';
  }

  @override
  String get mailNeedsNet =>
      'Sending and automation settings need a connection.';

  @override
  String get emailTemplates => 'Emails';

  @override
  String get newEmailTemplate => 'New email template';

  @override
  String get editEmailTemplate => 'Change email template';

  @override
  String get noEmailTemplates => 'No email templates yet.';

  @override
  String get fieldMyFirst => 'Your first name';

  @override
  String changeMessage(String title) {
    return 'A message for $title';
  }

  @override
  String get changeBlocked => 'A change to the do-not-email list';

  @override
  String get changeSequence => 'A change to a follow-up sequence';

  @override
  String eventMail(String name) {
    return 'You wrote to $name';
  }

  @override
  String eventReply(String name) {
    return '$name answered';
  }

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get doNotEmail => 'Do not email';

  @override
  String get nameTaken => 'Another one has this name. Pick a different one.';

  @override
  String mailUnsentTo(String name) {
    return 'To $name';
  }

  @override
  String get automations => 'Automations';

  @override
  String get automationsLine => 'What runs by itself, and what it did';

  @override
  String get autoFollowUps => 'Follow-ups';

  @override
  String get autoActivity => 'Activity';

  @override
  String get autoLevel => 'How much runs by itself';

  @override
  String get levelManual => 'Manual';

  @override
  String get levelAssisted => 'Assisted';

  @override
  String get levelAutopilot => 'Autopilot';

  @override
  String get levelManualText => 'Nothing starts by itself.';

  @override
  String get levelAssistedText =>
      'It does the small things, such as tasks, tags and notices. Before it writes to anyone, it asks you.';

  @override
  String get levelAutopilotText =>
      'As Assisted, and follow-ups you approved once start without asking. When you change their words, it asks again.';

  @override
  String get autoHours => 'Sending hours and pause';

  @override
  String get autoPaused => 'Everything is paused';

  @override
  String get autoPausedText =>
      'Nothing starts and no automatic email goes out until you carry on.';

  @override
  String get autoCarryOn => 'Carry on';

  @override
  String get autoReady => 'Ready to use';

  @override
  String get autoTellHot => 'Tell me when a lead is hot';

  @override
  String get autoTellHotText =>
      'A notification as soon as a lead scores 80 or more.';

  @override
  String get autoQuiet => 'Remind me when a lead goes quiet';

  @override
  String get autoQuietText =>
      'A task when nobody answered your last message for 5 days.';

  @override
  String get autoFollow => 'Follow up after a proposal';

  @override
  String get autoFollowText =>
      'When a lead moves to \"Proposal sent\", it prepares the follow-up emails. Not for leads from a marketplace.';

  @override
  String get autoDismiss => 'Dismiss new leads that score below';

  @override
  String get autoDismissText =>
      'You find them under Dismissed, and Activity has an Undo.';

  @override
  String get autoDismissOff => 'Off: I look at every lead';

  @override
  String get autoOwn => 'Your own';

  @override
  String get autoOwnNone =>
      'None yet. Build one from \"When this happens\" and \"Do that\".';

  @override
  String get autoNew => 'New automation';

  @override
  String get autoEdit => 'Edit automation';

  @override
  String get autoBack => 'Back to automations';

  @override
  String get autoGone => 'This automation was deleted.';

  @override
  String get autoOffWord => 'Off';

  @override
  String get autoFailing => 'Switched off: it failed five times';

  @override
  String autoLastRun(String when) {
    return 'Last ran $when';
  }

  @override
  String get autoWhen => 'When this happens';

  @override
  String get autoOnlyIf => 'Only if';

  @override
  String get autoThen => 'Do that';

  @override
  String get autoAlways => 'Every time. Add a condition to narrow it down.';

  @override
  String get autoAddCondition => 'Add a condition';

  @override
  String get startLeadCaptured => 'A new lead arrives';

  @override
  String get startBandReached => 'A lead becomes';

  @override
  String get startStageChanged => 'A lead moves to';

  @override
  String get startNoReply => 'Nobody answered my last message';

  @override
  String get startReplied => 'Someone replies';

  @override
  String get startTaskOverdue => 'A task is overdue';

  @override
  String get startEvent => 'Event';

  @override
  String get startBand => 'Score band';

  @override
  String get startStage => 'Stage';

  @override
  String get startDays => 'After how many days';

  @override
  String get startDaysBad => 'Write a number from 1 to 90.';

  @override
  String get condField => 'What to check';

  @override
  String get condDirect => 'Where the lead comes from';

  @override
  String get condDirectYes => 'Direct, not a marketplace';

  @override
  String get condDirectNo => 'A marketplace';

  @override
  String get condClient => 'Who the client is';

  @override
  String get condClientNew => 'Someone new';

  @override
  String get condClientReturning => 'A client I worked with';

  @override
  String get condBand => 'Score band';

  @override
  String get condStage => 'Stage';

  @override
  String get condTag => 'Tag';

  @override
  String get condTagHelp =>
      'Separate several tags with commas. One of them is enough.';

  @override
  String get condEmpty => 'Choose at least one value for each condition.';

  @override
  String get doWait => 'Wait';

  @override
  String get doTask => 'Add a task';

  @override
  String get doNotify => 'Notify me';

  @override
  String get doTag => 'Add a tag';

  @override
  String get doStage => 'Move the lead';

  @override
  String get doSequence => 'Start follow-ups';

  @override
  String get doOnlyIf => 'Go on only if the lead is still in';

  @override
  String get doNotifyText => 'What it says';

  @override
  String get doTagName => 'Tag';

  @override
  String get doSequenceWhich => 'Which follow-ups';

  @override
  String get doSequenceNone =>
      'You have no follow-ups for leads that are switched on.';

  @override
  String get doSequenceHelp =>
      'It asks you first. On Autopilot it starts by itself after you approved it once.';

  @override
  String get autoNoSteps => 'Add at least one step.';

  @override
  String get autoNotFinished => 'Fill in every step first.';

  @override
  String get autoOn => 'Switched on';

  @override
  String get autoDelete => 'Delete this automation';

  @override
  String autoDeleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get autoDeleteText => 'It stops at once. What it already did stays.';

  @override
  String autoDeleted(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get doneForYou => 'Done for you';

  @override
  String get doneNone =>
      'Nothing yet. What the app does by itself is listed here.';

  @override
  String get comingUp => 'Coming up';

  @override
  String get comingNone => 'Nothing is planned.';

  @override
  String comingEmail(String title, String name) {
    return '\"$title\" goes to $name';
  }

  @override
  String comingStep(String title, String name) {
    return 'Next step of \"$title\" for $name';
  }

  @override
  String get comingStop => 'Stop this email';

  @override
  String doneEmail(String title, String name) {
    return 'Sent \"$title\" to $name';
  }

  @override
  String doneTask(String title) {
    return 'Added the task \"$title\"';
  }

  @override
  String doneTagged(String title, String tag) {
    return 'Tagged \"$title\" with $tag';
  }

  @override
  String doneMoved(String title, String stage) {
    return 'Moved \"$title\" to $stage';
  }

  @override
  String doneDismissed(String title) {
    return 'Dismissed \"$title\"';
  }

  @override
  String doneAsked(String title, String name) {
    return 'Asked you to start \"$title\" for $name';
  }

  @override
  String doneStarted(String title, String name) {
    return 'Started \"$title\" for $name';
  }

  @override
  String doneStopped(String title, String name) {
    return 'Stopped \"$title\" for $name';
  }

  @override
  String doneFinished(String title, String name) {
    return 'Finished \"$title\" for $name';
  }

  @override
  String doneFailed(String title) {
    return '\"$title\" could not finish';
  }

  @override
  String doneBy(String name, String when) {
    return '$name · $when';
  }

  @override
  String get undone => 'Taken back';

  @override
  String get undoTooLate => 'This changed since, so it can\'t be taken back.';

  @override
  String get notifications => 'Notifications';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications, $count unread',
      one: 'Notifications, 1 unread',
    );
    return '$_temp0';
  }

  @override
  String get noticesNone => 'Nothing new';

  @override
  String get noticesNoneText =>
      'Replies, hot leads and questions from your automations show here.';

  @override
  String get noticesRead => 'Mark all as read';

  @override
  String noticeReplied(String name) {
    return '$name replied';
  }

  @override
  String noticeApproval(String title) {
    return '\"$title\" waits for your yes';
  }

  @override
  String noticeBounced(String name) {
    return 'An email to $name did not arrive';
  }

  @override
  String noticeAutomation(String name) {
    return 'The automation \"$name\" failed five times and is off';
  }

  @override
  String get noticeUnread => 'New';

  @override
  String get noticeKinds => 'What to tell me';

  @override
  String get kindWords => 'Notices from automations';

  @override
  String get kindReplied => 'Replies';

  @override
  String get kindApproval => 'Something waits for my yes';

  @override
  String get kindBounced => 'Emails that did not arrive';

  @override
  String get kindAutomation => 'Automations that stopped working';

  @override
  String get moreClients => 'People and companies you work for';

  @override
  String get moreSettings => 'Profile, scoring, email and account';

  @override
  String questionStart(String title, String name) {
    return 'Start \"$title\" for $name?';
  }

  @override
  String get questionNo => 'Don\'t start';

  @override
  String navApprovals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Today, $count approvals waiting',
      one: 'Today, 1 approval waiting',
    );
    return '$_temp0';
  }

  @override
  String get changeAutomation => 'A change to an automation';

  @override
  String get changeApproval => 'An answer to a question';

  @override
  String get changeNotice => 'A notification you read';

  @override
  String get autoRules => 'Rules';

  @override
  String get calendar => 'Calendar';

  @override
  String get moreCalendar => 'Bookings, tasks and follow-ups by day';

  @override
  String get viewAgenda => 'Agenda';

  @override
  String get viewWeek => 'Week';

  @override
  String get viewMonth => 'Month';

  @override
  String get earlier => 'Earlier';

  @override
  String get laterPeriod => 'Next';

  @override
  String timesIn(String zone) {
    return 'Times in $zone';
  }

  @override
  String get kindTask => 'Task';

  @override
  String get kindFollowUp => 'Follow-up';

  @override
  String get kindEmail => 'Scheduled email';

  @override
  String get kindBooking => 'Booking';

  @override
  String get kindBusy => 'Busy';

  @override
  String kindShown(String kind) {
    return '$kind, shown';
  }

  @override
  String kindHidden(String kind) {
    return '$kind, hidden';
  }

  @override
  String get blockTime => 'Block time';

  @override
  String get addTaskHere => 'Add task here';

  @override
  String get blockThis => 'Block this time';

  @override
  String get nothingToday => 'Nothing planned today.';

  @override
  String get nothingDay => 'Nothing on this day.';

  @override
  String get calendarEmpty => 'Nothing coming up';

  @override
  String get calendarEmptyText =>
      'Tasks, follow-ups and bookings with a date show here.';

  @override
  String get calendarHidden => 'Nothing matches these filters';

  @override
  String get showEverything => 'Show everything';

  @override
  String get calendarError => 'The calendar could not be loaded';

  @override
  String get calendarOffline => 'Offline. Showing what is on this device.';

  @override
  String get allDay => 'All day';

  @override
  String moreItems(int n) {
    return '$n more';
  }

  @override
  String itemsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String timeFor(String time, String name) {
    return '$time for $name';
  }

  @override
  String timeRange(String from, String until) {
    return '$from to $until';
  }

  @override
  String itemSpoken(String kind, String title, String when) {
    return '$kind, $title, $when';
  }

  @override
  String get itemDone => 'Done';

  @override
  String get itemPast => 'Past';

  @override
  String get busyStarts => 'Starts';

  @override
  String get busyEnds => 'Ends';

  @override
  String get busyFrom => 'First day';

  @override
  String get busyUntil => 'Last day';

  @override
  String get busyLabel => 'Private label';

  @override
  String get busyLabelHelp => 'Only you see this. Others see \"Busy\".';

  @override
  String get busyOrder => 'The end must be after the start.';

  @override
  String get busyPast => 'This time is already over.';

  @override
  String get busyLong => 'A busy time is at most 31 days long.';

  @override
  String busyMeets(String title) {
    return 'You have a booking in this time: $title. The booking stays.';
  }

  @override
  String get busyRemoved => 'Busy time removed';

  @override
  String get busyEdit => 'Change busy time';

  @override
  String get busyRemove => 'Remove';

  @override
  String get busyOffline =>
      'You are offline. Blocking time needs a connection, so that nobody books it in the meantime.';

  @override
  String get changeBusy => 'Busy time';

  @override
  String get bookingGone => 'This booking does not exist or was deleted';

  @override
  String bookingYour(String when) {
    return '$when your time';
  }

  @override
  String bookingTheirs(String when, String name, String zone) {
    return '$when for $name ($zone)';
  }

  @override
  String get bookingAnswers => 'Answers';

  @override
  String get bookingHistory => 'History';

  @override
  String get placeVideo => 'Video call';

  @override
  String get placePhone => 'Phone call';

  @override
  String get placePerson => 'In person';

  @override
  String get placeLater => 'I will send the details';

  @override
  String get bookingConfirmed => 'Confirmed';

  @override
  String bookingCancelledBy(String name, String day) {
    return 'Cancelled by $name on $day';
  }

  @override
  String bookingNotTheirs(String day, String email) {
    return 'Cancelled on $day: the owner of $email says they did not book it';
  }

  @override
  String bookingReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get howLink => 'Confirmed by the visitor\'s email link';

  @override
  String get howKnown => 'The visitor had written to you before';

  @override
  String howScreen(String email) {
    return 'Confirmed on screen only: no email was sent to $email';
  }

  @override
  String bookedOn(String day) {
    return 'Booked on $day';
  }

  @override
  String movedOn(String from, String to) {
    return 'Moved from $from to $to';
  }

  @override
  String get moveBooking => 'Move to another time';

  @override
  String moveTell(String name) {
    return 'Tell $name about the new time?';
  }

  @override
  String moveTellText(String when) {
    return '$when. They get an email with the new time.';
  }

  @override
  String moveNoMail(String when, String name) {
    return '$when. Emails are not switched on here, so $name gets no message. Tell them yourself.';
  }

  @override
  String get moveSend => 'Move and send';

  @override
  String get moveOnly => 'Move';

  @override
  String get bookingMoved => 'Booking moved';

  @override
  String get bookingTaken => 'That time was just taken. Pick another.';

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get cancelAsk => 'Cancel this booking?';

  @override
  String cancelTell(String name) {
    return '$name gets an email saying it is cancelled.';
  }

  @override
  String cancelNoMail(String name) {
    return 'Emails are not switched on here, so $name gets no message. Tell them yourself.';
  }

  @override
  String get cancelReason => 'Reason (optional)';

  @override
  String get keepBooking => 'Keep it';

  @override
  String get bookingCancelled => 'Booking cancelled';

  @override
  String get bookingOffline =>
      'You are offline. Moving or cancelling needs a connection.';

  @override
  String get calendarFile => 'Download calendar file';

  @override
  String get noFreeTimes => 'No times are free in these two weeks.';

  @override
  String get pickTime => 'Pick a time';

  @override
  String get laterDays => 'Later days';

  @override
  String get earlierDays => 'Earlier days';

  @override
  String get openLeadOf => 'Open lead';

  @override
  String get openClientOf => 'Open client';

  @override
  String get bookingSettings => 'Booking page';

  @override
  String get bookingIntroTitle => 'Let clients book a call with you';

  @override
  String get bookingIntroText =>
      'They pick a time that suits you both, and it arrives in Tapish as a lead with a task.';

  @override
  String get bookingStart => 'Set up my booking page';

  @override
  String get firstType => 'Intro call';

  @override
  String get bookingOffline2 =>
      'You are offline. The booking page needs a connection.';

  @override
  String get bookingNoSite =>
      'This is a sample. Its page has no address on the internet, so nobody can book.';

  @override
  String get bookingNoMail =>
      'Emails are not switched on for this server. Visitors see the details on the screen only, and unknown people do not have to confirm by email.';

  @override
  String bookingScreenOnly(String day) {
    return 'Until $day your page confirms bookings on screen only. People who have not written to you before get no email, because two or more booking emails were reported or not delivered in 7 days.';
  }

  @override
  String get pageOn => 'The page is on';

  @override
  String get pageBefore => 'Before the page can go on:';

  @override
  String get needType => 'One meeting type must be on';

  @override
  String get needHours => 'Your hours need at least one time';

  @override
  String get needEmails => 'Look once at the emails your visitors get';

  @override
  String get copyLink => 'Copy link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get openPage => 'Open page';

  @override
  String get pageDetails => 'Page details';

  @override
  String get pageName => 'Address name';

  @override
  String pageNameHelp(String address) {
    return 'Your page is at $address';
  }

  @override
  String get pageNameBad =>
      'Use 3 to 40 letters, digits or hyphens. The first is a letter.';

  @override
  String get pageNameTaken => 'That name is taken. Try another.';

  @override
  String get pageIntro => 'Intro';

  @override
  String get pagePrivacy => 'Link to your privacy policy';

  @override
  String get httpsBad => 'Type a web address that starts with https://.';

  @override
  String get pageCutoff => 'Visitors can change or cancel until';

  @override
  String hoursBefore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hours before',
      one: '1 hour before',
      zero: 'the start',
    );
    return '$_temp0';
  }

  @override
  String get meetingTypes => 'Meeting types';

  @override
  String typeLine(int n, String place) {
    return '$n minutes, $place';
  }

  @override
  String get typeOff => 'Off';

  @override
  String get addType => 'Add meeting type';

  @override
  String get typePlan => 'The Free plan has one meeting type.';

  @override
  String get hoursTitle => 'Hours and days off';

  @override
  String get hoursNone => 'You have no hours set, so nobody can book.';

  @override
  String daysOffCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days off coming up',
      one: '1 day off coming up',
      zero: 'No days off coming up',
    );
    return '$_temp0';
  }

  @override
  String get seeEmails => 'See the emails your visitors get';

  @override
  String get seeEmailsText =>
      'A person who has not written to you before confirms by email first. Until they do, the time is held for 30 minutes and nothing reaches your calendar.';

  @override
  String get mailConfirm => 'Confirm your booking';

  @override
  String get mailConfirmText =>
      'Please confirm this meeting. The time is held for you for 30 minutes. If you do nothing, it is given up and you get no more email about it.';

  @override
  String get mailBooked => 'Booked';

  @override
  String get mailBookedText =>
      'Your meeting is booked. With the time, the place, your note, a calendar file and a link to change or cancel.';

  @override
  String get mailMoved => 'New time';

  @override
  String get mailMovedText =>
      'Your meeting has a new time. With the new and the earlier time, a calendar file and a link to change or cancel.';

  @override
  String get mailReminder => 'Reminder';

  @override
  String get mailReminderText =>
      'A reminder of your meeting. With the time, the place and a link to change or cancel.';

  @override
  String get mailAlways =>
      'Every one also has your business name and postal address, and a link for people who did not book.';

  @override
  String get typeName => 'Name';

  @override
  String get typeNameMissing => 'Give the meeting type a name.';

  @override
  String get typeAbout => 'Description';

  @override
  String get typeLength => 'Length';

  @override
  String minutesLong(int n) {
    return '$n minutes';
  }

  @override
  String get typeBeforeGap => 'Gap before';

  @override
  String get typeAfterGap => 'Gap after';

  @override
  String get typeNotice => 'Notice needed';

  @override
  String hoursLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hours',
      one: '1 hour',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String daysLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get typeAhead => 'How far ahead';

  @override
  String get typeMost => 'Most per day';

  @override
  String get typeEvery => 'Times start every';

  @override
  String get typeNever =>
      'With these two settings no times can be offered. Shorten the notice or look further ahead.';

  @override
  String get typeWhere => 'Where';

  @override
  String get typeVideo => 'Link to your video call';

  @override
  String get typeAddress => 'Address';

  @override
  String get typeAddressMissing => 'Type the address.';

  @override
  String get typePhoneHelp => 'The visitor is asked for a phone number.';

  @override
  String get typeQuestions => 'Questions';

  @override
  String get typeQuestionsText =>
      'Name, email and \"What do you need?\" are always asked.';

  @override
  String get addQuestion => 'Add question';

  @override
  String get question => 'Question';

  @override
  String get questionKind => 'Kind of answer';

  @override
  String get kindShort => 'Short answer';

  @override
  String get kindLong => 'Long answer';

  @override
  String get kindChoice => 'One from a list';

  @override
  String get kindPhone => 'Phone number';

  @override
  String get questionOptions => 'Choices, one on each line';

  @override
  String get questionRequired => 'Must be answered';

  @override
  String get questionMissing =>
      'Each question needs its words, and a list needs 2 to 20 choices.';

  @override
  String removeQuestion(int n) {
    return 'Remove question $n';
  }

  @override
  String get typeRemind => 'Reminder to the visitor';

  @override
  String get remindDay => '24 hours before';

  @override
  String get remindHour => '1 hour before';

  @override
  String get remindNone => 'None';

  @override
  String get typeNote => 'Extra note in the confirmation';

  @override
  String get typeOn => 'This meeting type can be booked';

  @override
  String get deleteType => 'Delete meeting type';

  @override
  String get deleteTypeAsk => 'Delete this meeting type?';

  @override
  String deleteTypeText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n bookings stay in your calendar.',
      one: '1 booking stays in your calendar.',
      zero: 'Nobody has booked it for a time to come.',
    );
    return '$_temp0';
  }

  @override
  String get typeGone => 'This meeting type does not exist or was deleted';

  @override
  String get backToBooking => 'Back to the booking page settings';

  @override
  String hoursIn(String zone) {
    return 'These hours are in $zone. Bookings already made keep their times.';
  }

  @override
  String get hoursZone => 'Time zone of your hours';

  @override
  String addHours(String day) {
    return 'Add a time on $day';
  }

  @override
  String removeHours(String from, String until, String day) {
    return 'Remove $from to $until on $day';
  }

  @override
  String get copyHours => 'Copy Monday to the weekdays';

  @override
  String get hoursOverlap => 'These times overlap. Change one of them.';

  @override
  String dayFrom(String day) {
    return '$day, from';
  }

  @override
  String dayUntil(String day) {
    return '$day, until';
  }

  @override
  String get daysOff => 'Days off';

  @override
  String get addDaysOff => 'Add days off';

  @override
  String dayOffRemove(String day) {
    return 'Remove $day';
  }

  @override
  String get dayOffRemoved => 'Day off removed';

  @override
  String dayOffBookings(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'You have $n bookings on these days. They stay unless you cancel them.',
      one: 'You have 1 booking on these days. It stays unless you cancel it.',
    );
    return '$_temp0';
  }

  @override
  String get visitorsSee => 'What visitors see';

  @override
  String get visitorsSeeText =>
      'Free times in the next 14 days, on your own clock.';

  @override
  String get startBooked => 'A meeting is booked';

  @override
  String get kindBooked => 'Someone books, moves or cancels a meeting';

  @override
  String get originBooking => 'Booked';

  @override
  String get mailOffSubject => 'Cancelled';

  @override
  String get mailOffText =>
      'This meeting is cancelled. With the reason, if there is one, and a link to book another time.';

  @override
  String get taskMeetingOff => 'Cancelled: booking';

  @override
  String get moreBooking => 'Let people book a call with you';

  @override
  String clockRuns(String name) {
    return 'The clock runs: $name';
  }

  @override
  String get stopClock => 'Stop the clock';

  @override
  String get startClock => 'Start the clock';

  @override
  String get workWord => 'Work';

  @override
  String sinceTime(String time) {
    return 'since $time';
  }

  @override
  String get notBillable => 'not for an invoice';

  @override
  String onInvoice(String number) {
    return 'on $number';
  }

  @override
  String get hoursWrong => 'Write hours and minutes like 1:30, or 1.5.';

  @override
  String get timeLocked => 'This time is on an invoice';

  @override
  String get timeLockedText =>
      'Time that is on an invoice can\'t be changed. Delete the draft invoice, or cancel the sent one, and the time is free again.';

  @override
  String get addTimeEntry => 'Add time';

  @override
  String get changeTimeEntry => 'Change time';

  @override
  String get takeOff => 'Remove';

  @override
  String get timeRemoved => 'Time removed.';

  @override
  String get projectWord => 'Project';

  @override
  String get noProject => 'No project';

  @override
  String get workDone => 'What you did';

  @override
  String get dayWord => 'Day';

  @override
  String get startedAtLabel => 'Started at';

  @override
  String get hoursLabel => 'Hours';

  @override
  String get hoursHelp => 'For example 1:30 or 1.5';

  @override
  String get billableLabel => 'Put it on an invoice';

  @override
  String get projectGone => 'This project is not here any more.';

  @override
  String get projectNoName => 'Give the project a name.';

  @override
  String get priceWrong => 'Write an amount like 1200 or 1200.50.';

  @override
  String get endsTooEarly => 'The end is before the start.';

  @override
  String get newProject => 'New project';

  @override
  String get projectNameLabel => 'Name of the project';

  @override
  String get noClientChoice => 'No client';

  @override
  String get projectStatus => 'State';

  @override
  String get projectStarts => 'Starts on';

  @override
  String get projectEnds => 'Should be done by';

  @override
  String projectBudget(String currency) {
    return 'Budget in $currency';
  }

  @override
  String pricePerHour(String currency) {
    return 'Price per hour in $currency';
  }

  @override
  String get projectHourlyHelp => 'Used when you put time on an invoice.';

  @override
  String get projectShared => 'Show the milestones to the client';

  @override
  String get milestoneNoName => 'Give the milestone a name.';

  @override
  String get addMilestone => 'Add a milestone';

  @override
  String get changeMilestone => 'Change milestone';

  @override
  String get itemName => 'What it is';

  @override
  String priceIn(String currency) {
    return 'Price in $currency';
  }

  @override
  String get paperDraft => 'Draft';

  @override
  String get projectsPlace => 'Projects';

  @override
  String get workingOn => 'What are you working on?';

  @override
  String get notOnInvoice => 'Not on an invoice yet';

  @override
  String hoursOf(String time) {
    return '$time h';
  }

  @override
  String get timeNone => 'No time yet.';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get timePlace => 'Time';

  @override
  String get projectActive => 'Active';

  @override
  String get projectOnHold => 'On hold';

  @override
  String get projectDone => 'Done';

  @override
  String get projectCancelled => 'Cancelled';

  @override
  String get projectsNone => 'No projects yet';

  @override
  String get projectsNoneText =>
      'A project is made by itself when a contract is signed. You can also start one here.';

  @override
  String showOver(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Show $n that are over',
      one: 'Show 1 that is over',
    );
    return '$_temp0';
  }

  @override
  String endsOnDay(String day) {
    return 'due $day';
  }

  @override
  String projectLate(String day) {
    return 'Was due $day';
  }

  @override
  String get projectClosed => 'Project closed.';

  @override
  String get changeProjectTitle => 'Change project';

  @override
  String startedOnDay(String day) {
    return 'started $day';
  }

  @override
  String get budgetWord => 'Budget';

  @override
  String get invoicedWord => 'Invoiced';

  @override
  String get paperPaid => 'Paid';

  @override
  String newPaperOf(String kind) {
    return 'New $kind';
  }

  @override
  String get closeProject => 'Close project';

  @override
  String get milestonesTitle => 'Milestones';

  @override
  String get milestonesNone =>
      'No milestones yet. They are parts of the work with their own price or date.';

  @override
  String hoursWorked(String time) {
    return '$time h worked';
  }

  @override
  String hoursOpen(String time) {
    return '$time h not on an invoice yet';
  }

  @override
  String get documentsPlace => 'Documents';

  @override
  String doneOnDay(String day) {
    return 'done $day';
  }

  @override
  String dueOn(String day) {
    return 'due $day';
  }

  @override
  String get invoiceThis => 'Make an invoice';

  @override
  String doneDocumentMade(String title) {
    return 'Prepared a draft: $title';
  }

  @override
  String doneDocumentSent(String title, String name) {
    return 'Sent $title to $name';
  }

  @override
  String get kindPaid => 'An invoice is paid';

  @override
  String get moreDocuments => 'Proposals and contracts, with signing';

  @override
  String get moreProjects => 'Work in progress, milestones and time';

  @override
  String get moneyPlace => 'Money';

  @override
  String get paperSettings => 'Documents and invoices';

  @override
  String get paperSettingsLine =>
      'Payment details, numbers, taxes and reminders';

  @override
  String changePaper(String title) {
    return 'Document: $title';
  }

  @override
  String changeProject(String title) {
    return 'Project: $title';
  }

  @override
  String changeSchedule(String title) {
    return 'Recurring invoice: $title';
  }

  @override
  String get changePayment => 'A payment';

  @override
  String get changeTime => 'Worked time';

  @override
  String questionPaper(String kind, String name) {
    return 'Check and send the $kind: $name';
  }

  @override
  String get latePapers => 'Unpaid and overdue';

  @override
  String mailProposalSubject(String title) {
    return 'Proposal: $title';
  }

  @override
  String mailProposalBody(String first, String link, String me) {
    return 'Hi $first,\n\nThank you for telling me about your project. The proposal is here:\n$link\n\nYou can accept it on that page or ask me a question there.\n\nBest regards,\n$me';
  }

  @override
  String mailContractSubject(String title) {
    return 'Contract: $title';
  }

  @override
  String mailContractBody(String first, String link, String me) {
    return 'Hi $first,\n\nHere is the contract for our work:\n$link\n\nPlease read it and sign it on that page. You get a signed copy when both of us have signed.\n\nBest regards,\n$me';
  }

  @override
  String get sendOffline =>
      'This needs a connection. Try again when you are online.';

  @override
  String paperGoing(String number, String email) {
    return '$number is on its way to $email.';
  }

  @override
  String paperLinkReady(String number) {
    return '$number is ready. Copy its link and share it.';
  }

  @override
  String get invoiceMailStopped =>
      'The email was stopped. The invoice keeps its number, so send it again or cancel it.';

  @override
  String get notReadyTitle => 'Not ready to send';

  @override
  String sendPaperTitle(String kind) {
    return 'Send the $kind';
  }

  @override
  String sendPaperText(String name, String amount) {
    return 'To $name, for $amount.';
  }

  @override
  String get makeLink => 'Make the link';

  @override
  String get byEmail => 'By email';

  @override
  String get byLink => 'Only a link';

  @override
  String get byLinkText =>
      'Nothing is emailed. You get a link to share where you talk with the client.';

  @override
  String get signCodeNote =>
      'The client signs with a code that is sent to this address.';

  @override
  String get paperWordsHelp =>
      'The words in double braces are filled in when it is sent. Keep the link.';

  @override
  String get signNow => 'Sign it now with my name';

  @override
  String get signatureLabel => 'Your full name, as your signature';

  @override
  String get remindLabel => 'Remind the client by itself until it is paid';

  @override
  String signTitle(String number) {
    return 'Sign $number';
  }

  @override
  String get signText =>
      'The client has signed. Your signature completes the contract, and both of you get a copy.';

  @override
  String get signIt => 'Sign';

  @override
  String get schedulesNone => 'No recurring invoices yet';

  @override
  String get schedulesNoneText =>
      'For work that is billed again and again, such as a monthly retainer. The invoice is made on its day.';

  @override
  String get newSchedule => 'New recurring invoice';

  @override
  String get scheduleStopped => 'Stopped';

  @override
  String nextOn(String day) {
    return 'next $day';
  }

  @override
  String get scheduleOff => 'off';

  @override
  String get sentByItself => 'sent by itself';

  @override
  String get madeAsDraft => 'made as a draft';

  @override
  String get paperGone => 'This is not here any more.';

  @override
  String get sendNoClient => 'Choose a client first.';

  @override
  String get scheduleNoName => 'Give it a name.';

  @override
  String get sendNoItems => 'Add at least one line.';

  @override
  String get scheduleNoEmail => 'Choose who gets it by email.';

  @override
  String get sendNoPay =>
      'Say how the client can pay: add payment details in the settings, or choose that none are shown.';

  @override
  String get deleteScheduleTitle => 'Delete this recurring invoice?';

  @override
  String get deleteScheduleText => 'Invoices it already made stay.';

  @override
  String get deleteSchedule => 'Delete';

  @override
  String get scheduleStoppedText =>
      'It reached its last day. Set a later one to go on.';

  @override
  String get scheduleDemo =>
      'In the demo nothing is made on its day. With an account it is.';

  @override
  String get checkThese => 'Please check';

  @override
  String get scheduleName => 'Title on the invoice';

  @override
  String get howOften => 'How often';

  @override
  String get nextInvoiceOn => 'Next invoice on';

  @override
  String thenOn(String day) {
    return 'The one after that: $day';
  }

  @override
  String get lastDay => 'Last day (optional)';

  @override
  String get payWithin => 'Payment';

  @override
  String get payAtOnce => 'Due at once';

  @override
  String get whatHappens => 'On the day';

  @override
  String get autoDraft => 'Make a draft that I check and send';

  @override
  String get autoSend => 'Send it by itself';

  @override
  String get autoSendText =>
      'The same lines, texts and payment details go out each time, without asking you again.';

  @override
  String get scheduleIsOn => 'Turned on';

  @override
  String get makeCopy => 'Make a copy';

  @override
  String get takeBack => 'Take back to change';

  @override
  String get makeVoid => 'Cancel it';

  @override
  String get linkTurnOff => 'Turn the link off';

  @override
  String get linkTurnOn => 'Turn the link on';

  @override
  String get linkMakeNew => 'New link';

  @override
  String get deleteDraft => 'Delete draft';

  @override
  String get copyMade => 'A copy was made.';

  @override
  String get takeBackTitle => 'Take it back?';

  @override
  String get takeBackText =>
      'The client can\'t open it until you send it again.';

  @override
  String makeVoidTitle(String number) {
    return 'Cancel $number?';
  }

  @override
  String get makeVoidText =>
      'It keeps its number and the client sees that it is cancelled. This can\'t be undone.';

  @override
  String get linkNewTitle => 'Make a new link?';

  @override
  String get linkNewText => 'The old link stops working at once.';

  @override
  String get draftDeleted => 'Draft deleted.';

  @override
  String stillOpen(String amount) {
    return '$amount still open';
  }

  @override
  String yourTurnTitle(String name) {
    return '$name has signed. Now it is your turn.';
  }

  @override
  String get yourTurnText => 'The contract is complete when you sign too.';

  @override
  String get linkIsOff => 'The link is off. The client can\'t open this now.';

  @override
  String get contractDone =>
      'Both have signed. The signed copy has the record of who signed and when.';

  @override
  String get recordPayment => 'Record a payment';

  @override
  String get downloadPdf => 'Save as PDF';

  @override
  String get playedAccept =>
      'Accepted. A contract draft and an invoice were prepared for you.';

  @override
  String get belongsTogether => 'Belongs together';

  @override
  String get paymentsTitle => 'Payments';

  @override
  String get payKindPayment => 'Payment';

  @override
  String get payKindRefund => 'Refund';

  @override
  String get payKindWriteOff => 'Written off';

  @override
  String removePayment(String amount) {
    return 'Remove $amount';
  }

  @override
  String get paymentRemoved => 'Payment removed.';

  @override
  String get previewWord => 'What the client sees';

  @override
  String get playTitle => 'Try it: be the client';

  @override
  String get playText =>
      'In the demo nobody else answers, so you can do what your client would do on their page.';

  @override
  String get playOpen => 'Open it';

  @override
  String get playAccept => 'Accept';

  @override
  String get playSign => 'Sign';

  @override
  String get playPaid => 'Say it is paid';

  @override
  String get playAsk => 'Ask a question';

  @override
  String get playDecline => 'Decline';

  @override
  String get paperFrom => 'From';

  @override
  String get paperBillTo => 'Bill to';

  @override
  String get paperFor => 'For';

  @override
  String paperIssued(String day) {
    return 'Issued $day';
  }

  @override
  String validUntil(String day) {
    return 'Valid until $day';
  }

  @override
  String signBy(String day) {
    return 'Sign by $day';
  }

  @override
  String paperReference(String text) {
    return 'Reference: $text';
  }

  @override
  String get scopeTitle => 'Scope';

  @override
  String get priceTitle => 'Price';

  @override
  String lessCut(String amount) {
    return 'less $amount';
  }

  @override
  String get optionalWord => 'optional';

  @override
  String get subtotalWord => 'Subtotal';

  @override
  String get discountWord => 'Discount';

  @override
  String get totalWord => 'Total';

  @override
  String depositPaid(String number) {
    return 'Paid with $number';
  }

  @override
  String get amountDue => 'To pay';

  @override
  String get depositAtStart => 'To pay at the start';

  @override
  String get howToPay => 'How to pay';

  @override
  String get termsTitle => 'Terms';

  @override
  String get sendAlready => 'It was sent already.';

  @override
  String get clientsNone => 'No clients yet. Add one first.';

  @override
  String leadAsClient(String name, String title) {
    return '$name ($title)';
  }

  @override
  String get invoiceTitleLabel => 'Title (optional)';

  @override
  String get docTitleLabel => 'Title';

  @override
  String get validLabel => 'Valid until';

  @override
  String get signByLabel => 'Sign by';

  @override
  String get clausesNote => 'These texts are a start, not legal advice';

  @override
  String get clausesNoteText =>
      'Tapish did not have them checked for your country. Ask a lawyer before you rely on them.';

  @override
  String addTime(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add $n pieces of work',
      one: 'Add 1 piece of work',
    );
    return '$_temp0';
  }

  @override
  String takeOffDeposit(String number) {
    return 'Take off what was paid with $number';
  }

  @override
  String keepDeposit(String number) {
    return 'Don\'t take off $number';
  }

  @override
  String changePaperOf(String name) {
    return 'Change the $name';
  }

  @override
  String get addTimeTitle => 'Put time on the invoice';

  @override
  String get addTimeText =>
      'One line is made for each kind of work. Time is locked once the invoice is sent.';

  @override
  String get addItems => 'Add';

  @override
  String get percentWrong => 'Write a percentage up to 100.';

  @override
  String get cutNone => 'None';

  @override
  String get cutPercent => 'Percent';

  @override
  String get cutAmount => 'Amount';

  @override
  String get percentLabel => 'Percent';

  @override
  String amountIn(String currency) {
    return 'Amount in $currency';
  }

  @override
  String get clausesTitle => 'Contract parts';

  @override
  String get partsTitle => 'Text';

  @override
  String get itemsTitle => 'Lines';

  @override
  String get itemsEmpty => 'No lines yet.';

  @override
  String get itemsEmptyDoc =>
      'No price yet. Without lines the document shows none.';

  @override
  String get taxesTitle => 'Taxes';

  @override
  String get taxWithheld => 'withheld by the client';

  @override
  String get addTax => 'Add a tax';

  @override
  String get reverseCharge => 'Reverse charge: the client pays the tax';

  @override
  String get nextTitle => 'After the client accepts';

  @override
  String get nextContract => 'Prepare a contract';

  @override
  String get nextInvoice => 'Prepare an invoice';

  @override
  String get nextNothing => 'Do nothing';

  @override
  String get payMissing =>
      'No payment details for this currency yet. Add them in the settings under Documents and invoices.';

  @override
  String get payNone => 'Show no payment details';

  @override
  String get referenceLabel => 'Client\'s reference (optional)';

  @override
  String get referenceHelp => 'For example a purchase order number';

  @override
  String againWords(String month, String year, String last, String next) {
    return 'You can write $month, $year, $last and $next in titles, lines and notes. They are filled in each time.';
  }

  @override
  String get depositsTaken => 'Taken off';

  @override
  String get sendBelowZero => 'More is taken off than there is to pay.';

  @override
  String partTitle(int n) {
    return 'Heading of part $n';
  }

  @override
  String movePartUp(int n) {
    return 'Move part $n up';
  }

  @override
  String removePart(int n) {
    return 'Remove part $n';
  }

  @override
  String get partText => 'Text';

  @override
  String get addPart => 'Add a part';

  @override
  String get sendNoItemName => 'A line has no name.';

  @override
  String get quantityWrong => 'Write a number like 2 or 1.5.';

  @override
  String get changeItem => 'Change line';

  @override
  String get itemDetails => 'Details (optional)';

  @override
  String get byQuantity => 'Number of units';

  @override
  String get byHours => 'Hours';

  @override
  String get quantityLabel => 'How many';

  @override
  String get unitLabel => 'Unit (optional)';

  @override
  String get unitHelp => 'For example page or day';

  @override
  String get itemTaxable => 'Taxes apply';

  @override
  String get itemOptional => 'The client can choose it';

  @override
  String get taxNameEmpty => 'Give the tax a name.';

  @override
  String get changeTax => 'Change tax';

  @override
  String get taxName => 'Name of the tax';

  @override
  String get taxNameHelp => 'For example VAT or GST';

  @override
  String get taxWithheldLabel =>
      'The client keeps it back and pays it to their tax office';

  @override
  String get taxNote =>
      'Tapish adds the taxes you enter. It does not decide which ones apply to you.';

  @override
  String get backToPaperSettings => 'Documents and invoices';

  @override
  String get paperSettingsOffline =>
      'You are offline. These settings can be changed when you are back online.';

  @override
  String numberBetween(String least, String most) {
    return 'Write a number from $least to $most.';
  }

  @override
  String get payDetails => 'Where clients pay';

  @override
  String get payDetailsText =>
      'Your bank account or a payment page. An invoice shows the first one in its currency.';

  @override
  String get addPay => 'Add payment details';

  @override
  String get yourDetails => 'You on documents';

  @override
  String get yourDetailsText =>
      'Stands at the top of proposals, contracts and invoices.';

  @override
  String get legalName => 'Legal name';

  @override
  String get taxIdName => 'Name of your tax number';

  @override
  String get taxIdNameHelp => 'For example VAT ID, NTN or EIN';

  @override
  String get invoicesTab => 'Invoices';

  @override
  String get prefixLabel => 'Before the number';

  @override
  String prefixHelp(String number) {
    return 'For example $number';
  }

  @override
  String get prefixWrong => 'Use letters, digits, / _ and - only.';

  @override
  String get firstNumber => 'First number';

  @override
  String get firstNumberHelp =>
      'Counts until your first invoice is sent. After that each gets the next number.';

  @override
  String get daysToPay => 'Days to pay';

  @override
  String get reverseNoteLabel => 'Sentence for a reverse charge';

  @override
  String get remindTitle => 'Emails about invoices';

  @override
  String get remindText =>
      'Reminders go out by themselves on these days, counted from the day an invoice is due, until it is paid.';

  @override
  String daysBefore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String get onTheDay => 'On the day';

  @override
  String daysAfter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days after',
      one: '1 day after',
    );
    return '$_temp0';
  }

  @override
  String get invoiceMailSubject => 'Subject with an invoice';

  @override
  String get invoiceMailBody => 'Email with an invoice';

  @override
  String get remindMailSubject => 'Subject of a reminder';

  @override
  String get remindMailBody => 'Email of a reminder';

  @override
  String get needsLink => 'Keep the link to the invoice in the text.';

  @override
  String get validDaysLabel => 'Days a proposal is valid';

  @override
  String get clausesRow => 'What a new contract starts with';

  @override
  String get roundLabel => 'Round time on invoices';

  @override
  String get roundNone => 'To the minute';

  @override
  String roundUp(int n) {
    return 'Up to $n minutes';
  }

  @override
  String get clausesReset => 'Use the texts of Tapish again';

  @override
  String get payNameEmpty => 'Give it a name.';

  @override
  String get payLinesWrong =>
      'Write each line as name: value, at most 12 lines.';

  @override
  String get payLinesEmpty => 'Write at least one line, or a link.';

  @override
  String get payLinkWrong => 'The link must begin with https://';

  @override
  String get changePay => 'Change payment details';

  @override
  String get payName => 'Name';

  @override
  String get payNameHelp => 'For example Bank transfer';

  @override
  String get payLines => 'Details';

  @override
  String get payLinesHelp => 'One on each line, like IBAN: DE00 1234';

  @override
  String get payLinkHelp =>
      'A page where the client can pay, for example from Wise or PayPal';

  @override
  String get refundTooMuch => 'You can\'t give back more than was paid.';

  @override
  String get writeOffTooMuch => 'That is more than is still open.';

  @override
  String get paymentSaved => 'Payment saved.';

  @override
  String get recordPaymentText =>
      'Tapish does not see your account. Record what you received.';

  @override
  String get paymentKind => 'Kind';

  @override
  String get paymentDay => 'Day';

  @override
  String get schedulesTab => 'Recurring';

  @override
  String get proposalsTab => 'Proposals';

  @override
  String get contractsTab => 'Contracts';

  @override
  String papersNone(String kind) {
    return 'No $kind yet';
  }

  @override
  String get proposalsNoneText =>
      'A proposal has your text and your price. The client reads and accepts it on a page.';

  @override
  String get contractsNoneText =>
      'A contract is prepared by itself when a proposal is accepted. Both sides sign it online.';

  @override
  String get invoicesNoneText =>
      'Send an invoice, see when it is opened, and let reminders run until it is paid.';

  @override
  String get figureOpen => 'Open';

  @override
  String figurePaid(String year) {
    return 'Paid in $year';
  }

  @override
  String get searchPapers => 'Search';

  @override
  String get showDrafts => 'Drafts';

  @override
  String get showOpen => 'Open';

  @override
  String get showPaid => 'Paid';

  @override
  String get papersNoMatch => 'Nothing matches.';

  @override
  String get papersNoneHere => 'None yet.';

  @override
  String get proposalWord => 'proposal';

  @override
  String get contractWord => 'contract';

  @override
  String get invoiceWord => 'invoice';

  @override
  String get paperSent => 'Sent';

  @override
  String get paperViewed => 'Opened';

  @override
  String get paperAccepted => 'Accepted';

  @override
  String get paperDeclined => 'Declined';

  @override
  String get paperExpired => 'Expired';

  @override
  String get paperYourTurn => 'Your signature';

  @override
  String get paperSigned => 'Signed';

  @override
  String get paperPartial => 'Paid in part';

  @override
  String get paperVoid => 'Cancelled';

  @override
  String get everyWeek => 'Every week';

  @override
  String get everyTwoWeeks => 'Every two weeks';

  @override
  String get everyMonth => 'Every month';

  @override
  String get everyQuarter => 'Every three months';

  @override
  String get everyYear => 'Every year';

  @override
  String paperDraftOf(String kind) {
    return 'Draft $kind';
  }

  @override
  String dueAfter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'due $n days after sending',
      one: 'due 1 day after sending',
      zero: 'due at once',
    );
    return '$_temp0';
  }

  @override
  String paidOnDay(String day) {
    return 'paid $day';
  }

  @override
  String get sendGone => 'It is not here any more.';

  @override
  String get sendMarketplace =>
      'This client came from a marketplace. Its rules want offers, contracts and payments to stay there.';

  @override
  String get sendNoTitle => 'Give it a title.';

  @override
  String get sendNoText => 'Write at least one part of the text.';

  @override
  String get sendFillIn =>
      'There is still text in [square brackets] to fill in.';

  @override
  String get sendDateOver => 'The date is over. Choose a later one.';

  @override
  String get sendPlan =>
      'Your trial is over. You can still read and export everything.';

  @override
  String get sendSignature => 'Type your full name to sign.';

  @override
  String get sendNoSite =>
      'This app was built without the address of the client pages.';

  @override
  String get sendTotal =>
      'The amount changed in the meantime. Check it once more.';

  @override
  String get sendState =>
      'That is not possible any more. It changed in the meantime.';

  @override
  String get eventLinkMade => 'Link made';

  @override
  String eventSent(String email) {
    return 'Sent to $email';
  }

  @override
  String get eventOpened => 'Opened by the client';

  @override
  String eventAccepted(String name) {
    return 'Accepted by $name';
  }

  @override
  String eventDeclined(String name) {
    return 'Declined by $name';
  }

  @override
  String eventAsked(String name, String text) {
    return '$name asks: $text';
  }

  @override
  String get eventCodeSent => 'A code to sign was sent';

  @override
  String get eventCodeRight => 'The code was entered';

  @override
  String eventSigned(String name) {
    return 'Signed by $name';
  }

  @override
  String eventSignedByUs(String name) {
    return 'Signed by $name (you)';
  }

  @override
  String get eventComplete => 'Contract complete';

  @override
  String get eventWithdrawn => 'Taken back';

  @override
  String get eventVoided => 'Cancelled';

  @override
  String get eventExpired => 'Expired';

  @override
  String get eventOverdue => 'Overdue';

  @override
  String get eventReminded => 'Reminder sent';

  @override
  String eventSaysPaid(String name) {
    return '$name says it is paid';
  }

  @override
  String eventPaid(String amount) {
    return '$amount received';
  }

  @override
  String get eventPaidAll => 'Paid';

  @override
  String get eventLinkOff => 'Link turned off';

  @override
  String get eventLinkOn => 'Link turned on';

  @override
  String get eventLinkReset => 'New link made';

  @override
  String get portalTitle => 'Client page';

  @override
  String get portalText =>
      'One link where the client finds everything you sent, with projects and what is still open.';

  @override
  String get portalIsOff => 'The page is off.';

  @override
  String get portalNotOpened => 'The page is on. It was not opened yet.';

  @override
  String portalOpened(String day) {
    return 'The page is on. Last opened $day.';
  }

  @override
  String get portalLook => 'Show the link';

  @override
  String get portalOn => 'Turn the page on';

  @override
  String get portalOff => 'Turn off';

  @override
  String get typedHelp => 'Typing your name here signs the contract.';

  @override
  String get addLine => 'Add a line';

  @override
  String get moveLineUp => 'Move up';

  @override
  String get payLinkLabel => 'Payment link (optional)';

  @override
  String get checkAndSend => 'Check and send';

  @override
  String get contractTitle => 'Contract';

  @override
  String get invoiceTitle => 'Invoice';

  @override
  String dueDay(String day) {
    return 'Due $day';
  }

  @override
  String get startProposalAccepted => 'A proposal is accepted';

  @override
  String get startContractSigned => 'A contract is signed by both';

  @override
  String get startInvoiceSent => 'An invoice is sent';

  @override
  String get startInvoicePaid => 'An invoice is paid in full';

  @override
  String get startInvoiceOverdue => 'An invoice is overdue';

  @override
  String get billing => 'Plan and billing';

  @override
  String get planFree => 'Free';

  @override
  String get planPro => 'Pro';

  @override
  String get planTeam => 'Team';

  @override
  String get planTrialName => 'Pro trial';

  @override
  String planTrial(int n, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days left.',
      one: '1 day left.',
    );
    return '$_temp0 It ends on $date. Then this workspace moves to Free by itself. There is no card on file and nothing will be charged.';
  }

  @override
  String planTrialToday(String time) {
    return 'It ends today at $time. Then this workspace moves to Free by itself. There is no card on file and nothing will be charged.';
  }

  @override
  String get planFreeLine => 'No charge.';

  @override
  String planTrialEnded(String date) {
    return 'Your trial ended on $date. You are on Free. Nothing was deleted.';
  }

  @override
  String planPaid(String period, String price, String date) {
    return '$period. $price. Renews on $date.';
  }

  @override
  String planPaidPlain(String period, String date) {
    return '$period. Renews on $date.';
  }

  @override
  String get planNoEnd => 'Active.';

  @override
  String planCancelled(String date) {
    return 'Yours until $date. It will not renew. After that this workspace moves to Free.';
  }

  @override
  String planWaits(String plan, String date) {
    return 'Changes to $plan on $date.';
  }

  @override
  String planKeep(String plan) {
    return 'Keep $plan';
  }

  @override
  String planProblem(String date, String plan) {
    return 'We could not take the payment for your renewal. Update your payment method by $date to keep $plan.';
  }

  @override
  String planGiven(String date) {
    return 'Yours until $date, given by Tapish support. Nothing is charged.';
  }

  @override
  String planByWeb(String seller) {
    return 'Billed by $seller';
  }

  @override
  String get planByWebPlain => 'Billed on the web';

  @override
  String planByStore(String store) {
    return 'Billed through $store';
  }

  @override
  String get storeApple => 'the App Store';

  @override
  String get storeGoogle => 'Google Play';

  @override
  String get planMonthly => 'Monthly';

  @override
  String get planYearly => 'Yearly';

  @override
  String planPriceMonth(String price) {
    return '$price a month';
  }

  @override
  String planPriceYear(String price) {
    return '$price a year';
  }

  @override
  String planPriceStays(String price) {
    return 'Your price stays $price for as long as you stay subscribed. We will not raise it.';
  }

  @override
  String planReminder(String email) {
    return 'We will email $email 7 days before your plan renews.';
  }

  @override
  String get planPausedTitle => 'Paused when your plan changed';

  @override
  String get planPausedKept => 'Nothing was deleted.';

  @override
  String get pausedLevel => 'Autopilot level: now Assisted';

  @override
  String pausedAutomations(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n automations of your own',
      one: '1 automation of your own',
    );
    return '$_temp0';
  }

  @override
  String pausedSchedules(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n recurring invoices',
      one: '1 recurring invoice',
    );
    return '$_temp0';
  }

  @override
  String pausedPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String get planMonth => 'This month';

  @override
  String get meterPapers => 'Proposals, contracts and invoices sent';

  @override
  String get planDrafts => 'AI proposal drafts';

  @override
  String get meterMessages => 'Assistant messages';

  @override
  String get planReadings => 'AI lead readings';

  @override
  String get meterSequences => 'Sequences running';

  @override
  String get meterPeople => 'People';

  @override
  String meterAgain(String date) {
    return 'Monthly counts start again on $date.';
  }

  @override
  String get planIncluded => 'What is included';

  @override
  String get planSee => 'See plans';

  @override
  String get planToYear => 'Switch to yearly';

  @override
  String get planPayMethod => 'Update payment method';

  @override
  String get planHistory => 'Billing history';

  @override
  String get planCancel => 'Cancel plan';

  @override
  String get planResume => 'Resume plan';

  @override
  String planResumed(String date) {
    return 'Your plan will renew on $date.';
  }

  @override
  String planKept(String plan) {
    return 'You keep $plan.';
  }

  @override
  String planManageStore(String store) {
    return 'Manage in $store';
  }

  @override
  String get planRestore => 'Restore purchases';

  @override
  String get planRestored => 'Your purchase is active here.';

  @override
  String get planRestoredNone =>
      'This store account has no plan for this workspace.';

  @override
  String get planOnlyManagers =>
      'Only the owner and admins can change the plan.';

  @override
  String planOtherStore(String store) {
    return 'This plan is billed through $store. Change or cancel it in the Tapish app on your phone, or in the subscription settings of $store.';
  }

  @override
  String get planOtherApp =>
      'This plan was not bought in this app, so it cannot be changed here.';

  @override
  String get planNoPage =>
      'The payment service has no page for this right now.';

  @override
  String get planFailed => 'That did not work. Nothing changed. Try again.';

  @override
  String get planLoadFailed => 'We could not load your plan. Try again.';

  @override
  String get planTestMode => 'Test mode: no real money moves.';

  @override
  String get plansTitle => 'Plans';

  @override
  String plansSave(int n) {
    return 'Save $n%';
  }

  @override
  String get planYours => 'Your plan';

  @override
  String planMonthOfYear(String price) {
    return '$price a month, billed yearly';
  }

  @override
  String get plansOnePrice => 'One price in every country.';

  @override
  String get plansTax =>
      'Taxes such as VAT, GST or sales tax may be added at checkout, depending on your country.';

  @override
  String get plansNoCard => 'No card needed for the trial.';

  @override
  String get plansStays =>
      'Your price stays the same for as long as you stay subscribed.';

  @override
  String get plansCancel =>
      'Cancel in the app at any time. You keep your plan until the end of the period you paid for.';

  @override
  String get plansData => 'Your data is always yours to export, on every plan.';

  @override
  String plansChoose(String plan) {
    return 'Choose $plan';
  }

  @override
  String get plansToFree => 'Move to Free';

  @override
  String get plansNoPrices => 'We could not load prices. Try again.';

  @override
  String get plansOffline =>
      'You are offline. Prices show when you are back online.';

  @override
  String get plansList => 'List prices in US dollars';

  @override
  String get plansFreeLevel =>
      'On Free, Tapish prepares the work and you send it with one tap.';

  @override
  String get rowPeople => 'People';

  @override
  String get rowPeopleFive => 'Up to 5';

  @override
  String get rowLeads => 'Leads, pipeline, clients and scoring';

  @override
  String get rowUnlimited => 'Unlimited';

  @override
  String get rowSent => 'Proposals, contracts and invoices sent per month';

  @override
  String get rowSentFree => '3 in total';

  @override
  String get rowDrafts => 'AI proposal drafts per month';

  @override
  String get rowMessages => 'Assistant messages per month';

  @override
  String get rowReadings => 'AI readings of leads per month';

  @override
  String rowShared(String n) {
    return '$n, shared';
  }

  @override
  String get rowSequences => 'Follow-up sequences running';

  @override
  String get rowLevel => 'Automation level';

  @override
  String get rowLevelFree => 'Manual or Assisted';

  @override
  String get rowLevelPaid => 'Manual, Assisted or Autopilot';

  @override
  String get rowRules => 'Own automation rules';

  @override
  String get rowSchedules => 'Recurring invoices';

  @override
  String get rowTeam => 'Roles, assignment and team reports';

  @override
  String get rowExport => 'Export and account deletion';

  @override
  String get rowYes => 'Yes';

  @override
  String get rowNo => 'No';

  @override
  String buyTitle(String plan, String period, String workspace) {
    return '$plan, $period, for $workspace';
  }

  @override
  String buyPrice(String price, String date) {
    return '$price. Renews on $date until you cancel.';
  }

  @override
  String buyTrial(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n trial days',
      one: '1 trial day',
    );
    return 'Your paid plan starts today. The $_temp0 you have left are not added.';
  }

  @override
  String buyToday(String amount, String price) {
    return 'Today you pay $amount. This covers the time left in your current period. After that: $price.';
  }

  @override
  String buyLater(String date, String plan) {
    return 'This change starts on $date. Until then you keep $plan. You pay nothing today.';
  }

  @override
  String buyPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0 will be paused when Team ends. Nothing of theirs is deleted.';
  }

  @override
  String buySeller(String seller) {
    return 'You will pay on a page run by our payment partner, $seller. Tapish never sees your card number.';
  }

  @override
  String get buyGo => 'Continue to payment';

  @override
  String get buyChange => 'Change plan';

  @override
  String buyChanged(String plan) {
    return 'You are on $plan.';
  }

  @override
  String buyChangedLater(String plan, String date) {
    return 'You move to $plan on $date.';
  }

  @override
  String get buyHasPlan =>
      'This workspace already has a plan. Nothing was charged.';

  @override
  String get buyFailed =>
      'The payment did not go through. No money was taken. Try again, or use another way to pay.';

  @override
  String get buyWaiting =>
      'Your purchase is waiting for approval. Your plan will change when it is approved.';

  @override
  String get buyOther =>
      'This store account already pays for another workspace. One store account can pay for one workspace.';

  @override
  String returnThanks(String plan) {
    return 'You are on $plan. Thank you.';
  }

  @override
  String get returnPaused =>
      'Some things were paused earlier. Turn them back on when you are ready.';

  @override
  String get returnChecking => 'Checking your payment…';

  @override
  String get returnSlow =>
      'Your payment is still being confirmed. This can take a few minutes. You can keep working. We will tell you here and by email.';

  @override
  String get returnNone => 'No payment was taken.';

  @override
  String get returnDone => 'Done';

  @override
  String leaveTitle(String plan) {
    return 'Cancel $plan?';
  }

  @override
  String leaveKeep(String plan, String date) {
    return 'You keep $plan until $date. You will not be charged again.';
  }

  @override
  String get leaveNow =>
      'Your plan ends now, because the new period has not been paid.';

  @override
  String leaveFree(String date) {
    return 'On $date this workspace moves to Free. Nothing is deleted.';
  }

  @override
  String get leaveWhat => 'What changes on that date';

  @override
  String get leaveLevel =>
      'Autopilot goes back to Assisted. Tapish still prepares everything and you send it with one tap.';

  @override
  String leaveAutomations(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n automations of your own',
      one: '1 automation of your own',
    );
    return '$_temp0 will be paused.';
  }

  @override
  String leaveSchedules(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n recurring invoices',
      one: '1 recurring invoice',
    );
    return '$_temp0 will be paused.';
  }

  @override
  String leavePeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n people',
      one: '1 person',
    );
    return '$_temp0 will be paused. Only the owner will be able to open the workspace.';
  }

  @override
  String get leaveLimits => 'Monthly limits go down to the Free numbers.';

  @override
  String get leaveExport =>
      'You can export everything at any time, on any plan.';

  @override
  String get leaveNoRefund =>
      'Cancelling stops the next payment. It does not refund the time left.';

  @override
  String get leaveStay => 'Keep my plan';

  @override
  String get leaveWhy => 'Why are you leaving? (optional)';

  @override
  String get leavePrice => 'Too expensive';

  @override
  String get leaveRare => 'I do not use it enough';

  @override
  String get leaveMissing => 'Something is missing';

  @override
  String get leaveBroken => 'Something did not work';

  @override
  String get leaveMoving => 'I am moving to another tool';

  @override
  String get leaveWords => 'Anything else? (optional)';

  @override
  String leaveDone(String plan, String date) {
    return 'Your plan is cancelled. You keep $plan until $date.';
  }

  @override
  String get leaveDoneNow => 'Your plan has ended. You are on Free.';

  @override
  String get leaveFailed => 'Your plan was not cancelled. Try again.';

  @override
  String leaveStore(String store) {
    return 'Your plan is billed by $store. The last step happens on the screen of $store.';
  }

  @override
  String leaveGoStore(String store) {
    return 'Continue to $store';
  }

  @override
  String get leaveStill => 'Your plan is still active.';

  @override
  String get historyNone => 'No payments yet.';

  @override
  String get historyDetails => 'Billing details';

  @override
  String get historyReceipt => 'Receipt';

  @override
  String get historyNoReceipt => 'There is no receipt for this payment.';

  @override
  String get historyPaid => 'Paid';

  @override
  String get historyRefunded => 'Refunded';

  @override
  String get historyFailed => 'Failed';

  @override
  String historyFor(String plan, String period) {
    return '$plan, $period';
  }

  @override
  String historyStore(String store) {
    return 'Your receipts are in your account with $store.';
  }

  @override
  String historyStoreOpen(String store) {
    return 'Open $store subscriptions';
  }

  @override
  String get historyOther =>
      'This plan was not bought in this app. Its receipts are sent by email.';

  @override
  String get historyClosed => 'Only the owner and admins can see payments.';

  @override
  String noticeTrialEnds(String date) {
    return 'Your Pro trial ends on $date. Nothing will be charged.';
  }

  @override
  String get noticeTrialOver =>
      'Your trial has ended. You are on Free. Nothing was deleted.';

  @override
  String noticeRenews(String date) {
    return 'Your plan renews on $date.';
  }

  @override
  String noticeProblem(String date) {
    return 'We could not take your payment. Update your payment method by $date.';
  }

  @override
  String noticeBought(String plan) {
    return 'This workspace is now on $plan.';
  }

  @override
  String noticeEnded(String plan) {
    return '$plan has ended. Nothing was deleted.';
  }

  @override
  String get team => 'Team';

  @override
  String teamSeats(String used, String seats) {
    return '$used of $seats seats used.';
  }

  @override
  String get teamPeople => 'People';

  @override
  String get teamYou => 'You';

  @override
  String get teamNewMember => 'New member';

  @override
  String teamOpenLeads(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open leads',
      one: '1 open lead',
    );
    return '$_temp0';
  }

  @override
  String get teamPausedPerson => 'Paused';

  @override
  String get teamWaiting => 'Invitations waiting';

  @override
  String teamInvitationLine(String role, String name, String date) {
    return '$role · Invited by $name · Expires $date';
  }

  @override
  String get teamInvite => 'Invite people';

  @override
  String get teamRoles => 'What each role can do';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleMember => 'Member';

  @override
  String get roleOwnerLine =>
      'Everything, with the plan, the team and deleting the workspace.';

  @override
  String get roleAdminLine =>
      'Everything except deleting the workspace or changing its owner.';

  @override
  String get roleMemberLine =>
      'Leads, clients, documents, projects and approvals. No team, billing or workspace settings.';

  @override
  String get teamPlanTitle => 'Work with your team';

  @override
  String get teamPlanText =>
      'The Team plan has room for 5 people, with roles and leads and tasks that belong to a person.';

  @override
  String get teamJustYou =>
      'It is just you so far. Invite the people you work with.';

  @override
  String get teamFull =>
      'All 5 seats are in use. Remove a person or cancel an invitation to add someone.';

  @override
  String teamPausedText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people are paused',
      one: '1 person is paused',
    );
    return '$_temp0. They cannot open the workspace until it is on Team again. Nothing of theirs was deleted.';
  }

  @override
  String get teamAddresses => 'Email addresses';

  @override
  String get teamAddressesHelp =>
      'One or more, separated by commas or new lines.';

  @override
  String get teamRole => 'Role';

  @override
  String get teamNote => 'Add a note (optional)';

  @override
  String teamSeatsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats left',
      one: '1 seat left',
    );
    return '$_temp0';
  }

  @override
  String get teamMailTitle => 'This is the email they will get';

  @override
  String teamMailSubject(String name, String workspace) {
    return '$name invited you to $workspace on Tapish';
  }

  @override
  String teamMailBody(
    String name,
    String email,
    String workspace,
    String role,
  ) {
    return '$name ($email) invited you to join $workspace on Tapish as $role.';
  }

  @override
  String teamMailNote(String name, String note) {
    return '$name wrote: $note';
  }

  @override
  String teamMailEnd(String name) {
    return 'The invitation works for 7 days. If you do not know $name, ignore this email.';
  }

  @override
  String teamSend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Send $count invitations',
      one: 'Send 1 invitation',
    );
    return '$_temp0';
  }

  @override
  String teamSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations sent.',
      one: 'Invitation sent.',
    );
    return '$_temp0';
  }

  @override
  String teamNotAddress(String email) {
    return '$email does not look like an email address.';
  }

  @override
  String teamIsMember(String email) {
    return '$email is already in this workspace.';
  }

  @override
  String teamIsInvited(String email) {
    return '$email already has an invitation. Send it again from the Team screen.';
  }

  @override
  String get teamIsYours => 'That is your own address.';

  @override
  String teamIsStopped(String email) {
    return '$email has asked not to get invitations. No email was sent.';
  }

  @override
  String teamTooMany(int n) {
    return 'You have $n seats left. Remove some addresses.';
  }

  @override
  String get teamEnoughToday =>
      'This workspace has sent 20 invitations today. You can send more tomorrow.';

  @override
  String get teamFailed => 'This did not work. Try again.';

  @override
  String get teamNoPlan => 'This workspace is not on the Team plan.';

  @override
  String get teamSendAgain => 'Send again';

  @override
  String get teamSentAgain =>
      'Invitation sent again. It works for 7 more days.';

  @override
  String get teamWaitHour => 'An invitation can be sent again once an hour.';

  @override
  String get teamCancelInvitation => 'Cancel invitation';

  @override
  String get teamCancelled => 'Invitation cancelled.';

  @override
  String get teamChangeRole => 'Change role';

  @override
  String teamRoleChanged(String name, String role) {
    return '$name is now $role.';
  }

  @override
  String get teamLowerOwn =>
      'You will lose access to team, billing and workspace settings.';

  @override
  String get teamRemove => 'Remove from workspace';

  @override
  String teamRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String teamRemoveLine(String name) {
    return '$name loses access at once.';
  }

  @override
  String teamRemoveOpen(String leads, String tasks) {
    return 'Open leads: $leads. Open tasks: $tasks. They go to the person you choose.';
  }

  @override
  String get teamRemoveRunning =>
      'Follow-ups they started are paused, so you can check them first.';

  @override
  String get teamHeir => 'Give their open leads and tasks to';

  @override
  String get teamNobody => 'Nobody';

  @override
  String teamRemoved(String name) {
    return '$name was removed.';
  }

  @override
  String get teamRemoveGo => 'Remove';

  @override
  String get teamLeave => 'Leave workspace';

  @override
  String teamLeaveTitle(String workspace) {
    return 'Leave $workspace?';
  }

  @override
  String teamLeaveText(String name) {
    return 'Your open leads and tasks go to $name. You lose access at once.';
  }

  @override
  String teamLeft(String workspace) {
    return 'You left $workspace.';
  }

  @override
  String get teamTransfer => 'Transfer ownership';

  @override
  String get teamTransferText =>
      'The new owner will control the plan, the team and the deletion of this workspace. You will become an Admin. The plan stays with the workspace.';

  @override
  String get teamNewOwner => 'New owner';

  @override
  String get teamAskOwner => 'Ask to take over';

  @override
  String get teamOwnerAsked => 'They have 7 days to answer.';

  @override
  String teamOwnerWaits(String name) {
    return 'Waiting for $name to accept ownership.';
  }

  @override
  String get teamOwnerCancel => 'Cancel the transfer';

  @override
  String teamOwnerYou(String name) {
    return '$name wants to make you the owner of this workspace.';
  }

  @override
  String get teamOwnerYouText =>
      'You would control the plan, the team and the deletion of the workspace.';

  @override
  String get teamAccept => 'Accept';

  @override
  String get teamDecline => 'Decline';

  @override
  String get teamOwnerNow => 'You are now the owner.';

  @override
  String get teamOwnsEnough => 'A person can own 3 workspaces at most.';

  @override
  String get teamInviteAdminWhy => 'make someone an Admin';

  @override
  String get teamTransferWhy => 'give this workspace to someone else';

  @override
  String get managersOnly => 'Only the owner and Admins can open this.';

  @override
  String get invitationTitle => 'You are invited';

  @override
  String invitationText(String name, String workspace, String role) {
    return '$name invited you to join $workspace on Tapish as $role.';
  }

  @override
  String get invitationCreate => 'Create an account to join';

  @override
  String get invitationHave => 'I already have an account';

  @override
  String invitationJoin(String workspace) {
    return 'Join $workspace';
  }

  @override
  String invitationOther(String email, String mine) {
    return 'This invitation was sent to $email. You are signed in as $mine.';
  }

  @override
  String invitationOtherAsk(String name, String mine) {
    return 'Or ask $name to invite $mine.';
  }

  @override
  String get invitationSwitch => 'Sign out and use the invited address';

  @override
  String get invitationDeclined => 'Invitation declined.';

  @override
  String invitationEnded(String name) {
    return 'This invitation has expired. Ask $name to send a new one.';
  }

  @override
  String get invitationCancelled => 'This invitation was cancelled.';

  @override
  String get invitationUsed => 'This invitation was already used.';

  @override
  String get invitationGone => 'This workspace is no longer available.';

  @override
  String invitationClosed(String name) {
    return 'This workspace cannot add people right now. Ask $name.';
  }

  @override
  String get invitationBroken =>
      'This invitation link is not valid. Check that you copied the whole link.';

  @override
  String get invitationOffline =>
      'You are offline. Connect and open the link again.';

  @override
  String get invitationOpen => 'Open Tapish';

  @override
  String get invitationStopTitle => 'Stop invitations';

  @override
  String get invitationStopOne =>
      'You will get no more invitations from this workspace.';

  @override
  String get invitationStopAll =>
      'You will get no more invitations from any workspace on Tapish.';

  @override
  String get invitationStopGo => 'Stop invitations';

  @override
  String get invitationStopped => 'Done. You will get no more of these emails.';

  @override
  String get workspaces => 'Workspaces';

  @override
  String workspacesOpen(String name) {
    return 'Switch workspace. $name';
  }

  @override
  String workspaceLine(String role, String plan) {
    return '$role · $plan';
  }

  @override
  String workspaceOwnerLine(String role, String plan, String name) {
    return '$role · $plan · Owner: $name';
  }

  @override
  String get workspaceNow => 'Open now';

  @override
  String workspaceUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String get workspacePaused => 'Paused';

  @override
  String workspacePausedText(String workspace, String name) {
    return '$workspace is on a plan for one person. Ask $name to move it to the Team plan.';
  }

  @override
  String workspaceSwitched(String workspace) {
    return 'Switched to $workspace.';
  }

  @override
  String workspaceLost(String workspace) {
    return 'You no longer have access to $workspace.';
  }

  @override
  String get workspaceNew => 'Create a workspace';

  @override
  String get workspaceNewText =>
      'A workspace is one business. It has its own leads, clients, documents, team and plan. A new one has Pro features free for 21 days.';

  @override
  String get workspaceMake => 'Create workspace';

  @override
  String get workspaceMost =>
      'You own 3 workspaces, which is the most one person can own. Delete one, or pass one to someone else, to create another.';

  @override
  String workspaceInvites(String workspace, String role) {
    return '$workspace invited you as $role';
  }

  @override
  String welcomeTo(String workspace) {
    return 'Welcome to $workspace';
  }

  @override
  String welcomeAdded(String name, String role) {
    return '$name added you as $role.';
  }

  @override
  String get welcomeAdmin =>
      'You can do everything except delete the workspace or change its owner.';

  @override
  String get welcomeMember =>
      'You can work on leads, proposals, projects and invoices, and approve what Tapish prepares.';

  @override
  String get assignTo => 'Assign to';

  @override
  String personGone(String name) {
    return '$name (removed)';
  }

  @override
  String get mineOnly => 'Mine';

  @override
  String get everyone => 'Everyone';

  @override
  String noticeLeadYours(String title) {
    return 'A lead was assigned to you: $title';
  }

  @override
  String noticeTaskYours(String title) {
    return 'A task was assigned to you: $title';
  }

  @override
  String noticeJoined(String name) {
    return '$name joined the workspace';
  }

  @override
  String noticeDeclined(String name) {
    return '$name declined the invitation';
  }

  @override
  String noticeLeft(String name) {
    return '$name left the workspace';
  }

  @override
  String noticeRole(String role) {
    return 'You are now $role';
  }

  @override
  String noticeOwnerAsk(String name) {
    return '$name wants to make you the owner';
  }

  @override
  String noticeOwnerYes(String name) {
    return '$name is now the owner';
  }

  @override
  String noticeOwnerNo(String name) {
    return '$name declined to become the owner';
  }

  @override
  String get noticeKindTeam => 'Changes in the team';

  @override
  String get close => 'Close';

  @override
  String get greetingMorningPlain => 'Good morning.';

  @override
  String get greetingAfternoonPlain => 'Good afternoon.';

  @override
  String get greetingEveningPlain => 'Good evening.';

  @override
  String get analytics => 'Analytics';

  @override
  String get moreAnalytics => 'What your leads, proposals and invoices came to';

  @override
  String get changeCost => 'Cost of finding work';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabTime => 'Time';

  @override
  String get tabAutopilot => 'Done for you';

  @override
  String get tabWeek => 'Your week';

  @override
  String get range7 => 'Last 7 days';

  @override
  String get range30 => 'Last 30 days';

  @override
  String get range90 => 'Last 90 days';

  @override
  String get rangeThisMonth => 'This month';

  @override
  String get rangeLastMonth => 'Last month';

  @override
  String get rangeQuarter => 'This quarter';

  @override
  String get rangeYear => 'This year';

  @override
  String get range12 => 'Last 12 months';

  @override
  String get rangeAll => 'All time';

  @override
  String get rangeCustom => 'Choose dates';

  @override
  String rangeDates(String from, String to) {
    return '$from to $to';
  }

  @override
  String get rangeTitle => 'Period and filters';

  @override
  String get rangeLabel => 'Period';

  @override
  String get rangeFrom => 'From';

  @override
  String get rangeTo => 'To';

  @override
  String get rangeTooLong => 'Choose a period of 5 years or less.';

  @override
  String get rangeReset => 'Reset';

  @override
  String get showResults => 'Show results';

  @override
  String get compareLabel => 'Compare with';

  @override
  String get comparePrevious => 'The period before';

  @override
  String get compareYear => 'The same dates last year';

  @override
  String get compareNone => 'Nothing';

  @override
  String comparedWith(String from, String to) {
    return 'Compared with $from to $to';
  }

  @override
  String get notCompared => 'Not compared';

  @override
  String get allTimeAlone => 'All time is not compared with anything.';

  @override
  String countedIn(String zone) {
    return 'Days are counted in $zone time.';
  }

  @override
  String get filterSource => 'How it came in';

  @override
  String get filterOrigin => 'Origin';

  @override
  String get filterBand => 'Score band';

  @override
  String get filterSkill => 'Skill';

  @override
  String get filterClient => 'Client';

  @override
  String get filterMember => 'Person';

  @override
  String get filterAll => 'All';

  @override
  String filterIs(String label, String value) {
    return '$label: $value';
  }

  @override
  String removeFilter(String name) {
    return 'Remove the filter $name';
  }

  @override
  String get sourceEmail => 'Email';

  @override
  String get sourceForm => 'Web form';

  @override
  String get sourceImport => 'CSV file';

  @override
  String get sourceWebhook => 'Webhook';

  @override
  String get sourceApi => 'API';

  @override
  String get sourceBoard => 'Job board';

  @override
  String get originNone => 'Not set';

  @override
  String get originGeneral => 'General';

  @override
  String get skillNone => 'No matching skill';

  @override
  String percentOf(int n) {
    return '$n%';
  }

  @override
  String get underOne => 'under 1%';

  @override
  String partOf(String part, String whole) {
    return '$part of $whole';
  }

  @override
  String lengthMinutes(int n) {
    return '$n min';
  }

  @override
  String lengthHours(int n) {
    return '$n h';
  }

  @override
  String lengthHoursMinutes(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String lengthDays(String number) {
    return '$number days';
  }

  @override
  String wholeDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String rateTooFew(int n) {
    return 'A rate needs at least 10. So far there are $n.';
  }

  @override
  String averageTooFew(int n) {
    return 'An average needs at least 3. So far there are $n.';
  }

  @override
  String get needsTen => 'Needs 10';

  @override
  String get needsThree => 'Needs 3';

  @override
  String changeUp(String by) {
    return 'up $by';
  }

  @override
  String changeDown(String by) {
    return 'down $by';
  }

  @override
  String get changeSame => 'no change';

  @override
  String changePoints(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String changeFaster(String by) {
    return '$by faster';
  }

  @override
  String changeSlower(String by) {
    return '$by slower';
  }

  @override
  String changeFromZero(String by) {
    return '$by, from 0';
  }

  @override
  String changeWithShare(String by, String share) {
    return '$by ($share)';
  }

  @override
  String get changeNoData => 'No comparison: too little in the earlier period.';

  @override
  String get howCounted => 'How this is counted';

  @override
  String get recordsBehind => 'The records behind it';

  @override
  String recordsMore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'And $n more.',
      one: 'And 1 more.',
    );
    return '$_temp0';
  }

  @override
  String get recordsNone => 'No records in this period.';

  @override
  String get mLeads => 'Leads captured';

  @override
  String get mLeadsText =>
      'Every lead that came in during the period, with those you dismissed or put to sleep.';

  @override
  String get mContacted => 'Contacted';

  @override
  String get mContactedText =>
      'Leads that were moved on from New, or whose client you wrote to.';

  @override
  String get mProposalStep => 'Proposal sent';

  @override
  String get mProposalStepText =>
      'Of these leads, those that reached Proposal sent or a later stage. A won lead counts here too.';

  @override
  String get mWonStep => 'Won';

  @override
  String get mWonStepText => 'Of these leads, those that are won now.';

  @override
  String get mOpen => 'Still open';

  @override
  String get mOpenText =>
      'Of these leads, those that are not won, lost or dismissed.';

  @override
  String get mWon => 'Leads won';

  @override
  String get mWonText =>
      'Leads that were marked as won in the period, whenever they came in. The amount is what they were won for.';

  @override
  String get mLost => 'Leads lost';

  @override
  String get mLostText => 'Leads that were marked as lost in the period.';

  @override
  String get mWinRate => 'Win rate';

  @override
  String get mWinRateText =>
      'Leads won, divided by leads won and lost in the period. Open and dismissed leads are left out.';

  @override
  String get mReplyRate => 'Reply rate';

  @override
  String get mReplyRateText =>
      'Of the leads you first contacted in the period, those that answered. Leads of the last 7 days are left out, because they may still answer.';

  @override
  String get mResponse => 'Time to first contact';

  @override
  String get mResponseText =>
      'The middle value of the time from a lead coming in to your first contact, in clock time. Imported leads are left out, because the import time is not when the lead arrived.';

  @override
  String get mWithinHour => 'Answered within 1 hour';

  @override
  String get mWithinHourText =>
      'Leads you first contacted at most 1 hour after they came in.';

  @override
  String get mWithinDay => 'Answered within 24 hours';

  @override
  String get mWithinDayText =>
      'Leads you first contacted at most 24 hours after they came in.';

  @override
  String get mDeal => 'Average deal';

  @override
  String get mDealText =>
      'The amounts of the leads won in the period, divided by their number, for each currency. It needs at least 3.';

  @override
  String get mCostPerWin => 'Cost per win';

  @override
  String get mCostPerWinText =>
      'What you entered as spent on finding work in the period, divided by the leads won in it. It does not count your time.';

  @override
  String get mSpent => 'Spent on finding work';

  @override
  String get mSpentText => 'The costs you entered for the period.';

  @override
  String get mSent => 'Proposals sent';

  @override
  String get mSentText =>
      'Proposals that went out for the first time in the period. Those you pasted into a marketplace are in the leads report, not here.';

  @override
  String get mViewed => 'Viewed';

  @override
  String get mViewedText =>
      'Of these proposals, those whose link was opened at least once. It may have been opened by someone the client sent it to.';

  @override
  String get mAccepted => 'Accepted';

  @override
  String get mAcceptedText => 'Of these proposals, those the client accepted.';

  @override
  String get mDeclined => 'Declined';

  @override
  String get mDeclinedText => 'Of these proposals, those the client declined.';

  @override
  String get mExpired => 'Expired';

  @override
  String get mExpiredText =>
      'Of these proposals, those whose date passed without an answer.';

  @override
  String get mWaiting => 'Waiting for an answer';

  @override
  String get mWaitingText =>
      'Of these proposals, those that were sent or viewed and not answered.';

  @override
  String get mViewRate => 'View rate';

  @override
  String get mViewRateText =>
      'Proposals viewed, divided by proposals sent in the period.';

  @override
  String get mAcceptRate => 'Acceptance rate';

  @override
  String get mAcceptRateText =>
      'Proposals accepted, divided by proposals sent in the period.';

  @override
  String get mToView => 'Time to first view';

  @override
  String get mToViewText =>
      'The middle value of the time from sending a proposal to its first opening.';

  @override
  String get mToAccept => 'Time to a yes';

  @override
  String get mToAcceptText =>
      'The middle value of the time from sending a proposal to its acceptance.';

  @override
  String get mInvoiced => 'Invoiced';

  @override
  String get mInvoicedText =>
      'The totals of the invoices dated in the period, with tax. Drafts and voided invoices are left out.';

  @override
  String get mPaid => 'Paid';

  @override
  String get mPaidText =>
      'Payments received in the period, less refunds. Amounts you wrote off are left out.';

  @override
  String get mOutstanding => 'Outstanding now';

  @override
  String get mOutstandingText =>
      'What is still to be paid on all sent invoices today, whatever the period.';

  @override
  String get mOverdue => 'Overdue';

  @override
  String get mOverdueText =>
      'What is still to be paid on invoices whose due date has passed.';

  @override
  String get mNotDue => 'Not due yet';

  @override
  String get mNotDueText =>
      'What is still to be paid on invoices whose due date has not passed.';

  @override
  String get mDaysToPay => 'Average days to payment';

  @override
  String get mDaysToPayText =>
      'Days from the date of an invoice to the payment that settled it, on average, for the invoices settled in the period.';

  @override
  String get mPaidLate => 'Paid late';

  @override
  String get mPaidLateText =>
      'Of the invoices settled in the period, those paid after their due date.';

  @override
  String get mUnpaid => 'Still unpaid';

  @override
  String get mUnpaidText =>
      'What is still to be paid today on the invoices of that month.';

  @override
  String get mHours => 'Hours tracked';

  @override
  String get mHoursText =>
      'The time entries of the period. A clock that runs counts up to now.';

  @override
  String get mBillable => 'Billable';

  @override
  String get mBillableText =>
      'The time entries of the period that are marked as billable.';

  @override
  String get mNotBillable => 'Not billable';

  @override
  String get mNotBillableText =>
      'The time entries of the period that are not marked as billable.';

  @override
  String get mHourly => 'Earned per hour';

  @override
  String get mHourlyText =>
      'What was invoiced for a project before tax, divided by all hours tracked on it, billable or not. It uses the whole life of the project, so that work and billing line up.';

  @override
  String get mExpected => 'Expected';

  @override
  String get mExpectedText =>
      'Unpaid invoices, recurring invoices and milestones with a date up to the end of the time you chose. It is a sum of your own records, not a promise that a client pays on time.';

  @override
  String get mDone => 'Done for you';

  @override
  String get mDoneText =>
      'What the app did by itself in the period. Each is listed under Automations, Activity.';

  @override
  String get mUndone => 'Undone';

  @override
  String get mUndoneText =>
      'Automatic actions that a person took back in the period. They still count where they were done.';

  @override
  String get mPrepared => 'Prepared';

  @override
  String get mPreparedText =>
      'Items the app prepared by itself and put up for your yes.';

  @override
  String get mApproved => 'Approved';

  @override
  String get mApprovedText =>
      'Prepared items that somebody approved in the period.';

  @override
  String get mSkipped => 'Skipped';

  @override
  String get mSkippedText =>
      'Prepared items that somebody skipped in the period.';

  @override
  String get mGone => 'No longer needed';

  @override
  String get mGoneText =>
      'Prepared items that ended by themselves, because their reason or their time was over.';

  @override
  String get mWait => 'Typical wait for a yes';

  @override
  String get mWaitText =>
      'The middle value of the time an item waited until somebody approved or skipped it.';

  @override
  String get bestSource => 'Best lead source';

  @override
  String get bestSourceText =>
      'The group with the highest win rate among those with at least 10 won and lost leads in the period.';

  @override
  String bestOrigin(String name, String rate, String part, String whole) {
    return 'By origin: $name, $rate ($part of $whole won)';
  }

  @override
  String bestWay(String name, String rate, String part, String whole) {
    return 'By how it came in: $name, $rate ($part of $whole won)';
  }

  @override
  String bestTooFew(String name, int n) {
    return 'A source needs at least 10 won or lost leads to be named. The closest is $name, with $n.';
  }

  @override
  String get bestNothing =>
      'A source needs at least 10 won or lost leads to be named.';

  @override
  String get bestNoWin => 'No source has a win in this period.';

  @override
  String expectedDays(int n) {
    return 'Expected in the next $n days';
  }

  @override
  String nothingExpected(int n) {
    return 'Nothing expected in the next $n days.';
  }

  @override
  String get nothingExpectedText =>
      'Send an invoice, give a milestone a date or start a recurring invoice, and it shows here.';

  @override
  String get seeForecast => 'See the forecast';

  @override
  String get seeDone => 'See what was done';

  @override
  String get seeLeads => 'See the leads report';

  @override
  String doneInPeriod(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Tapish did $n things by itself in this period.',
      one: 'Tapish did 1 thing by itself in this period.',
      zero: 'Tapish did nothing by itself in this period.',
    );
    return '$_temp0';
  }

  @override
  String waitingForYou(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items wait for your yes.',
      one: '1 item waits for your yes.',
      zero: 'Nothing waits for your yes.',
    );
    return '$_temp0';
  }

  @override
  String oldestWaits(String time) {
    return 'The oldest has waited $time.';
  }

  @override
  String get funnelTitle => 'What became of the leads of this period';

  @override
  String funnelMoved(String part, String whole, String rate) {
    return '$part of $whole moved on ($rate)';
  }

  @override
  String funnelFew(String part, String whole) {
    return '$part of $whole moved on';
  }

  @override
  String funnelOpen(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n of these leads are still open, so these numbers can still rise.',
      one: '1 of these leads is still open, so these numbers can still rise.',
      zero: 'None of these leads is still open.',
    );
    return '$_temp0';
  }

  @override
  String get scoreTitle => 'Is the score helping?';

  @override
  String get scoreHelps => 'Higher scores won more often in this period.';

  @override
  String get scoreDoesNot =>
      'Higher scores did not win more often in this period. You may want to change your scoring rules.';

  @override
  String get scoreFew =>
      'Two bands need at least 10 won or lost leads each before this can be told.';

  @override
  String get scoreThen => 'When I decided';

  @override
  String get scoreNow => 'With the rules of today';

  @override
  String get openRules => 'Open scoring rules';

  @override
  String get groupTitle => 'Results by group';

  @override
  String get groupSource => 'How it came in';

  @override
  String get groupOrigin => 'Origin';

  @override
  String get groupSkill => 'Skill';

  @override
  String get groupBand => 'Score band';

  @override
  String get groupSkillNote =>
      'A lead can count under more than one skill, so the rows can add up to more than all leads.';

  @override
  String get colWon => 'Won';

  @override
  String get colLost => 'Lost';

  @override
  String get colCaptured => 'Captured';

  @override
  String get colHours => 'Hours in the period';

  @override
  String get colAllHours => 'Hours in total';

  @override
  String get colInvoicedAll => 'Invoiced before tax';

  @override
  String get colMonth => 'Month';

  @override
  String colOther(int n) {
    return 'Other ($n)';
  }

  @override
  String get colWeek => 'Dates';

  @override
  String get colAgreed => 'Agreed';

  @override
  String get colInvoices => 'Invoices';

  @override
  String get costNoWin => 'No win yet';

  @override
  String get costNothing => 'Nothing entered';

  @override
  String get costTitle => 'Costs of finding work';

  @override
  String get costEmpty =>
      'Add what you spend to find work, such as bidding credits, job board fees or ads, to see what a win costs.';

  @override
  String get costMixed =>
      'Your costs are in more than one currency, so there is no single cost per win.';

  @override
  String costFewWins(int n) {
    return 'An average needs at least 3 wins. So far there are $n.';
  }

  @override
  String get costNote => 'Only the money you entered counts, not your time.';

  @override
  String get costEdit => 'Add or change costs';

  @override
  String get costAdd => 'Add a cost';

  @override
  String get costChange => 'Change this cost';

  @override
  String get costAmount => 'Amount';

  @override
  String get costDay => 'Date';

  @override
  String get costNoteLabel => 'Note';

  @override
  String get costHint => 'For example: bidding credits, December';

  @override
  String get costFuture => 'Choose today or an earlier date.';

  @override
  String get costRemoved => 'Cost removed';

  @override
  String costOf(String origin, String day) {
    return '$origin · $day';
  }

  @override
  String get moneyEmpty =>
      'Your billing numbers show here once you send an invoice.';

  @override
  String get moneyEmptyOne => 'No invoices yet.';

  @override
  String get overdueByAge => 'Overdue by age';

  @override
  String get late7 => '1 to 7 days';

  @override
  String get late30 => '8 to 30 days';

  @override
  String get late60 => '31 to 60 days';

  @override
  String get lateMore => 'More than 60 days';

  @override
  String get byMonth => 'By month';

  @override
  String get byClient => 'By client';

  @override
  String get byProject => 'By project';

  @override
  String get byWeek => 'By week';

  @override
  String get taxTitle => 'Tax on invoices';

  @override
  String get taxText =>
      'The tax lines of your invoices, added up. Tapish does not work out which tax applies or what you owe.';

  @override
  String taxLine(String label, String rate) {
    return '$label $rate';
  }

  @override
  String get timeEmpty =>
      'Track time on a project to see what you really earn per hour.';

  @override
  String get openTime => 'Open Time';

  @override
  String get rateNoInvoice => 'No invoice yet';

  @override
  String get rateNoHours => 'Needs 1 hour';

  @override
  String get rateMixed => 'More than one currency';

  @override
  String get next30 => 'Next 30 days';

  @override
  String get next60 => 'Next 60 days';

  @override
  String get next90 => 'Next 90 days';

  @override
  String get invoicedOpen => 'Invoiced, not yet paid';

  @override
  String get lateNow => 'Overdue now';

  @override
  String get dueInside => 'Due in this time';

  @override
  String get dueLater => 'Due later, not counted';

  @override
  String get agreedOpen => 'Agreed, not yet invoiced';

  @override
  String get recurringRow => 'Recurring invoices';

  @override
  String get milestonesRow => 'Milestones';

  @override
  String get milestonesNoDate => 'Milestones without a date, not counted';

  @override
  String get estimateNote =>
      'This is an estimate from your own records: unpaid invoices, recurring invoices and milestones. It is not a promise that a client pays on time. Open leads are never part of it.';

  @override
  String get openPipelineForecast => 'Open the pipeline forecast';

  @override
  String get dgSorted => 'Sorted: leads moved, tagged or dismissed';

  @override
  String get dgPrepared => 'Prepared: tasks, documents and questions';

  @override
  String get dgSent => 'Sent: emails and documents';

  @override
  String get dgFollowUps => 'Follow-ups started, stopped and finished';

  @override
  String get dgTold => 'Told you about something';

  @override
  String get dgFailed => 'Could not be done';

  @override
  String get sentByTitle => 'What was sent, by automation';

  @override
  String get approvalsTitle => 'What waited for your yes';

  @override
  String get noTimeSaved =>
      'This report counts what happened. It does not estimate time saved, because Tapish cannot know how long a task would have taken you.';

  @override
  String get openActivity => 'Open the activity';

  @override
  String get teamEmpty => 'Invite your team to compare numbers.';

  @override
  String get teamOwnOnly =>
      'You see your own numbers. The owner and admins see everybody.';

  @override
  String get teamGone => 'Someone who left';

  @override
  String get teamPlanLine => 'Reports by person are part of the Team plan.';

  @override
  String weekOf(String from, String to) {
    return 'Week of $from to $to';
  }

  @override
  String get weekLabel => 'Week';

  @override
  String get weekQuiet => 'A quiet week. Nothing new and nothing waiting.';

  @override
  String get weekEarlier => 'This week has not ended yet.';

  @override
  String get exportTitle => 'Export to a CSV file';

  @override
  String get exportWhat => 'What to export';

  @override
  String get exportRecords => 'One row for each record';

  @override
  String exportRows(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rows',
      one: '1 row',
      zero: 'No rows',
    );
    return '$_temp0';
  }

  @override
  String get exportDone => 'The file is ready';

  @override
  String get funnelStepsTable => 'Steps from lead to win';

  @override
  String get numberNone => 'None';

  @override
  String taxKeptBack(String name) {
    return '$name, withheld';
  }

  @override
  String get weekNow => 'As it is now';

  @override
  String get reportsFailed => 'The reports could not be loaded';

  @override
  String get reportsFailedText => 'Your records are safe. Try again.';

  @override
  String get costDelete => 'Delete';

  @override
  String get colWhat => 'What';

  @override
  String get colTimes => 'Times';

  @override
  String get filterMore => 'Add another';

  @override
  String get assistant => 'Assistant';

  @override
  String get changeChat => 'Assistant conversation';

  @override
  String get assistantLine => 'Ask about your work and get changes prepared';

  @override
  String get astAsk => 'Ask the assistant';

  @override
  String astUsed(String records) {
    return 'Used: $records';
  }

  @override
  String astLeads(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n leads',
      one: '1 lead',
    );
    return '$_temp0';
  }

  @override
  String astClients(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n clients',
      one: '1 client',
    );
    return '$_temp0';
  }

  @override
  String astPapers(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n documents',
      one: '1 document',
    );
    return '$_temp0';
  }

  @override
  String astTasks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String astProjects(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n projects',
      one: '1 project',
    );
    return '$_temp0';
  }

  @override
  String astReports(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reports',
      one: '1 report',
    );
    return '$_temp0';
  }

  @override
  String astEntries(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get astReportsName => 'Reports';

  @override
  String get astUsedTitle => 'Records used';

  @override
  String get astDeleted => 'Not here any more';

  @override
  String get astGone => 'This record is not here any more.';

  @override
  String get astLookLeads => 'Looking at your leads…';

  @override
  String get astLookClients => 'Looking at your clients…';

  @override
  String get astLookPapers => 'Checking documents…';

  @override
  String get astLookInvoices => 'Checking invoices…';

  @override
  String get astLookTasks => 'Checking tasks…';

  @override
  String get astLookProjects => 'Checking projects…';

  @override
  String get astLookNumbers => 'Working out the numbers…';

  @override
  String get astLookActivity => 'Looking at what Tapish did…';

  @override
  String get astLookRecord => 'Reading the record…';

  @override
  String get astAskLead => 'Summarise this lead';

  @override
  String get astAskClient => 'Summarise this client';

  @override
  String get astAskPaper => 'Summarise this document';

  @override
  String get astAskProject => 'Summarise this project';

  @override
  String get astAskWhy => 'Why did this happen?';

  @override
  String get astAskFollow => 'What should I follow up today?';

  @override
  String get astAskSources => 'Which sources win most?';

  @override
  String get astAskReminder => 'Draft a reminder for the oldest unpaid invoice';

  @override
  String get astAskHot => 'Which new leads are hot?';

  @override
  String get astAskOwed => 'How much am I owed, and by whom?';

  @override
  String get astAskDone => 'What did Tapish do for me this week?';

  @override
  String get astTimedOut =>
      'That took too long, so I stopped. Nothing was changed.';

  @override
  String get astLost => 'The answer didn’t arrive. Nothing was changed.';

  @override
  String get astRefused =>
      'I can’t help with that one. Nothing was changed, and it didn’t count toward your monthly messages.';

  @override
  String get astCancelled => 'You stopped this one. Nothing was changed.';

  @override
  String get astBusy =>
      'This conversation is busy on another device. Try again in a moment.';

  @override
  String get astTooFast =>
      'That was a lot in a short time. Try again in a minute.';

  @override
  String get astFull =>
      'This conversation is getting long. Start a new one to keep answers accurate.';

  @override
  String get astNoAccess =>
      'Your role in this workspace can’t use the assistant.';

  @override
  String get astShorten => 'Shorten your message to 2,000 characters.';

  @override
  String get astNeedsAi =>
      'The assistant uses AI on our server. Turn on AI help to use it.';

  @override
  String get astUnavailable =>
      'The assistant isn’t available right now. Nothing was changed. Your message is kept.';

  @override
  String astLimitFree(String most, String day) {
    return 'You’ve used all $most assistant messages for this month. They reset on $day. Pro includes 80 a month. Everything else in Tapish keeps working.';
  }

  @override
  String astLimitPro(String most, String day) {
    return 'You’ve used all $most assistant messages for this month. They reset on $day. Team includes 300 a month. Everything else in Tapish keeps working.';
  }

  @override
  String astLimitTeam(String most, String day) {
    return 'Your team has used all $most assistant messages for this month. They reset on $day. Everything else in Tapish keeps working.';
  }

  @override
  String astLimitMember(String most, String day) {
    return 'Your team has used all $most assistant messages for this month. They reset on $day. Ask a workspace owner or admin if you need more.';
  }

  @override
  String get astSeePlans => 'See plans';

  @override
  String get astNew => 'New conversation';

  @override
  String get astAboutWord => 'About';

  @override
  String get astEmpty =>
      'Ask me about your work. I look things up in this workspace and can prepare changes for you to approve.';

  @override
  String get astSampleName => 'Sample assistant';

  @override
  String get astSampleLine =>
      'This assistant works without an AI, from fixed rules, so it understands only a few questions. It asks before it changes or sends anything.';

  @override
  String get astSampleAnswer => 'Sample answer';

  @override
  String get astAnswer => 'Written by AI';

  @override
  String get astMistakes =>
      'The assistant can make mistakes. It asks before it changes or sends anything.';

  @override
  String astLeft(String left, String most) {
    return '$left of $most messages left this month.';
  }

  @override
  String get astOffline =>
      'You’re offline. The assistant needs a connection. You can still read earlier conversations.';

  @override
  String astAboutRecord(String title) {
    return 'About: $title';
  }

  @override
  String astAboutRemove(String title) {
    return 'Don’t ask about $title';
  }

  @override
  String get astMessage => 'Message';

  @override
  String get astHint => 'Ask about your leads, clients or money';

  @override
  String astTooLong(String length, String most) {
    return '$length / $most. Shorten your message.';
  }

  @override
  String get astStop => 'Stop';

  @override
  String get astStopped => 'Stopped before it finished.';

  @override
  String get astCopy => 'Copy';

  @override
  String get astThinking => 'Thinking…';

  @override
  String get astWriting => 'Writing…';

  @override
  String get astChecking =>
      'Connection lost. Checking for the finished answer…';

  @override
  String astSeconds(String what, String seconds) {
    return '$what $seconds s';
  }

  @override
  String get astSlow => 'Still working. This one is taking longer than usual.';

  @override
  String get astSaving => 'Saving…';

  @override
  String get astAbout => 'About the assistant';

  @override
  String get astCanLook => 'What it can look up';

  @override
  String get astCanLookText =>
      'Your leads, clients, documents, invoices, tasks and projects, the numbers in Analytics, and what Tapish did by itself.';

  @override
  String get astCanPrepare => 'What it can prepare';

  @override
  String get astCanPrepareText =>
      'Tasks, notes, a new stage, a snooze, an email or invoice draft, points for a proposal, the start of a sequence, and an automation that starts off. Each one waits until you confirm it.';

  @override
  String get astNever => 'What it never does';

  @override
  String get astNeverText =>
      'It doesn’t send, approve, delete or sign anything. It doesn’t record payments, turn automations on, change settings, plans or people, act on a marketplace, or use the internet.';

  @override
  String get astSent => 'What is sent to the AI provider';

  @override
  String get astSentText =>
      'Your message, earlier messages of the conversation, your profile, and the results of what it looks up. Email addresses, phone numbers and street addresses of your clients are left out. Leads marked “no AI” are never sent.';

  @override
  String get astMonth => 'How much each month';

  @override
  String astMonthText(String most) {
    return 'Your plan includes $most messages a month. Refused and failed answers don’t count.';
  }

  @override
  String get astWrong => 'It can be wrong';

  @override
  String get astWrongText =>
      'Check important facts by opening the records it used.';

  @override
  String get cardTask => 'Create task';

  @override
  String get cardEditTask => 'Edit task';

  @override
  String get cardNote => 'Add note';

  @override
  String cardStage(String stage) {
    return 'Move lead to $stage';
  }

  @override
  String cardSnooze(String day) {
    return 'Snooze lead until $day';
  }

  @override
  String get cardEmail => 'Email draft';

  @override
  String get cardCopy => 'Message to copy';

  @override
  String get cardProposal => 'Points for a proposal';

  @override
  String get cardInvoice => 'Invoice draft';

  @override
  String get cardSequence => 'Start sequence';

  @override
  String get cardAutomation => 'Proposed automation';

  @override
  String get cardTaskDo => 'Create task';

  @override
  String get cardEditTaskDo => 'Change task';

  @override
  String get cardNoteDo => 'Add note';

  @override
  String get cardStageDo => 'Move lead';

  @override
  String get cardSnoozeDo => 'Snooze lead';

  @override
  String get cardEmailDo => 'Open email draft';

  @override
  String get cardCopyDo => 'Copy text';

  @override
  String get cardProposalDo => 'Add and open studio';

  @override
  String get cardInvoiceDo => 'Create draft';

  @override
  String get cardSequenceDo => 'Start sequence…';

  @override
  String get cardAutomationDo => 'Create automation (off)';

  @override
  String get cardEmailDone => 'Opened in email. Not sent yet.';

  @override
  String get cardProposalDone =>
      'Points added. The proposal is written when you ask for it in the studio.';

  @override
  String get cardInvoiceDone => 'Draft created. Not sent.';

  @override
  String get cardSequenceDone =>
      'Opened. It starts when you finish the start screen.';

  @override
  String get cardAutomationDone => 'Automation created. It is off.';

  @override
  String get cardChanged => 'Done.';

  @override
  String get cardNothing => 'nothing';

  @override
  String get cardYes => 'yes';

  @override
  String get cardNo => 'no';

  @override
  String get cardTaskField => 'Task';

  @override
  String get cardDoneField => 'Done';

  @override
  String get cardNoteField => 'Note';

  @override
  String get cardStageField => 'Stage';

  @override
  String get cardBack => 'Comes back on';

  @override
  String get cardSubjectField => 'Subject';

  @override
  String get cardText => 'Text';

  @override
  String get cardPoints => 'Points to make';

  @override
  String cardPointsHelp(int n) {
    return 'One on each line, at most $n.';
  }

  @override
  String cardLine(String qty, String price) {
    return '$qty × $price';
  }

  @override
  String get cardSequenceField => 'Sequence';

  @override
  String get cardOnlyIf => 'Only if';

  @override
  String get cardAlways => 'Always';

  @override
  String get cardThen => 'Then';

  @override
  String cardFromTo(String before, String after) {
    return '$before → $after';
  }

  @override
  String alsoRuns(String name) {
    return 'The automation “$name” runs after this change.';
  }

  @override
  String get alsoEmail =>
      'Nothing is sent now. You will review the email on the normal email screen.';

  @override
  String get alsoCopy =>
      'Paste it on the marketplace yourself. Keep messages and payment there.';

  @override
  String get alsoProposal =>
      'Nothing is written now. You ask for the proposal in the studio, and it counts as one AI draft there.';

  @override
  String get alsoInvoice =>
      'Nothing is sent now. You will review the invoice and send it yourself.';

  @override
  String get alsoSequence =>
      'The first email is not sent until you have reviewed it.';

  @override
  String get alsoAutomation =>
      'This automation starts off. Nothing runs until you turn it on.';

  @override
  String get alsoAutomationSafe =>
      'Marketplace leads are skipped by steps that email the client.';

  @override
  String get cardEdited => 'Edited by you';

  @override
  String cardLinks(String links) {
    return 'Links in this draft:\n$links';
  }

  @override
  String cardLinksOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n links from the text I read were left out.',
      one: '1 link from the text I read was left out.',
    );
    return '$_temp0';
  }

  @override
  String cardReadFrom(String source) {
    return 'Prepared after reading text from $source. Check it.';
  }

  @override
  String get cardFailed => 'That didn’t work. Nothing was changed.';

  @override
  String get cardNotAllowed => 'Only an owner or admin can build automations.';

  @override
  String get cardOffline => 'You’re offline. Confirm when you’re back online.';

  @override
  String get cardEdit => 'Edit';

  @override
  String get cardExpired =>
      'This suggestion is more than a day old. Ask again to get a fresh one.';

  @override
  String get cardCancelled => 'Cancelled. Nothing was changed.';

  @override
  String get cardOutdated =>
      'This changed after I suggested it. Ask again for an up-to-date suggestion.';

  @override
  String get cardEditTitle => 'Edit this suggestion';

  @override
  String get cardBackToIt => 'Back';

  @override
  String get cardUse => 'Use these changes';

  @override
  String get cardMissing => 'Fill this in.';

  @override
  String get cardFuture => 'Pick a date in the future.';

  @override
  String get cardsWaiting => 'Changes proposed by the assistant';

  @override
  String get rateGood => 'Good';

  @override
  String get rateBad => 'Not good';

  @override
  String get rateThanks => 'Thanks.';

  @override
  String get rateTitle => 'What was wrong?';

  @override
  String get rateFacts => 'The facts are wrong';

  @override
  String get rateRecords => 'It used the wrong records';

  @override
  String get rateMisunderstood => 'It didn’t understand me';

  @override
  String get rateLong => 'Too long or hard to follow';

  @override
  String get rateUntrue =>
      'It said something about me or my work that isn’t true';

  @override
  String get rateUnasked => 'It suggested a change I didn’t ask for';

  @override
  String get rateOther => 'Something else';

  @override
  String get rateMore => 'Tell us more (optional)';

  @override
  String get rateShare =>
      'Share this question and answer with Tapish support so a person can look at it';

  @override
  String get rateShareText =>
      'If you leave this off, we only see that the answer was rated down and why. We don’t see the text.';

  @override
  String get chatsTitle => 'Conversations';

  @override
  String get chatsBack => 'Assistant';

  @override
  String get chatsNone => 'No conversations yet. Ask your first question.';

  @override
  String get chatsFind => 'Find a conversation';

  @override
  String get chatsNoMatch => 'No conversation has this in its title.';

  @override
  String get chatsMore => 'Show more';

  @override
  String get chatsClear => 'Clear history';

  @override
  String get chatsClearTitle => 'Delete all your assistant conversations?';

  @override
  String chatsClearText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'This removes $n conversations for you on every device.',
      one: 'This removes 1 conversation for you on every device.',
    );
    return '$_temp0 It can’t be undone. Records the assistant helped you create are not affected.';
  }

  @override
  String get chatsClearAll => 'Delete all';

  @override
  String get chatDeleted => 'Conversation deleted.';

  @override
  String chatLine(String when, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n messages',
      one: '1 message',
    );
    return '$when, $_temp0';
  }

  @override
  String chatRename(String title) {
    return 'Rename $title';
  }

  @override
  String chatDelete(String title) {
    return 'Delete $title';
  }

  @override
  String get chatRenameTitle => 'Rename conversation';

  @override
  String get helpTitle => 'Help';

  @override
  String get helpText =>
      'Write to us. A person at Tapish reads every message and answers here and by email.';

  @override
  String get helpLine => 'Articles, and a message to us';

  @override
  String get helpTopic => 'What is it about?';

  @override
  String get helpProblem => 'Something is not working';

  @override
  String get helpHowTo => 'How to do something';

  @override
  String get helpPlan => 'Plan or payment';

  @override
  String get helpAccount => 'Account or sign-in';

  @override
  String get helpAbuse => 'Abuse or safety';

  @override
  String get helpIdea => 'An idea';

  @override
  String get helpWords => 'Your message';

  @override
  String get helpSend => 'Send message';

  @override
  String get helpAlong =>
      'We answer by email. The app version and the type of device go along.';

  @override
  String helpAlongSignedIn(String email) {
    return 'We answer here and by email to $email. The app version and the type of device go along. We cannot see your records unless you allow it.';
  }

  @override
  String helpSent(String number) {
    return 'We have your message. Its number is $number.';
  }

  @override
  String get helpSentText => 'A person reads it and answers by email.';

  @override
  String get helpTooShort => 'Write at least 10 characters.';

  @override
  String get helpEmpty => 'Write something first.';

  @override
  String get helpAddressWrong => 'This is not an email address.';

  @override
  String get helpTooMany =>
      'That is a lot of messages for one day. Write in an earlier message, or try again tomorrow.';

  @override
  String get helpOffline => 'This needs a connection. Your text is still here.';

  @override
  String get helpFailed => 'This did not work. Try again in a moment.';

  @override
  String get helpMine => 'Your messages';

  @override
  String get helpAnswered => 'Answered';

  @override
  String get helpWaiting => 'Waiting for our answer';

  @override
  String get helpClosed => 'Closed';

  @override
  String get helpGone =>
      'This message is not here. It may belong to another account.';

  @override
  String get helpYou => 'You';

  @override
  String helpFrom(String name) {
    return '$name, Tapish support';
  }

  @override
  String get helpAnswer => 'Your answer';

  @override
  String get helpAnswerSent => 'Sent.';

  @override
  String get accessTitle => 'Support access';

  @override
  String get accessText =>
      'Tapish staff cannot see your leads, clients, documents or messages. If you ask for help, you can let them look for a limited time. They can only read. They can never change, send or sign anything.';

  @override
  String get accessLine => 'Off. Our staff cannot see your records.';

  @override
  String accessUntil(String time) {
    return 'Support can look until $time.';
  }

  @override
  String get accessEnd => 'End access now';

  @override
  String accessAsked(String when) {
    return 'Tapish support asked to look · $when';
  }

  @override
  String get accessNo => 'No thanks';

  @override
  String get accessDay => 'Allow for 24 hours';

  @override
  String get accessThreeDays => 'Allow for 3 days';

  @override
  String get accessWeek => 'Allow for 7 days';

  @override
  String get accessOn => 'Support can look now. You see here what they open.';

  @override
  String get accessOff => 'Support cannot look.';

  @override
  String get accessLooks => 'What support looked at';

  @override
  String get accessNever => 'Support has never looked at this workspace.';

  @override
  String get accessOwnerOnly => 'Only the workspace owner can open this.';

  @override
  String get auditLog => 'Audit log';

  @override
  String get auditText =>
      'Who changed what in this workspace. Nobody can change this list.';

  @override
  String get auditLine => 'See who did what. Part of the Team plan.';

  @override
  String get auditTeamOnly =>
      'The audit log is part of the Team plan. We already keep the last 90 days for you.';

  @override
  String get auditSearch => 'Search by title or number';

  @override
  String get auditPeriod => 'Period';

  @override
  String auditDays(int n) {
    return 'Last $n days';
  }

  @override
  String get auditYear => 'Last 12 months';

  @override
  String get auditSave => 'Save as a spreadsheet (CSV)';

  @override
  String get auditNone => 'Nothing recorded for these filters.';

  @override
  String get auditFailed => 'The audit log didn’t load. It needs a connection.';

  @override
  String get auditMore => 'Show older entries';

  @override
  String get auditNothing => 'nothing';

  @override
  String auditChange(String field, String before, String after) {
    return '$field: from $before to $after';
  }

  @override
  String auditChangeLong(String field) {
    return '$field: changed';
  }

  @override
  String auditNamed(String kind, String title) {
    return '$kind: $title';
  }

  @override
  String auditCreated(String name) {
    return 'Created. $name';
  }

  @override
  String auditChanged(String name) {
    return 'Changed. $name';
  }

  @override
  String auditDeleted(String name) {
    return 'Deleted. $name';
  }

  @override
  String auditRestored(String name) {
    return 'Restored. $name';
  }

  @override
  String auditExported(String name) {
    return 'Exported. $name';
  }

  @override
  String auditSupportLooked(String what) {
    return 'Looked at your records: $what';
  }

  @override
  String auditSupportAsked(String reason) {
    return 'Asked for support access. Reason: $reason';
  }

  @override
  String auditSupportDid(String what, String reason) {
    return '$what. Reason: $reason';
  }

  @override
  String get auditLead => 'Lead';

  @override
  String get auditClient => 'Client';

  @override
  String get auditPaper => 'Document';

  @override
  String get auditProject => 'Project';

  @override
  String get auditPayment => 'Payment';

  @override
  String get auditCost => 'Cost';

  @override
  String get auditSchedule => 'Recurring invoice';

  @override
  String get auditAutomation => 'Automation';

  @override
  String get auditSequence => 'Sequence';

  @override
  String get auditTemplate => 'Template';

  @override
  String get auditWorkspace => 'Workspace';

  @override
  String get auditMember => 'Person';

  @override
  String get auditAutopilot => 'Autopilot';

  @override
  String get auditPaperSettings => 'Document settings';

  @override
  String get auditMailSettings => 'Email settings';

  @override
  String get auditScoring => 'Scoring rules';

  @override
  String get auditApproval => 'Approval';

  @override
  String get auditBlocked => 'Do not contact';

  @override
  String get auditBooking => 'Booking page';

  @override
  String get auditGoal => 'Goal';

  @override
  String get rowAudit => 'Audit log';

  @override
  String supportNoticeAsked(String reason) {
    return 'Tapish support asks to look at this workspace: $reason';
  }

  @override
  String get supportNoticeEnded => 'Support access has ended.';

  @override
  String supportNoticeAnswered(String number) {
    return 'We answered your message $number.';
  }

  @override
  String get suspendedTitle =>
      'This workspace is suspended. You can read, export and delete, but nothing can be changed or sent.';

  @override
  String suspendedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get suspendedHelp => 'Write to us';

  @override
  String get plansPaused =>
      'Plans cannot be bought or changed for the moment. What you have stays as it is.';

  @override
  String planGivenLine(String what, String date) {
    return '$what: set by Tapish support until $date';
  }

  @override
  String get helpAsk => 'Contact us';

  @override
  String accessLookedList(String kind) {
    return 'List: $kind';
  }

  @override
  String get didGivePlan => 'Gave a plan';

  @override
  String get didExtendTrial => 'Made the trial longer';

  @override
  String get didLimit => 'Changed a limit';

  @override
  String get didEndLimit => 'Ended a change of the plan or a limit';

  @override
  String get didPause => 'Paused the sending of emails';

  @override
  String get didResume => 'Ended the pause of sending';

  @override
  String get didSuspend => 'Suspended the workspace';

  @override
  String get didRestore => 'Restored the workspace';

  @override
  String get didFeature => 'Changed a feature for this workspace';

  @override
  String get waysTitle => 'Ways leads arrive';

  @override
  String get waysLine => 'Forms, email, webhooks and spreadsheets';

  @override
  String get waysMenu => 'Let leads come in by themselves';

  @override
  String get waysText =>
      'Set these up once. Every lead lands in your inbox with a score.';

  @override
  String get waysForms => 'Lead forms';

  @override
  String get waysFormsLine => 'A contact form for your website';

  @override
  String formsLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count live forms',
      one: '1 live form',
    );
    return '$_temp0';
  }

  @override
  String get waysMail => 'Email forwarding';

  @override
  String get waysMailLine => 'Send an email on and it becomes a lead';

  @override
  String get waysHook => 'Webhook';

  @override
  String get waysHookLine => 'Another program sends leads to an address';

  @override
  String hookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count endpoints',
      one: '1 endpoint',
    );
    return '$_temp0';
  }

  @override
  String get waysImport => 'Import a spreadsheet';

  @override
  String get waysImportLine => 'Bring in leads from a CSV file';

  @override
  String get waysHeld => 'Held items';

  @override
  String heldCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items to check',
      one: '1 item to check',
      zero: 'Nothing is waiting',
    );
    return '$_temp0';
  }

  @override
  String heldToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count held items to check',
      one: '1 held item to check',
    );
    return '$_temp0';
  }

  @override
  String get waysHandout => 'Who gets new leads';

  @override
  String get waysPromise =>
      'Tapish never signs in to your mailbox or to a marketplace, and never reads their pages.';

  @override
  String get wayBack => 'Back to ways leads arrive';

  @override
  String get wayPlan => 'Your plan does not include this.';

  @override
  String get wayMost => 'You have reached the most you can have.';

  @override
  String get wayOffline =>
      'This needs a connection. Try again when you are online.';

  @override
  String get wayDemo =>
      'This is the demo. Try everything here; nothing can arrive from outside.';

  @override
  String get canBeEmpty => 'You can leave this empty.';

  @override
  String get cannotBeEmpty => 'This cannot be empty.';

  @override
  String copyValue(String name) {
    return 'Copy: $name';
  }

  @override
  String optionalField(String name) {
    return '$name (optional)';
  }

  @override
  String lastAt(String when) {
    return 'Last: $when';
  }

  @override
  String get senderAgain => 'This address is already on the list.';

  @override
  String get askPhone => 'Phone or WhatsApp';

  @override
  String get askWebsite => 'Website';

  @override
  String get askService => 'Service';

  @override
  String get askBudget => 'Budget';

  @override
  String get askTimeline => 'Timeline';

  @override
  String get askMessage => 'Message';

  @override
  String get askShort => 'Short text';

  @override
  String get askLong => 'Long text';

  @override
  String get askChoice => 'One choice';

  @override
  String get askChoices => 'Several choices';

  @override
  String get askNumber => 'Number';

  @override
  String get askDate => 'Date';

  @override
  String get askTick => 'Tick box';

  @override
  String get timelineSoon => 'As soon as possible';

  @override
  String get timelineMonth => 'Within a month';

  @override
  String get timelineLater => 'Later';

  @override
  String get formDraft => 'Draft';

  @override
  String get formLive => 'Live';

  @override
  String get formPaused => 'Paused';

  @override
  String get formsText =>
      'People contact you from your website. Each entry arrives in your inbox as a scored lead.';

  @override
  String get formsNone => 'There is no form yet.';

  @override
  String get formsPlan =>
      'The Free plan includes 1 lead form. Pro and Team include as many as you need.';

  @override
  String get formNew => 'New form';

  @override
  String get formNameNew => 'Contact form';

  @override
  String formHeadingNew(String name) {
    return 'Contact $name';
  }

  @override
  String get formButtonNew => 'Send';

  @override
  String get formThanksNew => 'Thank you';

  @override
  String get formThanksTextNew => 'Your message was sent. We will reply soon.';

  @override
  String formEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries in 30 days',
      one: '1 entry in 30 days',
      zero: 'no entries in 30 days',
    );
    return '$_temp0';
  }

  @override
  String get formLink => 'Public link';

  @override
  String get formOpen => 'Edit form';

  @override
  String get formPause => 'Pause';

  @override
  String get formResume => 'Resume';

  @override
  String get formEdit => 'Edit form';

  @override
  String get formBack => 'Back to lead forms';

  @override
  String get formGone => 'This form is not here any more.';

  @override
  String get formNotSaved => 'Not saved yet';

  @override
  String get formUnpublished => 'Changes that visitors do not see yet';

  @override
  String get formName => 'Form name';

  @override
  String get formFields => 'Questions';

  @override
  String get formFieldsText => 'Name and email are always asked.';

  @override
  String get fieldAdd => 'Add a question';

  @override
  String get fieldsFull => 'A form can have 15 questions.';

  @override
  String get fieldLabel => 'Question';

  @override
  String get fieldHelp => 'Help under the question';

  @override
  String get fieldRequired => 'Must be answered';

  @override
  String get fieldOptions => 'Choices';

  @override
  String get fieldOptionAdd => 'Add a choice';

  @override
  String get fieldRemove => 'Remove this question';

  @override
  String get fieldNoName => 'A question needs words.';

  @override
  String get fieldTwoChoices => 'Add at least two choices.';

  @override
  String editNamed(String name) {
    return 'Edit “$name”';
  }

  @override
  String get rangeAdd => 'Add a range';

  @override
  String rangeHelp(String currency) {
    return 'Amounts in $currency. Leave one empty for “up to” or “or more”.';
  }

  @override
  String get rangeBad =>
      'Check the amounts. The second cannot be below the first.';

  @override
  String rangeUpTo(String amount) {
    return 'Up to $amount';
  }

  @override
  String rangeOrMore(String amount) {
    return '$amount or more';
  }

  @override
  String get formWords => 'Words on the form';

  @override
  String get formHeading => 'Heading';

  @override
  String get formIntro => 'Introduction';

  @override
  String get formButton => 'Send button';

  @override
  String get formNote => 'Your own note';

  @override
  String get formNoteHelp => 'One line under the fixed notice.';

  @override
  String get formPrivacy => 'Link to your privacy policy';

  @override
  String get formNews => 'Tick box for news and offers';

  @override
  String get formNewsHelp =>
      'Write the words people agree to. It is never ticked for them. Leave empty for no box.';

  @override
  String get formAfter => 'After sending';

  @override
  String get formThanksTitle => 'Thank-you heading';

  @override
  String get formThanksText => 'Thank-you text';

  @override
  String get formLinkTo => 'Link of a button after sending';

  @override
  String get formLinkToHelp =>
      'For example your booking page. Leave empty for no button.';

  @override
  String get formLinkLabel => 'Words on that button';

  @override
  String get formShare => 'Share';

  @override
  String get formEmbed => 'Code for your website';

  @override
  String get formEmbedHelp =>
      'Paste the code where the form should appear. Its height adjusts by itself.';

  @override
  String get formEntry => 'When someone sends the form';

  @override
  String formTell(String name) {
    return 'Tell $name';
  }

  @override
  String get formByEmail => 'Also send an email';

  @override
  String get formTags => 'Tags for these leads';

  @override
  String get formTagAdd => 'Add a tag';

  @override
  String get formPreview => 'Preview';

  @override
  String previewOf(String names) {
    return 'Preview of the form. Questions: $names';
  }

  @override
  String formNotice(String name) {
    return 'Your details go to $name. Tapish stores them for $name.';
  }

  @override
  String get formNoticeAi =>
      'They may be read by an AI service to sort this request.';

  @override
  String get formPublish => 'Publish';

  @override
  String get formSaveDraft => 'Save draft';

  @override
  String get formDraftSaved => 'Draft saved';

  @override
  String get formPublished => 'Published. Your form is live.';

  @override
  String get formFix => 'Fix what is marked before publishing.';

  @override
  String get formNeedsBoth => 'A form needs a name and an email question.';

  @override
  String get formFieldBad => 'Check the questions and their choices.';

  @override
  String get formTextBad =>
      'Check the words on the form. One is missing or too long.';

  @override
  String get formDiscard => 'Discard changes';

  @override
  String get formCopy => 'Duplicate';

  @override
  String get formDelete => 'Delete form';

  @override
  String get formDeleted => 'Form deleted. Its leads stay.';

  @override
  String get hookText =>
      'Another program can send leads straight into your inbox.';

  @override
  String get hookPlan => 'Webhooks are included in Pro and Team.';

  @override
  String get hookNone =>
      'No endpoints yet. Create one to send leads from your own site or from another tool.';

  @override
  String get hookNew => 'New endpoint';

  @override
  String get hookMake => 'Create endpoint';

  @override
  String get hookFull =>
      'A workspace can have 5 endpoints. Delete one to add another.';

  @override
  String get hookLabel => 'Name';

  @override
  String get hookLabelHelp => 'For example “Website chat”.';

  @override
  String get hookOnce => 'Copy these now';

  @override
  String get hookOnceText => 'They will not be shown again.';

  @override
  String get hookKept => 'I have copied them';

  @override
  String get hookAddress => 'Address';

  @override
  String get hookToken => 'Token';

  @override
  String get hookSecret => 'Signing secret';

  @override
  String get hookQuiet => 'Nothing received yet';

  @override
  String get hookOn => 'On';

  @override
  String get hookSigned => 'Require a signature';

  @override
  String get hookUnsignTitle => 'Accept requests without a signature?';

  @override
  String get hookUnsignText =>
      'Anyone who learns the token could then send leads.';

  @override
  String get hookUnsign => 'Accept unsigned requests';

  @override
  String get hookUnsignedLine =>
      'Unsigned. Tapish prepares and sends nothing by itself for these leads.';

  @override
  String get hookRenew => 'Create new token and secret';

  @override
  String get hookRenewTitle => 'Create a new token and secret?';

  @override
  String get hookRenewText => 'The old ones stop working at once.';

  @override
  String get hookDelete => 'Delete endpoint';

  @override
  String get hookDeleteTitle => 'Delete this endpoint?';

  @override
  String get hookDeleteText =>
      'Tools that send to it will get an error. Leads already added stay.';

  @override
  String get hookRecent => 'Recent requests';

  @override
  String get hookWhat => 'What to send';

  @override
  String get hookWhatText =>
      'A JSON text with a title or a description. Everything else is optional. This example works in a terminal once TOKEN and SECRET are filled in.';

  @override
  String get hookSignText =>
      'The signature is HMAC-SHA256 of the time, the idempotency key and the body, joined by dots. Take away the X-Tapish-Test line to add a real lead.';

  @override
  String get hookCopyExample => 'Copy example';

  @override
  String get hookTwice => 'Same request as before';

  @override
  String get hookTest => 'Test accepted';

  @override
  String get hookUnsignedRefused => 'Refused: wrong token or signature';

  @override
  String get hookReused => 'Refused: signature already used';

  @override
  String get hookInvalid => 'Refused: a field is not right';

  @override
  String get hookWasOff => 'Refused: endpoint is off';

  @override
  String get hookNoPlan => 'Refused: not in your plan';

  @override
  String get hookLarge => 'Refused: too large';

  @override
  String get hookBadJson => 'Refused: not readable';

  @override
  String get openLead => 'Open lead';

  @override
  String get mailInText =>
      'Each email that arrives at your address becomes a lead and is scored.';

  @override
  String get mailInAddress => 'Your Tapish address';

  @override
  String get mailInOff => 'This server has no address for incoming email yet.';

  @override
  String get mailInOnlyYours => 'Forward only email that was sent to you.';

  @override
  String get mailInRisk =>
      'Marketplace terms do not expressly allow forwarding their alert emails to another tool. If you forward them, the risk is on your account with that marketplace.';

  @override
  String get mailInBySelf => 'Let email arrive by itself';

  @override
  String get boxGmail => 'Gmail';

  @override
  String get boxOutlook => 'Outlook';

  @override
  String get boxOther => 'Other';

  @override
  String numberedStep(int n, String text) {
    return '$n. $text';
  }

  @override
  String get stepsGmail =>
      'Copy your Tapish address above.\nOpen Gmail on a computer. Open Settings, then “See all settings”, then the tab “Forwarding and POP/IMAP”.\nClick “Add a forwarding address”, paste your Tapish address and confirm.\nGmail sends a confirmation email to that address. It shows in Held items within a minute. Copy its code or link from there.\nBack in Gmail, leave “Disable forwarding” chosen. Otherwise every email comes to Tapish.\nIn the search box, click “Show search options”, describe the emails to forward and click “Create filter”. Tick “Forward it” and choose your Tapish address.';

  @override
  String get stepsOutlook =>
      'Copy your Tapish address above.\nOpen Settings, then “Mail”, then “Rules”, and select “Add rule”.\nChoose a condition that describes the emails to forward. “Apply to all messages” would send every email to Tapish.\nFor the action choose “Redirect to” and paste your Tapish address. It keeps the first sender, so Tapish can tell who wrote to you.\nSelect “Save”.';

  @override
  String get stepsOther =>
      'Copy your Tapish address above.\nIn your mailbox’s settings, look for “Forwarding”, “Rules” or “Filters”.\nMake a rule that forwards or redirects the emails you choose to your Tapish address. A confirmation email shows in Held items.';

  @override
  String get mailInGood =>
      'Good emails to forward: enquiries sent to your business address and messages from your website’s contact page.';

  @override
  String get mailInWho => 'Whose email is taken in';

  @override
  String get mailInWhoText =>
      'Email from your team and from these senders becomes a lead at once. Email from anyone else waits in Held items.';

  @override
  String get mailInOpen => 'Take in email from everyone';

  @override
  String get senderAddress => 'Email address of a sender';

  @override
  String get senderAdd => 'Allow this sender';

  @override
  String senderForget(String name) {
    return 'Remove $name';
  }

  @override
  String get mailInRecent => 'Recent email';

  @override
  String get mailInNone =>
      'No email has arrived yet. Forward a client enquiry to the address above and it shows here within a minute.';

  @override
  String get mailNoSubject => 'No subject';

  @override
  String get mailInRenew => 'Create a new address';

  @override
  String get mailInRenewTitle => 'Create a new address?';

  @override
  String get mailInRenewText =>
      'Email sent to the old address will stop arriving. You will need to update your forwarding rules.';

  @override
  String get mailAdded => 'Added as a lead';

  @override
  String get mailHeld => 'Waits in Held items';

  @override
  String get mailAutomatic => 'Not added: an automatic reply';

  @override
  String get mailEmpty => 'Not added: no text';

  @override
  String get mailSpam => 'Not added: marked as spam';

  @override
  String get mailFull => 'Not added: too many today';

  @override
  String get mailDeleted => 'Deleted';

  @override
  String get heldText =>
      'These arrived, but Tapish was not sure they are leads. Nothing is prepared or sent for them. They are deleted after 14 days.';

  @override
  String get heldNone => 'Nothing is held.';

  @override
  String get heldSender => 'The sender is not on your list.';

  @override
  String heldMarketplace(String name) {
    return 'An alert from $name.';
  }

  @override
  String get heldGmail => 'A confirmation from Gmail.';

  @override
  String get heldSpam => 'It looks like spam.';

  @override
  String get heldBusy => 'The form was unusually busy.';

  @override
  String heldForm(String name) {
    return 'Form: $name';
  }

  @override
  String heldDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted in $count days.',
      one: 'Deleted in 1 day.',
      zero: 'Deleted today.',
    );
    return '$_temp0';
  }

  @override
  String get heldRead => 'Read';

  @override
  String get heldHide => 'Hide';

  @override
  String get heldAdd => 'Add to inbox';

  @override
  String get heldAllow => 'Always allow this sender';

  @override
  String get heldDelete => 'Delete';

  @override
  String get heldDeleted => 'Deleted';

  @override
  String get heldAdded => 'Added to your inbox';

  @override
  String get heldClear => 'Delete all';

  @override
  String get heldClearTitle => 'Delete all held items?';

  @override
  String get heldClearText => 'They cannot be brought back.';

  @override
  String get handoutText =>
      'Leads that arrive by themselves can go to someone at once.';

  @override
  String get handoutPlan => 'Giving leads to people is part of the Team plan.';

  @override
  String get handoutAlone => 'Invite someone to your team first.';

  @override
  String get handoutNobody => 'Nobody; anyone can take them';

  @override
  String get handoutOne => 'Always one person';

  @override
  String get handoutTurns => 'In turns';

  @override
  String get handoutWho => 'Who';

  @override
  String get importText =>
      'Match the columns and see a preview before anything is added.';

  @override
  String get importChoose => 'Choose a CSV file';

  @override
  String get importLimits =>
      'Every spreadsheet program can save a CSV file. Up to 2,000 rows and 5 MB.';

  @override
  String get importExample => 'Download an example file';

  @override
  String get importPast => 'Past imports';

  @override
  String importCounts(int added, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added leads added',
      one: '1 lead added',
    );
    return '$_temp0, $skipped skipped';
  }

  @override
  String importTagged(String tag) {
    return 'Tag: $tag';
  }

  @override
  String get importUndo => 'Undo import';

  @override
  String importUndone(int removed, int kept) {
    return 'Import undone. $removed removed, $kept kept because work has started on them.';
  }

  @override
  String get importDay =>
      'You can import 10,000 rows in a day. Try again tomorrow.';

  @override
  String get importLate => 'This can no longer be undone.';

  @override
  String get importMatch => 'Match columns';

  @override
  String importMatchText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows found.',
      one: '1 row found.',
    );
    return '$_temp0 Choose where each column goes.';
  }

  @override
  String columnNamed(int n) {
    return 'Column $n';
  }

  @override
  String get columnSkip => 'Do not import';

  @override
  String get columnTitle => 'Title of the lead';

  @override
  String get columnDescription => 'Description';

  @override
  String get columnClient => 'Client name';

  @override
  String get columnSkills => 'Skills';

  @override
  String get columnDeadline => 'Deadline';

  @override
  String get importCurrency => 'Currency for amounts without one';

  @override
  String get importDates => 'Dates such as 03/04/2027';

  @override
  String get importDayFirst => 'Day first';

  @override
  String get importMonthFirst => 'Month first';

  @override
  String get importStage => 'Start these leads in';

  @override
  String get importStageNew => 'Inbox (New)';

  @override
  String get importStageContacted => 'Pipeline (Contacted)';

  @override
  String get importTag => 'Tag for every lead';

  @override
  String importTagNew(String day) {
    return 'Imported $day';
  }

  @override
  String get importNext => 'Check the rows';

  @override
  String get importNeedsTitle =>
      'Choose a column for the title or for the client name.';

  @override
  String get importNeedsTag =>
      'Write a tag. It lets you find these leads again.';

  @override
  String importWill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leads will be added.',
      one: '1 lead will be added.',
      zero: 'No leads will be added.',
    );
    return '$_temp0';
  }

  @override
  String importHave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count look like leads you already have.',
      one: '1 looks like a lead you already have.',
    );
    return '$_temp0';
  }

  @override
  String importWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows have problems.',
      one: '1 row has a problem.',
    );
    return '$_temp0';
  }

  @override
  String get importFirst => 'The first rows';

  @override
  String get importProblems => 'Rows with problems';

  @override
  String rowNumbered(int n, String text) {
    return 'Row $n: $text';
  }

  @override
  String get rowNoTitle => 'No title and no client name. It is skipped.';

  @override
  String get rowEmail =>
      'The email address does not look right. It is left empty.';

  @override
  String get rowBudget => 'The amount is not a number. It is left empty.';

  @override
  String get rowDeadline => 'The date could not be read. It is left empty.';

  @override
  String get rowRepeated => 'The same as a row above. It is skipped.';

  @override
  String get rowHave => 'You already have this lead.';

  @override
  String get importAddHave => 'Add the ones I already have again';

  @override
  String get importDeclare =>
      'I have the right to contact the people in this file. They are my own contacts or they asked to hear from me. This is not a bought or scraped list.';

  @override
  String get importNothing =>
      'No rows can be imported. Go back and check the columns.';

  @override
  String importGo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count leads',
      one: 'Import 1 lead',
      zero: 'Import',
    );
    return '$_temp0';
  }

  @override
  String get importRunning => 'Adding leads';

  @override
  String importDone(int done, int total) {
    return '$done of $total';
  }

  @override
  String importStopped(int n) {
    return 'The import stopped at row $n. Leads already added are safe.';
  }

  @override
  String get importContinue => 'Continue';

  @override
  String get importSee => 'See these leads';

  @override
  String get importSeePipeline => 'Open the pipeline';

  @override
  String get importSkippedFile => 'Download skipped rows';

  @override
  String get skippedWhy => 'Why it was skipped';

  @override
  String get sheetEmpty => 'This file is empty.';

  @override
  String get sheetNoRows => 'This file has only headings.';

  @override
  String get sheetTooMany =>
      'This file has more than 2,000 rows. Split it into smaller files.';

  @override
  String get sheetTooLarge =>
      'This file is larger than 5 MB. Split it into smaller files.';

  @override
  String get sheetNotText =>
      'This is not a CSV file. Export your sheet as CSV and try again.';

  @override
  String get cameForm => 'From a form';

  @override
  String get cameHook => 'From a webhook';

  @override
  String get cameMail => 'From an email';

  @override
  String get cameImport => 'Imported';

  @override
  String get cameApi => 'From another program';

  @override
  String get cameBoard => 'From a job board';

  @override
  String get looksLike => 'This looks like a lead you already have.';

  @override
  String get looksNotSame => 'Not the same';

  @override
  String addressUnproven(String email) {
    return 'Check the address $email';
  }

  @override
  String get addressUnprovenText =>
      'It was typed into a form or read from an email, so nobody has proved it. Tapish sends nothing there by itself until you say it is right.';

  @override
  String get addressRight => 'This address is right';

  @override
  String noticeNewLead(String title) {
    return 'New lead: $title';
  }

  @override
  String noticeHeld(String title) {
    return 'Waits for you to check: $title';
  }

  @override
  String get noticeMails =>
      'Many emails arrived today. The rest were not taken in.';

  @override
  String get noticeForms => 'Your plan ended, so some lead forms were paused.';

  @override
  String get kindLead => 'New leads that arrive';

  @override
  String get auditForm => 'Lead form';

  @override
  String get auditHook => 'Webhook endpoint';

  @override
  String moveDown(String item) {
    return 'Move “$item” down';
  }

  @override
  String get boards => 'Job boards';

  @override
  String get boardsLine => 'Saved searches bring in matching public listings';

  @override
  String get boardsText =>
      'Public listings from boards whose terms allow it. Tapish never applies for you.';

  @override
  String boardLine(String board) {
    return 'Listings are shown with a credit and a link to $board.';
  }

  @override
  String get boardSource => 'Tapish checks each board once an hour.';

  @override
  String get boardNoneOn => 'Switch on at least one board to search it.';

  @override
  String get boardsOff => 'This page is not available.';

  @override
  String get boardsDemo =>
      'Sample board and sample listings. The demo asks no real board.';

  @override
  String get searchesTitle => 'Saved searches';

  @override
  String get searchNew => 'New search';

  @override
  String get searchEdit => 'Saved search';

  @override
  String get searchesNone =>
      'No saved search yet. A search looks for listings that match your keywords, as often as you choose.';

  @override
  String get searchFirst =>
      'Saved searches bring in public listings that match your skills. Strong matches go to your inbox. The rest wait here.';

  @override
  String get searchAskOwner => 'Ask an owner or admin to set up a search.';

  @override
  String searchDefault(int n) {
    return 'Search $n';
  }

  @override
  String searchToday(int n) {
    return 'Added to your inbox by searches today: $n of 30.';
  }

  @override
  String get searchHourly => 'Every hour';

  @override
  String searchDaily(String time) {
    return 'Every day at $time';
  }

  @override
  String searchWeekly(String day, String time) {
    return 'Every week on $day at $time';
  }

  @override
  String searchInbox(int n) {
    return 'Inbox at $n or more, the rest suggested';
  }

  @override
  String get searchOnlySuggest => 'Suggestions only';

  @override
  String get searchOn => 'On';

  @override
  String get searchPaused => 'Paused';

  @override
  String searchLast(String time, int added, int n) {
    return 'Last run: $time. $added added to your inbox, $n suggested.';
  }

  @override
  String searchNext(String time) {
    return 'Next run: $time';
  }

  @override
  String get searchRun => 'Run now';

  @override
  String get searchRunning =>
      'The search runs now. New matches appear in a moment.';

  @override
  String get searchDeleted => 'Search deleted.';

  @override
  String get searchName => 'Give this search a name.';

  @override
  String get searchBoards => 'Boards';

  @override
  String get searchBoardsBad => 'Choose at least one board.';

  @override
  String get searchLook => 'Keywords to look for';

  @override
  String get searchLookAdd => 'Add a keyword';

  @override
  String get searchLookBad => 'Add at least one keyword to look for.';

  @override
  String get searchLeave => 'Keywords to leave out';

  @override
  String get searchLeaveAdd => 'Add a keyword to leave out';

  @override
  String get searchContract => 'Contract and freelance only';

  @override
  String get searchEvery => 'Run this search';

  @override
  String searchZone(String zone) {
    return 'Times are in the workspace’s time zone, $zone.';
  }

  @override
  String get searchAdd => 'Add strong matches to my inbox';

  @override
  String get searchScore => 'Estimated score of at least';

  @override
  String get searchScoreBad => 'Enter a score from 0 to 100.';

  @override
  String get searchLimit =>
      'Other matches wait under Suggestions. All searches together add at most 30 listings a day to your inbox.';

  @override
  String get searchPromise =>
      'Tapish adds the listing as a lead and scores it. It never applies for you. You apply on the board yourself.';

  @override
  String get searchCreate => 'Create search';

  @override
  String get searchPreview => 'What it finds now';

  @override
  String get searchPreviewNone =>
      'No listing matches right now. The search will keep looking.';

  @override
  String searchPreviewCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n listings of the last 7 days match.',
      one: '1 listing of the last 7 days matches.',
    );
    return '$_temp0';
  }

  @override
  String searchPreviewSplit(int count, int added, int kept) {
    return 'Of the newest $count, $added would go to your inbox and $kept to Suggestions.';
  }

  @override
  String get searchFull =>
      'A workspace can have 10 saved searches. Delete one to add another.';

  @override
  String get searchGone => 'This search does not exist or was deleted.';

  @override
  String get searchBack => 'Back to job boards';

  @override
  String get searchNobody => 'Only owners and admins can change searches.';

  @override
  String get suggestions => 'Suggestions';

  @override
  String suggestionsLine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n job board suggestions',
      one: '1 job board suggestion',
    );
    return '$_temp0';
  }

  @override
  String get suggestionsText =>
      'Public listings that your searches found and did not add to your inbox.';

  @override
  String get suggestionsNone =>
      'No suggestions right now. Your searches keep looking.';

  @override
  String get suggestionsFilterNone => 'Nothing here matches your filter.';

  @override
  String get suggestionsFilter => 'Filter by a word';

  @override
  String get suggestionsBest => 'Best match';

  @override
  String get suggestionsNew => 'Newest';

  @override
  String get suggestionScore => 'Estimated score';

  @override
  String suggestionVia(String board) {
    return 'via $board';
  }

  @override
  String suggestionBy(String name) {
    return 'Search: $name';
  }

  @override
  String suggestionPosted(String time) {
    return 'Posted: $time';
  }

  @override
  String get suggestionLine => 'Below this search’s line';

  @override
  String get suggestionMost => 'Today’s limit of 30 was reached';

  @override
  String get suggestionOnly => 'This search only suggests';

  @override
  String get suggestionSave => 'Save as lead';

  @override
  String get suggestionHide => 'Hide';

  @override
  String get suggestionSaved => 'Saved to your inbox.';

  @override
  String get suggestionHidden => 'Hidden.';

  @override
  String get suggestionGone => 'This listing has closed or was removed.';

  @override
  String get suggestionsBack => 'Back to suggestions';

  @override
  String suggestionOriginal(String board) {
    return 'From $board. View the original listing.';
  }

  @override
  String suggestionApply(String board) {
    return 'Apply on $board';
  }

  @override
  String get suggestionMore => 'Show more';

  @override
  String payFrom(String amount) {
    return 'From $amount';
  }

  @override
  String payDay(String amount) {
    return '$amount a day';
  }

  @override
  String payWeek(String amount) {
    return '$amount a week';
  }

  @override
  String payMonth(String amount) {
    return '$amount a month';
  }

  @override
  String payYear(String amount) {
    return '$amount a year';
  }

  @override
  String get listingClosed => 'This listing has closed.';

  @override
  String listingClosedText(String board) {
    return '$board closed it, so its text was removed. Your own notes and changes are still here.';
  }

  @override
  String listingFrom(String board) {
    return 'From $board';
  }

  @override
  String get listingOpen => 'View the original listing';

  @override
  String noticeBoard(String title) {
    return 'A hot listing was added: $title';
  }

  @override
  String get apiTitle => 'API and webhooks';

  @override
  String get apiLine => 'Let other programs work with your data';

  @override
  String get apiText =>
      'An API key lets another program work with this workspace. Treat it like a password. A key can never send a proposal, contract, invoice or email, sign anything, delete anything, record a payment or change settings.';

  @override
  String get apiPlan =>
      'API keys and webhooks let other tools work with your Tapish data. Included in Pro and Team.';

  @override
  String get apiPaused =>
      'Your keys and webhooks are paused because this workspace is on Free. Nothing was deleted.';

  @override
  String get apiDemo =>
      'This is the demo. Keys work on this screen only, and nothing is sent.';

  @override
  String get apiKeys => 'API keys';

  @override
  String get apiKeysNone =>
      'No API keys yet. Create one to connect another tool.';

  @override
  String get apiKeysFull =>
      'A workspace can have 10 active keys. Revoke one to add another.';

  @override
  String get apiKeyNew => 'New key';

  @override
  String get apiKeyCreate => 'Create key';

  @override
  String get apiKeyMay => 'What this key may do';

  @override
  String get apiMayRead => 'Read';

  @override
  String get apiMayReadHelp =>
      'Leads with their notes and tasks, clients, people, proposals, contracts, invoices, payments, projects and time.';

  @override
  String get apiMayLeads => 'Add and change leads';

  @override
  String get apiMayLeadsHelp => 'Leads with their notes and tasks.';

  @override
  String get apiMayClients => 'Add and change clients';

  @override
  String get apiMayClientsHelp =>
      'Clients and the people there. A person that a program added gets no automatic email before they write to you.';

  @override
  String get apiMayBad => 'Choose at least one thing this key may do.';

  @override
  String get apiExpires => 'Expires';

  @override
  String get apiNever => 'Never';

  @override
  String apiIn(int days) {
    return 'In $days days';
  }

  @override
  String get apiInYear => 'In 1 year';

  @override
  String get apiKeyWhy => 'create an API key';

  @override
  String get apiKeyOnce => 'Copy this key now';

  @override
  String get apiOnceText => 'It will not be shown again.';

  @override
  String get apiOnceDone => 'I have copied it';

  @override
  String get apiKeyWord => 'Key';

  @override
  String get apiKeyName => 'Another active key has this name.';

  @override
  String get apiKeyRevoke => 'Revoke';

  @override
  String apiKeyRevokeTitle(String name) {
    return 'Revoke “$name”?';
  }

  @override
  String get apiKeyRevokeText =>
      'Programs that use it stop working at once. This cannot be undone.';

  @override
  String get apiKeyRevokeYes => 'Revoke key';

  @override
  String get apiKeyAgain => 'Make a new one like it';

  @override
  String apiKeyMade(String name, String when) {
    return 'Made by $name, $when';
  }

  @override
  String apiKeyUsed(String when) {
    return 'Last used: $when';
  }

  @override
  String get apiKeyUnused => 'Never used';

  @override
  String apiKeyEnds(String when) {
    return 'Expires: $when';
  }

  @override
  String apiKeyLimited(String when) {
    return 'Reached its limit of 60 requests in a minute: $when';
  }

  @override
  String apiKeyLeft(String name) {
    return 'Revoked because $name no longer manages this workspace.';
  }

  @override
  String get apiActive => 'Active';

  @override
  String get apiExpired => 'Expired';

  @override
  String get apiRevoked => 'Revoked';

  @override
  String get apiPausedPlan => 'Paused: plan';

  @override
  String get apiHooks => 'Outgoing webhooks';

  @override
  String get apiHooksText =>
      'Tapish tells an address of yours when something happens here, so that another program can react.';

  @override
  String get apiHooksNone =>
      'No endpoints yet. Add one to send events to another tool.';

  @override
  String get apiHooksFull =>
      'A workspace can have 5 endpoints. Delete one to add another.';

  @override
  String get apiHookNew => 'New endpoint';

  @override
  String get apiHookEdit => 'Endpoint';

  @override
  String apiHookEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String apiHookGood(String when) {
    return 'Last delivery: arrived, $when';
  }

  @override
  String apiHookBad(String when) {
    return 'Last delivery: failed, $when';
  }

  @override
  String get apiHookQuiet => 'Nothing has been sent to this address yet.';

  @override
  String get apiHookFailing => 'Stopped after failures';

  @override
  String get apiHookFailingText =>
      'Tapish stopped sending to this address because nothing got through for 3 days. Fix the receiving side, then turn it on again.';

  @override
  String get apiHookCheck => 'Paused: needs a check';

  @override
  String apiHookCheckText(String name) {
    return 'Paused because $name, who set this up, no longer manages this workspace. Should Tapish keep sending these events to this address? You get a new secret, and the old one stops at once.';
  }

  @override
  String get apiHookKeep => 'Keep and take over';

  @override
  String get apiHookKeepWhy => 'take over an endpoint';

  @override
  String get apiHookOn => 'Turn on again';

  @override
  String get apiHookSwitch => 'Send events to this address';

  @override
  String get apiHookAddress => 'Address';

  @override
  String get apiHookAddressHelp => 'Starts with https://';

  @override
  String get apiHookAbout => 'What it is for';

  @override
  String get apiHookWhich => 'Events to send';

  @override
  String get apiHookTrust =>
      'Events include client names and amounts. Send them only to a tool you trust.';

  @override
  String get apiHookWhy => 'choose where your data goes';

  @override
  String get apiHookHttps => 'The address must start with https://.';

  @override
  String get apiHookPort =>
      'Use the standard https port. Leave the port out of the address.';

  @override
  String get apiHookBadAddress =>
      'This is not a public web address. Check the spelling.';

  @override
  String get apiHookSame => 'This address is already on your list.';

  @override
  String get apiHookNoEvent => 'Choose at least one event.';

  @override
  String get apiHookBusy => 'Wait a minute before the next test.';

  @override
  String get apiHookOffNow => 'Turn it on first.';

  @override
  String get apiHookGone => 'This endpoint does not exist any more.';

  @override
  String get apiHookSecret => 'Signing secret';

  @override
  String get apiHookSecretOnce => 'Copy this secret now';

  @override
  String get apiHookTest => 'Send a test';

  @override
  String get apiHookTested => 'A test is on its way. Its result appears below.';

  @override
  String get apiHookNewSecret => 'Create a new secret';

  @override
  String get apiHookNewSecretTitle => 'Create a new secret?';

  @override
  String get apiHookNewSecretText =>
      'The old secret keeps working for 24 hours, then stops.';

  @override
  String get apiHookNewSecretWhy => 'create a new secret';

  @override
  String get apiHookDeleteTitle => 'Delete this endpoint?';

  @override
  String get apiHookDeleteText =>
      'Tapish stops sending to it, and its delivery log is deleted.';

  @override
  String get apiBack => 'Back to API and webhooks';

  @override
  String get apiLog => 'Delivery log';

  @override
  String get apiLogText => 'The last 30 days, newest first.';

  @override
  String get apiLogAll => 'All';

  @override
  String get apiLogFailed => 'Failed';

  @override
  String get apiLogNoneFailed => 'Nothing failed.';

  @override
  String get apiLogArrived => 'Arrived';

  @override
  String apiLogNext(String when) {
    return 'Failed, next try: $when';
  }

  @override
  String get apiLogWaiting => 'Waiting';

  @override
  String apiLogTries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tries',
      one: '1 try',
    );
    return '$_temp0';
  }

  @override
  String apiLogCode(String code) {
    return 'Answer $code';
  }

  @override
  String apiLogTook(int n) {
    return '$n ms';
  }

  @override
  String get apiLogNobody => 'No answer';

  @override
  String get apiLogPrivate => 'The address points to a private network';

  @override
  String get apiLogLate => 'No answer within 10 seconds';

  @override
  String get apiLogMessage => 'What was sent';

  @override
  String get apiLogReply => 'What came back';

  @override
  String get apiLogAgain => 'Send again';

  @override
  String get apiLogAgainDone => 'It is on its way again.';

  @override
  String get apiLogRefresh => 'Check again';

  @override
  String get apiEventLeadNew => 'A lead arrives or is added';

  @override
  String get apiEventLeadScored => 'A lead gets a score';

  @override
  String get apiEventLeadMoved => 'A lead changes its stage';

  @override
  String get apiEventProposalSent => 'A proposal is sent';

  @override
  String get apiEventProposalSeen => 'A proposal is viewed';

  @override
  String get apiEventProposalYes => 'A proposal is accepted';

  @override
  String get apiEventProposalNo => 'A proposal is declined';

  @override
  String get apiEventSigned => 'A contract is signed';

  @override
  String get apiEventInvoiceSent => 'An invoice is sent';

  @override
  String get apiEventInvoiceSeen => 'An invoice is viewed';

  @override
  String get apiEventInvoicePaid => 'An invoice is paid';

  @override
  String get apiEventInvoiceLate => 'An invoice is overdue';

  @override
  String get apiEventPayment => 'A payment is recorded';

  @override
  String get apiEventBooking => 'A call is booked';

  @override
  String get apiEventClient => 'A client is added';

  @override
  String get apiEventTest => 'A test';

  @override
  String get apiEventAutomation => 'An automation';

  @override
  String get apiUse => 'How to use the API';

  @override
  String get apiUseText =>
      'Requests go to the address below and carry the key. Lists come in pages of up to 100, and a new record needs its own Idempotency-Key, so that a repeated request makes it only once.';

  @override
  String get apiUseAddress => 'Address of the API';

  @override
  String get apiUseRoutes =>
      'Read: leads, clients, people, proposals, contracts, invoices, payments, projects, time-entries. Add and change: leads, notes, tasks, clients, people.';

  @override
  String get doHook => 'Tell another program';

  @override
  String get doHookWhich => 'Endpoint';

  @override
  String get doHookNone =>
      'There is no endpoint yet. An owner or admin adds one in Settings, API and webhooks.';

  @override
  String get doHookGone => 'The endpoint of this step does not exist any more.';

  @override
  String noticeKeyMade(String name) {
    return 'A new API key was made: $name';
  }

  @override
  String noticeKeyGone(String name) {
    return 'An API key was revoked: $name';
  }

  @override
  String noticeHookStopped(String name) {
    return 'Nothing got through to $name for 3 days, so Tapish stopped sending to it.';
  }

  @override
  String noticeSetupLeft(String name) {
    return '$name no longer manages this workspace. Their API keys and webhooks were switched off. Keep what you still need.';
  }

  @override
  String get auditKey => 'API key';

  @override
  String get auditEndpoint => 'Webhook address';

  @override
  String get alertHot => 'Hot leads';

  @override
  String get alertAssigned => 'Leads and tasks assigned to me';

  @override
  String get alertDocument => 'Answers to proposals, contracts and invoices';

  @override
  String get alertOpened => 'Documents that were opened';

  @override
  String get alertConnection => 'Connections that need attention';

  @override
  String get alertCodeOld => 'That code has expired. Start again.';

  @override
  String get alertSlackFailed => 'Slack was not connected. Try again.';

  @override
  String get alertsText =>
      'What Tapish tells you, and where. These choices are yours alone and count in every workspace.';

  @override
  String get alertsDemo =>
      'This is the demo. You can try every choice, but nothing is sent.';

  @override
  String get alertsNotLoaded =>
      'Your devices and connections could not be loaded.';

  @override
  String get alertWays => 'Where to tell you';

  @override
  String get alertInApp => 'In the app';

  @override
  String get alertInAppOn =>
      'Always on. Everything stands in the list behind the bell.';

  @override
  String get alertEmailYours => 'Your account email';

  @override
  String get alertPush => 'Push';

  @override
  String get alertPushOn => 'On for this device';

  @override
  String get alertPushOff => 'Off for this device';

  @override
  String get alertPushOther => 'On for another device';

  @override
  String get alertPushBlocked =>
      'Blocked in your browser. Allow notifications in the browser’s settings for this site, then come back.';

  @override
  String get alertPushBlockedPhone =>
      'Blocked in your device settings. Allow notifications for Tapish there, then come back.';

  @override
  String get alertPushTurnOn => 'Turn on for this device';

  @override
  String get alertPushWhy =>
      'Get told when a hot lead arrives or a client replies. On your lock screen, notifications never show client names or amounts unless you turn that on.';

  @override
  String get alertPushYes => 'Turn on';

  @override
  String get alertPushDone => 'Notifications are on for this device.';

  @override
  String get alertPushFailed => 'Notifications could not be turned on.';

  @override
  String alertThis(String name) {
    return '$name (this device)';
  }

  @override
  String get alertDetails => 'Show client names and amounts';

  @override
  String get alertTurnOff => 'Turn off';

  @override
  String alertConnect(String name) {
    return 'Connect $name';
  }

  @override
  String alertConnected(String name) {
    return 'Connected. Alerts will go to $name.';
  }

  @override
  String alertGoesTo(String name) {
    return 'Alerts go to $name';
  }

  @override
  String get alertBroken =>
      'Takes no more alerts. Disconnect it, then connect it again.';

  @override
  String get alertDisconnect => 'Disconnect';

  @override
  String get alertSlackText =>
      'Alerts in one channel, or in your own direct messages.';

  @override
  String get alertSlackAsk =>
      'Tapish will post your alerts to one Slack channel, or to your own direct messages. It cannot read anything in Slack.';

  @override
  String alertSlackWeb(String site) {
    return 'Slack is connected in the web app. Open $site in a browser, then go to Settings, Notifications.';
  }

  @override
  String get alertSlackGo => 'Continue to Slack';

  @override
  String get alertTelegramText => 'Alerts in a chat with the Tapish bot.';

  @override
  String get alertTelegramAsk =>
      'Open Telegram and press Start in the chat with the Tapish bot. This window closes by itself when that worked.';

  @override
  String get alertTelegramGo => 'Open Telegram';

  @override
  String alertTelegramCode(String bot) {
    return 'Or send @$bot this code, within 10 minutes';
  }

  @override
  String get alertTest => 'Send a test notification';

  @override
  String get alertTestSent => 'A test is on its way to every place that is on.';

  @override
  String get alertKindsText =>
      'Everything is in the app. Choose what else happens.';

  @override
  String alertBy(String kind, String way) {
    return '$kind: $way';
  }

  @override
  String get alertAlways =>
      'Security alerts, and emails about your plan and your account, are always sent.';

  @override
  String get alertQuiet => 'Quiet hours';

  @override
  String get alertQuietText =>
      'Push, Slack and Telegram wait. When quiet hours end you get one summary. Emails to clients have hours of their own.';

  @override
  String get alertQuietOn => 'Keep quiet hours';

  @override
  String get alertFrom => 'From';

  @override
  String get alertTo => 'To';

  @override
  String get alertDays => 'Nights that begin on';

  @override
  String get alertStill => 'Still tell me about';

  @override
  String get alertDigest => 'Emails that sum up';

  @override
  String get alertDigestText =>
      'The daily digest lists what needs you today. The weekly summary comes on Monday. Nothing to report means no email.';

  @override
  String get alertDigestOn => 'Daily digest';

  @override
  String get alertDigestAt => 'Send at';

  @override
  String get alertWeekdays => 'Weekdays only';

  @override
  String get alertWeekly => 'Weekly summary';

  @override
  String get alertReset => 'Reset to the starting settings';

  @override
  String get alertResetDone => 'Settings reset.';

  @override
  String get alertsLine => 'Push, email, chat, quiet hours';

  @override
  String noticeChatStopped(String name) {
    return '$name takes no more alerts from Tapish';
  }

  @override
  String get noticeSettings => 'Notification settings';

  @override
  String noticeHotLead(String title) {
    return 'A hot lead arrived: $title';
  }

  @override
  String get calendars => 'Your calendars';

  @override
  String get calendarsLine => 'Google, Outlook and Apple';

  @override
  String get calendarsText =>
      'Keep bookings away from the times you are busy elsewhere, and see your Tapish items in the calendar app you use.';

  @override
  String get calendarsDemo =>
      'These are examples. The demo reads no calendar, and its address does not work.';

  @override
  String get calendarsNotLoaded => 'Your calendars could not be loaded.';

  @override
  String get outsideTitle => 'Calendars you use elsewhere';

  @override
  String get outsideText =>
      'Your booking page offers no time that is busy in these calendars. Tapish reads them about every half hour. It keeps only when you are busy, never titles or guests.';

  @override
  String get outsideAdd => 'Add a calendar';

  @override
  String get outsideAddText =>
      'Paste the private address of your calendar. Tapish can only read it.';

  @override
  String get outsideAddDo => 'Add calendar';

  @override
  String get outsideName => 'Name';

  @override
  String get outsideNameHelp =>
      'Shown on the busy times, only to you. For example “Family”.';

  @override
  String get outsideAddress => 'Calendar address';

  @override
  String get outsideGoogle =>
      'Google: in the settings of your calendar, copy “Secret address in iCal format”.';

  @override
  String get outsideOutlook =>
      'Outlook: under Settings, Calendar, Shared calendars, publish the calendar and copy the ICS link.';

  @override
  String get outsideApple =>
      'Apple: in iCloud Calendar, turn on Public Calendar and copy its link. Anyone who has that link can see the calendar.';

  @override
  String get outsideBadAddress =>
      'Enter the whole address. It starts with https:// or webcal://.';

  @override
  String get outsideBadName => 'Give this calendar a name.';

  @override
  String get outsideSame => 'You have already added this calendar.';

  @override
  String outsideMost(int n) {
    return 'You can add $n calendars.';
  }

  @override
  String get outsideGone =>
      'This address no longer works. Copy it again from your calendar.';

  @override
  String get outsideNot => 'There is no calendar at this address.';

  @override
  String get outsideBig => 'This calendar is too large to read.';

  @override
  String get outsideFails =>
      'This calendar could not be read. Tapish keeps trying.';

  @override
  String get outsideKept =>
      'The busy times from the last reading still block bookings.';

  @override
  String outsideTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count busy times ahead',
      one: '1 busy time ahead',
      zero: 'No busy times ahead',
    );
    return '$_temp0';
  }

  @override
  String get outsideReadNow => 'Read now';

  @override
  String get outsideRemove => 'Remove';

  @override
  String outsideRemoveAsk(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get outsideRemoveText =>
      'Its busy times no longer block bookings. Nothing changes in the calendar itself.';

  @override
  String get feedAdd => 'Add to my calendar';

  @override
  String get feedText =>
      'A private address that Google, Outlook, Apple and other calendar apps can read.';

  @override
  String get feedMake => 'Create my private address';

  @override
  String get feedMade => 'Your private address';

  @override
  String get feedAddress => 'Address for your calendar app';

  @override
  String get feedAgain => 'Make a new address';

  @override
  String get feedAgainAsk => 'Make a new address?';

  @override
  String get feedAgainText =>
      'The old one stops working at once, and calendars that use it will stop updating.';

  @override
  String get feedEnd => 'Turn off';

  @override
  String get feedEndAsk => 'Turn off your private address?';

  @override
  String get feedEndText => 'Calendars that use it will stop updating.';

  @override
  String feedRead(String at) {
    return 'Last read $at';
  }

  @override
  String get feedUnread => 'Not read yet';

  @override
  String get feedBookings => 'Bookings';

  @override
  String get feedTasks => 'Tasks with a time';

  @override
  String get feedDays => 'Tasks with a date only';

  @override
  String get feedFollowUps => 'Follow-ups';

  @override
  String get feedDates => 'Invoice due dates and proposal end dates';

  @override
  String get feedNames => 'Show names and titles';

  @override
  String get feedNamesHelp =>
      'When off, items are only named “Tapish: booking”, “Tapish: task” and so on.';

  @override
  String get feedSecret =>
      'Treat this address like a password. Anyone who has it can read these items.';

  @override
  String get feedSlow =>
      'Other calendar apps choose how often they read this address. Changes can take some hours to show there.';

  @override
  String weekStartsOn(String day) {
    return 'The week starts on $day, from your region.';
  }

  @override
  String get busyElsewhere =>
      'This busy time comes from a calendar you use elsewhere. Change it there.';

  @override
  String noticeCalendarStopped(String name) {
    return 'Your calendar “$name” can no longer be read';
  }

  @override
  String get openWhatsApp => 'Open in WhatsApp';

  @override
  String get commandsWord => 'Commands';

  @override
  String goTo(String place) {
    return 'Go to $place';
  }

  @override
  String get commandLead => 'New lead';

  @override
  String get commandInvoice => 'New invoice';

  @override
  String get commandProposal => 'New proposal';

  @override
  String get commandProject => 'New project';

  @override
  String get commandImport => 'Import leads from a spreadsheet';

  @override
  String get commandTheme => 'Switch between light and dark';

  @override
  String get commandWorkspace => 'Switch workspace';

  @override
  String get searchTitle => 'Search and commands';

  @override
  String get searchOpen => 'Search';

  @override
  String get searchHint => 'Search or type a command';

  @override
  String get searchKeys => 'Up and Down to move. Enter to open. Esc to close.';

  @override
  String get searchMore => 'Type two letters or more to search.';

  @override
  String searchNothing(String text) {
    return 'Nothing found for ‘$text’. Check the spelling, or search with fewer words.';
  }

  @override
  String get closeSearch => 'Close search';

  @override
  String get recentWord => 'Recent';

  @override
  String get recentClear => 'Clear';

  @override
  String get recentNone => 'Records you open will show here.';

  @override
  String get keysTitle => 'Keyboard shortcuts';

  @override
  String get keysEverywhere => 'Everywhere';

  @override
  String get keysEditor => 'Proposal editor';

  @override
  String get keysThis => 'Show this list';

  @override
  String get keysClose => 'Close what is on top';

  @override
  String get keysNextLead => 'Next lead';

  @override
  String get keysPreviousLead => 'Previous lead';

  @override
  String get keysDraft => 'Write a proposal for the open lead';

  @override
  String get keysSnooze => 'Snooze the open lead';

  @override
  String get keysToday => 'Go to today';

  @override
  String get keysNextFlag => 'Next flag';

  @override
  String get keysPreviousFlag => 'Previous flag';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyPageUp => 'PageUp';

  @override
  String get keyPageDown => 'PageDown';

  @override
  String get keysAll => 'See all shortcuts';

  @override
  String get singleKeys => 'Single-key shortcuts';

  @override
  String get singleKeysHelp =>
      'Turn off if you use speech input or a screen reader that uses single keys. The choice stays on this device.';

  @override
  String get moreSearch => 'Find any record, setting or command';

  @override
  String get stepTitle => 'Enter your code';

  @override
  String get stepText =>
      'Open your authenticator app and enter the 6-digit code for Tapish.';

  @override
  String get stepWrong =>
      'That code is not right. Codes change every 30 seconds, so use the newest one.';

  @override
  String get stepClock =>
      'If codes keep failing, check that your phone sets its clock automatically.';

  @override
  String get stepClosed => 'Too many tries. Wait 5 minutes and try again.';

  @override
  String get stepRecovery => 'Use a recovery code';

  @override
  String get stepNeeded =>
      'This account has two-step verification. Enter the code from your authenticator app too.';

  @override
  String get resetCancelled => 'The reset was cancelled because you signed in.';

  @override
  String get recoveryText =>
      'Enter one of the recovery codes you saved when you turned on two-step verification. It lets you in and turns two-step verification off, so set it up again right after.';

  @override
  String get recoveryCode => 'Recovery code';

  @override
  String get recoveryWrong =>
      'That recovery code is not right, or it was already used.';

  @override
  String get recoveryClosed => 'Too many tries. Wait 15 minutes and try again.';

  @override
  String get recoveryNone => 'I do not have my codes';

  @override
  String get recoveryUsed =>
      'You used a recovery code, so two-step verification is off. Set it up again to keep your account safe.';

  @override
  String lostText(String email) {
    return 'We can turn off two-step verification for your account. To keep it safe this takes 72 hours. We will email $email now, one day before, and when it is done. Signing in with your authenticator app cancels it.';
  }

  @override
  String get lostStart => 'Start the 72-hour reset';

  @override
  String lostRuns(String when) {
    return 'Two-step verification will be turned off on $when. Check your email. You can close this screen.';
  }

  @override
  String get lostCancel => 'Cancel the reset';

  @override
  String get twoStep => 'Two-step verification';

  @override
  String get twoStepText =>
      'A code from an app on your phone, asked after the first step of signing in. It protects your clients’ data even when someone reads your email or knows your password.';

  @override
  String get twoStepTurnOn => 'Turn on';

  @override
  String get twoStepTurnOff => 'Turn off';

  @override
  String get twoStepIsOn => 'Two-step verification is on.';

  @override
  String twoStepSince(String day) {
    return 'On since $day';
  }

  @override
  String get twoStepIsOff => 'Two-step verification is off.';

  @override
  String get twoStepNotSaved =>
      'You have not confirmed that you saved your recovery codes.';

  @override
  String twoStepCodesLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n recovery codes left',
      one: '1 recovery code left',
      zero: 'No recovery codes left',
    );
    return '$_temp0';
  }

  @override
  String get twoStepNewCodes => 'Make new codes';

  @override
  String twoStepWasReset(String day) {
    return 'Two-step verification was turned off by a reset on $day. Turn it on again.';
  }

  @override
  String get twoStepOffAsk => 'Turn off two-step verification?';

  @override
  String get twoStepOffText =>
      'Signing in will need only your email or your password. Your recovery codes stop working.';

  @override
  String get toTwoStepOn => 'set up two-step verification';

  @override
  String get toTwoStepOff => 'turn off two-step verification';

  @override
  String get toNewCodes => 'make new recovery codes';

  @override
  String get toChangeEmail => 'change your email';

  @override
  String get confirmApp =>
      'Enter the 6-digit code from your authenticator app.';

  @override
  String get setAppTitle => 'Get an authenticator app';

  @override
  String get setAppText =>
      'You need an authenticator app on your phone, such as Google Authenticator, Microsoft Authenticator or 1Password.';

  @override
  String get setAddTitle => 'Add Tapish to the app';

  @override
  String get setAddText => 'Scan this code with the app.';

  @override
  String get setQr => 'QR code. Use the key below if you cannot scan.';

  @override
  String get setKey => 'Cannot scan? Enter this key by hand';

  @override
  String get setOpenApp => 'Open in my authenticator app';

  @override
  String get setCode => '6-digit code from the app';

  @override
  String get setSaveTitle => 'Save your recovery codes';

  @override
  String get setSaveText =>
      'Each code works once. Keep them somewhere safe that is not this phone. Without your phone and without these codes you will be locked out for 72 hours.';

  @override
  String get setCopyAll => 'Copy all';

  @override
  String get setDownload => 'Download as a text file';

  @override
  String get setSaved => 'I have saved these codes';

  @override
  String get setDone => 'Done';

  @override
  String get setFile => 'Recovery codes for your Tapish account';

  @override
  String get visitHere => 'This device';

  @override
  String visitSeen(String day, String when) {
    return 'Signed in on $day · Last used $when';
  }

  @override
  String get visitEnd => 'Sign out this device';

  @override
  String get visitEnded => 'That device is signed out.';

  @override
  String get visitUnknown => 'An unknown device';

  @override
  String visitOn(String program, String system) {
    return '$program on $system';
  }

  @override
  String get changeEmail => 'Change email';

  @override
  String get changeEmailText =>
      'We send a code to your old address and one to the new address. The email changes when both are entered. Until then you sign in with the old one.';

  @override
  String get newEmail => 'New email';

  @override
  String get sendCodes => 'Send the codes';

  @override
  String codeFrom(String email) {
    return 'Code sent to $email';
  }

  @override
  String get emailSame => 'That is already your email.';

  @override
  String emailChanged(String email) {
    return 'Your email is now $email.';
  }

  @override
  String get emailCodesWrong =>
      'One of the codes is not right, or it has expired. Check both, or send new ones.';

  @override
  String get confirmAgain => 'Confirm again that it is you.';

  @override
  String get withGoogle => 'Continue with Google';

  @override
  String get withApple => 'Continue with Apple';

  @override
  String get orEmail => 'or with your email';

  @override
  String get returnWait => 'Signing you in';

  @override
  String get returnFailed => 'Signing in did not finish. Try again.';

  @override
  String get noCodeTitle => 'Get back in without a code';

  @override
  String get resetStopped => 'The reset is cancelled.';

  @override
  String get goNext => 'Next';

  @override
  String get accountEmailTaken =>
      'That email is already used by another Tapish account.';

  @override
  String get helpSearch => 'Search help';

  @override
  String get helpGroupStart => 'Start here';

  @override
  String get helpGroupLeads => 'Leads and scoring';

  @override
  String get helpGroupProposals => 'Proposals and contracts';

  @override
  String get helpGroupFollowups => 'Follow-ups and email';

  @override
  String get helpGroupMoney => 'Getting paid';

  @override
  String get helpGroupAccount => 'Your account and data';

  @override
  String helpNoArticle(String words) {
    return 'No article matches “$words”.';
  }

  @override
  String get helpNoArticleText => 'Try other words, or message a person.';

  @override
  String get helpNoArticleDemo => 'Try other words.';

  @override
  String get helpStuck => 'Still stuck?';

  @override
  String get messagePerson => 'Message a person';

  @override
  String articleUpdated(String day) {
    return 'Updated $day';
  }

  @override
  String get articleRelated => 'Related articles';

  @override
  String get articleHelped => 'Did this answer your question?';

  @override
  String get articleNo => 'No, message a person';

  @override
  String get articleGood => 'Good to hear.';

  @override
  String get articleGone => 'We could not find this article.';

  @override
  String get backToHelp => 'Back to help';

  @override
  String helpFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String get licences => 'Licences';

  @override
  String get foundArticles => 'Help articles';

  @override
  String get errPlanSequences =>
      'The Free plan runs one follow-up sequence at a time, and another one is running now. Wait until it ends, or choose a plan without this limit.';

  @override
  String get unprovenSender => 'Sender not confirmed';

  @override
  String get sheetUnread => 'The file could not be opened. Choose it again.';

  @override
  String get legalTerms => 'Terms of service';

  @override
  String get legalPrivacy => 'Privacy policy';

  @override
  String get legalAgree =>
      'By creating an account you agree to the terms of service. The privacy policy says what happens with your data.';
}
