import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Working name of the product.
  ///
  /// In en, this message translates to:
  /// **'Tapish'**
  String get appName;

  /// Welcome screen, under the name.
  ///
  /// In en, this message translates to:
  /// **'From first message to paid invoice.'**
  String get tagline;

  /// Welcome screen, under the demo button.
  ///
  /// In en, this message translates to:
  /// **'No account. Sample data. Nothing leaves this device.'**
  String get tryDemoLine;

  /// Navigation place.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Navigation place.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get leads;

  /// Navigation place.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get pipeline;

  /// Screen reader name of the navigation.
  ///
  /// In en, this message translates to:
  /// **'Main navigation'**
  String get mainNavigation;

  /// Screen reader: the open place.
  ///
  /// In en, this message translates to:
  /// **'{name}, current page'**
  String currentPage(String name);

  /// First Tab stop on the web.
  ///
  /// In en, this message translates to:
  /// **'Skip to content'**
  String get skipToContent;

  /// Browser tab in Demo Mode.
  ///
  /// In en, this message translates to:
  /// **'Demo · {screen} · Tapish'**
  String windowTitle(String screen);

  /// The chip shown on every demo screen.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demo;

  /// Spoken name of the Demo chip.
  ///
  /// In en, this message translates to:
  /// **'Demo mode. Sample data.'**
  String get demoSpoken;

  /// Top of the demo menu.
  ///
  /// In en, this message translates to:
  /// **'You\'re in the demo. Sample data only. Nothing is sent and nothing leaves this device.'**
  String get demoMenuText;

  /// Demo menu row and dialog button.
  ///
  /// In en, this message translates to:
  /// **'Reset the demo'**
  String get demoReset;

  /// Reset dialog.
  ///
  /// In en, this message translates to:
  /// **'This puts the sample data and your demo settings back as they were at the start.'**
  String get demoResetText;

  /// Demo menu row.
  ///
  /// In en, this message translates to:
  /// **'Leave the demo'**
  String get demoLeave;

  /// Card on Today, first visit.
  ///
  /// In en, this message translates to:
  /// **'This is a demo with sample data'**
  String get demoIntroTitle;

  /// Card on Today, first visit.
  ///
  /// In en, this message translates to:
  /// **'You are Lena, a full-stack developer in Austin, with clients in eight countries. Look around. Nothing is sent and nothing leaves this device.'**
  String get demoIntro;

  /// Closes a card for good
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// Closes a dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Demo menu: light or dark.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// Theme choice: follow the device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get themeSystem;

  /// Theme choice.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Theme choice.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// While the sample data loads.
  ///
  /// In en, this message translates to:
  /// **'Getting the demo ready…'**
  String get demoLoading;

  /// The sample file could not be read.
  ///
  /// In en, this message translates to:
  /// **'The sample data could not be opened.'**
  String get demoFailed;

  /// Button in an error state.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// 05:00 to 11:59.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}.'**
  String greetingMorning(String name);

  /// 12:00 to 16:59.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}.'**
  String greetingAfternoon(String name);

  /// Other times.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}.'**
  String greetingEvening(String name);

  /// Group on Today.
  ///
  /// In en, this message translates to:
  /// **'Hot leads'**
  String get hotLeads;

  /// Label on simulated entries.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get sample;

  /// Search field on Leads.
  ///
  /// In en, this message translates to:
  /// **'Search leads'**
  String get searchLeads;

  /// Filter: every band.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get bandAll;

  /// Score 0 to 39.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get bandCold;

  /// Score 40 to 59.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get bandMild;

  /// Score 60 to 79.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get bandWarm;

  /// Score 80 to 100.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get bandHot;

  /// Screen reader: a score as one phrase.
  ///
  /// In en, this message translates to:
  /// **'Score {score} of 100, {band}'**
  String scoreSpoken(int score, String band);

  /// Screen reader: a filter cell.
  ///
  /// In en, this message translates to:
  /// **'{band}, {count, plural, =1{1 lead} other{{count} leads}}'**
  String bandSpoken(String band, int count);

  /// Under the title of Leads and Pipeline.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lead} other{{count} leads}}'**
  String leadCount(int count);

  /// Leads: empty result of a search or filter.
  ///
  /// In en, this message translates to:
  /// **'No lead matches.'**
  String get noMatch;

  /// Button in the empty result.
  ///
  /// In en, this message translates to:
  /// **'Clear search and filter'**
  String get clearFilters;

  /// Empty detail pane.
  ///
  /// In en, this message translates to:
  /// **'Choose an item from the list.'**
  String get chooseItem;

  /// Back button on a lead.
  ///
  /// In en, this message translates to:
  /// **'Back to Leads'**
  String get backToLeads;

  /// A lead with no budget.
  ///
  /// In en, this message translates to:
  /// **'Budget not stated'**
  String get valueUnknown;

  /// Heading of the score explanation.
  ///
  /// In en, this message translates to:
  /// **'Why {score}'**
  String why(int score);

  /// Beside the heading of the score explanation.
  ///
  /// In en, this message translates to:
  /// **'Six parts add. Red flags subtract.'**
  String get whyNote;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get partBudget;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get partSkills;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get partClient;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Clarity'**
  String get partClarity;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get partTiming;

  /// Part of the score.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get partRelationship;

  /// A row that subtracts.
  ///
  /// In en, this message translates to:
  /// **'Red flag'**
  String get redFlag;

  /// Row shown when there are none.
  ///
  /// In en, this message translates to:
  /// **'Red flags'**
  String get redFlags;

  /// No red flags.
  ///
  /// In en, this message translates to:
  /// **'None found'**
  String get noneFound;

  /// Row that caps the score.
  ///
  /// In en, this message translates to:
  /// **'Deal-breaker'**
  String get dealBreaker;

  /// Value of the deal-breaker row.
  ///
  /// In en, this message translates to:
  /// **'Capped at 20'**
  String get cappedAt;

  /// Last row of the score explanation.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get total;

  /// Notice on a marketplace lead.
  ///
  /// In en, this message translates to:
  /// **'You submit this one yourself'**
  String get marketplaceTitle;

  /// Notice on a marketplace lead.
  ///
  /// In en, this message translates to:
  /// **'Tapish never posts or sends messages on {name}. Keep messages and payment there too.'**
  String marketplaceText(String name);

  /// Notice on a lead.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get duplicateTitle;

  /// Notice on a lead.
  ///
  /// In en, this message translates to:
  /// **'The same sender as \"{title}\".'**
  String duplicateText(String title);

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get stageNew;

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get stageContacted;

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'Proposal sent'**
  String get stageProposalSent;

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'Negotiating'**
  String get stageNegotiating;

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get stageWon;

  /// Stage.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get stageLost;

  /// Not a stage: put aside.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get stageDismissed;

  /// Screen reader: the stepper.
  ///
  /// In en, this message translates to:
  /// **'Stage: {name}, {step} of 5'**
  String stageSpoken(String name, int step);

  /// Empty pipeline column.
  ///
  /// In en, this message translates to:
  /// **'No leads in this stage.'**
  String get stageEmpty;

  /// Age.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Just now} other{{count} min ago}}'**
  String agoMinutes(int count);

  /// Age.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String agoHours(int count);

  /// Age.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Yesterday} other{{count} days ago}}'**
  String agoDays(int count);

  /// Title of the third pane.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// Button in the third pane.
  ///
  /// In en, this message translates to:
  /// **'Close the side pane'**
  String get closeSidePane;

  /// Unknown address.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist.'**
  String get notFoundTitle;

  /// Unknown address.
  ///
  /// In en, this message translates to:
  /// **'The address may be mistyped, or the page may have moved.'**
  String get notFoundText;

  /// Browser tab.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundWindow;

  /// Button on an unknown address.
  ///
  /// In en, this message translates to:
  /// **'Go to Today'**
  String get goToToday;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get goBack;

  /// Welcome screen, heading.
  ///
  /// In en, this message translates to:
  /// **'Every lead in one place.'**
  String get welcomeHeading;

  /// Welcome screen, under the heading.
  ///
  /// In en, this message translates to:
  /// **'See which leads are worth your time.'**
  String get welcomeLine1;

  /// Welcome screen, under the heading.
  ///
  /// In en, this message translates to:
  /// **'Tapish prepares the proposals, follow-ups and invoices. You approve what goes out.'**
  String get welcomeLine2;

  /// Welcome screen, button.
  ///
  /// In en, this message translates to:
  /// **'Create free account'**
  String get createFree;

  /// Welcome screen, under the button.
  ///
  /// In en, this message translates to:
  /// **'Pro features are free for 21 days. No card needed. After that you stay on the Free plan unless you choose to pay.'**
  String get createFreeLine;

  /// Link, title and button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// Welcome screen without a connection.
  ///
  /// In en, this message translates to:
  /// **'You are offline. You can still try the sample data.'**
  String get welcomeOffline;

  /// Welcome screen of a build without a server.
  ///
  /// In en, this message translates to:
  /// **'This build runs on sample data only. Accounts are not set up in it.'**
  String get welcomeNoBackend;

  /// Why a button is off.
  ///
  /// In en, this message translates to:
  /// **'Needs a connection'**
  String get needsConnection;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get createTitle;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// Under a new password field.
  ///
  /// In en, this message translates to:
  /// **'At least 10 characters.'**
  String get passwordHelp;

  /// Shows the password.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// Hides the password.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Email me a sign-in link instead'**
  String get emailLinkInstead;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get newHere;

  /// Button and link that open the demo.
  ///
  /// In en, this message translates to:
  /// **'Try with sample data'**
  String get trySample;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Email me a sign-in link'**
  String get emailLink;

  /// Sign in: the address needs an account.
  ///
  /// In en, this message translates to:
  /// **'Sign in to open that page.'**
  String get noticePage;

  /// Sign in: after signing out.
  ///
  /// In en, this message translates to:
  /// **'You are signed out.'**
  String get noticeSignedOut;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get emailEmpty;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'This does not look like an email address.'**
  String get emailInvalid;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordEmpty;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters.'**
  String get passwordShort;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'Use 72 characters or fewer.'**
  String get passwordLong;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'This password has appeared in a data leak, so it is not safe. Please choose another.'**
  String get passwordLeaked;

  /// Under a password field.
  ///
  /// In en, this message translates to:
  /// **'Caps Lock is on.'**
  String get capsLock;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'We could not reach Tapish. Check your connection and try again.'**
  String get noServer;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Try again in a few minutes.'**
  String get somethingWrong;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a few minutes and try again.'**
  String get tooMany;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'The email or password is not right. Try again, or use an email link.'**
  String get wrongPassword;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkEmail;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code and a link to {email}. Enter the code here, or open the link on this device. Both work for 15 minutes.'**
  String checkEmailText(String email);

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get code;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get sendAgain;

  /// Button while it is off.
  ///
  /// In en, this message translates to:
  /// **'Send again in {time}'**
  String sendAgainIn(String time);

  /// After sending again.
  ///
  /// In en, this message translates to:
  /// **'We sent a new email.'**
  String get sentAgain;

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get differentEmail;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Check it and try again.'**
  String get codeWrong;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'That code has expired.'**
  String get codeExpired;

  /// Field message.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Ask for a new one.'**
  String get codeCancelled;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get sendNewCode;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'We have sent several emails already. Please wait an hour before asking again.'**
  String get emailLimit;

  /// Only in a build with the sample sign-in.
  ///
  /// In en, this message translates to:
  /// **'This build has no email service. The code is {code}.'**
  String sampleMail(String code);

  /// Under the title, after opening a link.
  ///
  /// In en, this message translates to:
  /// **'Sign in as {email}?'**
  String signInAs(String email);

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'This link has expired or was already used. A link works once and for 15 minutes.'**
  String get linkExpired;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send a new link'**
  String get sendNewLink;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get sendReset;

  /// After sending.
  ///
  /// In en, this message translates to:
  /// **'If there is an account for {email}, we have sent an email with a link to set a new password. The link works for 15 minutes.'**
  String resetSent(String email);

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setPasswordTitle;

  /// Title, for a new account.
  ///
  /// In en, this message translates to:
  /// **'Choose your password'**
  String get choosePasswordTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready. Choose a password to sign in with, or skip this and use an email code each time.'**
  String get choosePasswordText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save and sign in'**
  String get saveAndSignIn;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skip;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send a new reset email'**
  String get sendNewReset;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// Account screen.
  ///
  /// In en, this message translates to:
  /// **'You are signed in as {email}.'**
  String signedInAs(String email);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Screen reader: a button is busy.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get working;

  /// Screen reader, after signing in.
  ///
  /// In en, this message translates to:
  /// **'Opening your workspace…'**
  String get startLoading;

  /// Error with a Try again button.
  ///
  /// In en, this message translates to:
  /// **'We could not load this. Check your connection and try again.'**
  String get couldNotLoad;

  /// Under a field.
  ///
  /// In en, this message translates to:
  /// **'We could not save your change. It is still here.'**
  String get notSaved;

  /// Under a field, after it was stored.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// Characters used in a field.
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit}'**
  String counter(String count, String limit);

  /// After pasting a long text.
  ///
  /// In en, this message translates to:
  /// **'This was longer than {limit} characters. The rest was left out.'**
  String cutText(String limit);

  /// Top of a setup step.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {all}'**
  String stepOf(int n, int all);

  /// Link.
  ///
  /// In en, this message translates to:
  /// **'Skip setup'**
  String get skipSetup;

  /// Button: the step before.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Title of setup step 1.
  ///
  /// In en, this message translates to:
  /// **'What do you do?'**
  String get aboutTitle;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// Label over two choices.
  ///
  /// In en, this message translates to:
  /// **'I work'**
  String get iWork;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'On my own'**
  String get onMyOwn;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'With a team'**
  String get withTeam;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Team or company name'**
  String get teamName;

  /// Under a workspace name that is not allowed.
  ///
  /// In en, this message translates to:
  /// **'Use 2 to 80 letters, digits, spaces and . , & \' - ( )'**
  String get nameRules;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Your role'**
  String get yourRole;

  /// Under the role field.
  ///
  /// In en, this message translates to:
  /// **'For example: Web developer'**
  String get roleHint;

  /// Heading over chips.
  ///
  /// In en, this message translates to:
  /// **'Your skills'**
  String get yourSkills;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Add a skill'**
  String get addSkill;

  /// Under the skills.
  ///
  /// In en, this message translates to:
  /// **'Proposals only mention skills you list here. You can add levels and years later.'**
  String get skillsHelp;

  /// When there are no suggestions.
  ///
  /// In en, this message translates to:
  /// **'Type your skills and press Enter.'**
  String get typeSkills;

  /// Under an add field.
  ///
  /// In en, this message translates to:
  /// **'This is already in your list.'**
  String get alreadyInList;

  /// Under an add field.
  ///
  /// In en, this message translates to:
  /// **'You have reached {limit}. Delete one to add another.'**
  String listFull(int limit);

  /// After removing a chip.
  ///
  /// In en, this message translates to:
  /// **'{name} removed.'**
  String removed(String name);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Screen reader: a chip.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeItem(String name);

  /// Screen reader: a suggested chip.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String addItem(String name);

  /// Opens a closed part.
  ///
  /// In en, this message translates to:
  /// **'More about your work (optional)'**
  String get moreAboutWork;

  /// Heading over chips.
  ///
  /// In en, this message translates to:
  /// **'What you sell'**
  String get whatYouSell;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Add a service'**
  String get addService;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'A link to your work'**
  String get workLink;

  /// Under a link field.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a web address.'**
  String get linkInvalid;

  /// Title of the first link, stored in the profile.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get myWork;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'A sample of your writing'**
  String get writingSample;

  /// Under the writing sample.
  ///
  /// In en, this message translates to:
  /// **'Paste a short proposal or email you wrote yourself. Tapish copies the style, never the facts.'**
  String get writingHelp;

  /// Under the writing sample.
  ///
  /// In en, this message translates to:
  /// **'Add a little more: at least 50 characters.'**
  String get sampleShort;

  /// Name of the first writing sample, stored in the profile.
  ///
  /// In en, this message translates to:
  /// **'My style'**
  String get myStyle;

  /// Title of setup step 2.
  ///
  /// In en, this message translates to:
  /// **'Your rates'**
  String get ratesTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'Tapish uses these to score leads. A job below your minimum loses points. Clients never see them unless you choose to show them.'**
  String get ratesText;

  /// Label over chips.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// Place that lists the other places.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Search currencies'**
  String get searchCurrencies;

  /// Empty search.
  ///
  /// In en, this message translates to:
  /// **'No currency matches.'**
  String get noCurrency;

  /// A row in the list of currencies.
  ///
  /// In en, this message translates to:
  /// **'{code} · {name}'**
  String currencyRow(String code, String name);

  /// After changing the currency.
  ///
  /// In en, this message translates to:
  /// **'The amounts were not converted. Check them.'**
  String get notConverted;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Smallest project you would take'**
  String get minimumProject;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Your hourly rate'**
  String get hourlyRate;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Hours a week you can give to new work'**
  String get weeklyHours;

  /// Under a number field.
  ///
  /// In en, this message translates to:
  /// **'For example {value}'**
  String forExample(String value);

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Your goals (optional)'**
  String get goalsTitle;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'Only people in your workspace see these. They never change a score and never appear in a proposal.'**
  String get goalsText;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Income you are aiming for each month'**
  String get incomeGoal;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Projects you want to win each month'**
  String get projectsGoal;

  /// Under an amount.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount as a number, for example {example}.'**
  String amountNotNumber(String example);

  /// Under an amount.
  ///
  /// In en, this message translates to:
  /// **'{currency} has {n} decimal places.'**
  String amountDecimals(String currency, int n);

  /// Under an amount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero, or leave this empty.'**
  String get amountPositive;

  /// Under an amount.
  ///
  /// In en, this message translates to:
  /// **'Enter {most} or less.'**
  String amountTooLarge(String most);

  /// Under a number.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to {max}.'**
  String numberRange(String max);

  /// Under a number.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to {max}, or leave this empty.'**
  String numberRangeOrEmpty(String max);

  /// Title of setup step 3.
  ///
  /// In en, this message translates to:
  /// **'Where do your leads come from?'**
  String get originsTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'Pick all that apply. Picking a place connects nothing and signs in nowhere.'**
  String get originsText;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'Referrals and past clients'**
  String get originReferrals;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'My website'**
  String get originWebsite;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'Email enquiries'**
  String get originEmail;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'Job boards'**
  String get originBoards;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'Social media'**
  String get originSocial;

  /// A place leads come from.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get originOther;

  /// Field, for another place.
  ///
  /// In en, this message translates to:
  /// **'What is it called?'**
  String get originOtherName;

  /// When a marketplace is picked.
  ///
  /// In en, this message translates to:
  /// **'Leads from a marketplace stay on that marketplace for messages and payment.'**
  String get originsMarketplace;

  /// Button: opens the first unfinished setup step.
  ///
  /// In en, this message translates to:
  /// **'Finish setting up'**
  String get finishSetup;

  /// Browser tab in the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'{screen} · Tapish'**
  String accountWindow(String screen);

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sync;

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Sync problem'**
  String get syncProblem;

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'All changes synced'**
  String get allSynced;

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync ({count})'**
  String waitingToSync(int count);

  /// State of sync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get waitsToSync;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in ran out. Sign in again to sync. Your changes are safe on this device.'**
  String get syncSignIn;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'You are no longer a member of this workspace.'**
  String get syncAccessEnded;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change needs your attention.} other{{count} changes need your attention.}}'**
  String changesNeedYou(int count);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change is waiting.} other{{count} changes are waiting.}}'**
  String changesWait(int count);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change is waiting. It will sync when you\'re back online.} other{{count} changes are waiting. They will sync when you\'re back online.}}'**
  String changesWaitOffline(int count);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Sync didn\'t finish. We\'ll keep trying.'**
  String get syncFailed;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get offlineNow;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Changes will sync when you\'re back.'**
  String get offlineText;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Everything is synced. Last synced: {age}.'**
  String everythingSynced(String age);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Unsynced changes'**
  String get unsyncedChanges;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting. Every change is on the server.'**
  String get nothingWaits;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'This browser may clear saved data if you don\'t visit for a while. A change is safe once it shows as synced.'**
  String get browserMayClear;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'New lead “{title}”'**
  String changeNewLead(String title);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Deleted lead “{title}”'**
  String changeLeadDeleted(String title);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Changes to “{title}”'**
  String changeLead(String title);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Note on “{title}”'**
  String changeNote(String title);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Deleted note on “{title}”'**
  String changeNoteDeleted(String title);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Stage of “{title}”: {stage}'**
  String changeStage(String title, String stage);

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'You no longer have permission to change this.'**
  String get refusedPermission;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'This lead was deleted.'**
  String get refusedDeleted;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept a value in it.'**
  String get refusedValue;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'We tried several times. We\'ll keep trying.'**
  String get triedOften;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get sending;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Copy my text'**
  String get copyText;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Change discarded.'**
  String get changeDiscarded;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Discarded the new lead and 1 change that belonged to it.} other{Discarded the new lead and {count} changes that belonged to it.}}'**
  String leadDiscarded(int count);

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change hasn\'t synced yet} other{{count} changes haven\'t synced yet}}'**
  String signOutTitle(int count);

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'If you sign out now, you lose what has not synced.'**
  String get signOutText;

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'Sync now and sign out'**
  String get syncThenSignOut;

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'See the changes'**
  String get seeChanges;

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sign out and lose 1 change} other{Sign out and lose {count} changes}}'**
  String signOutLose(int count);

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Lose 1 change?} other{Lose {count} changes?}}'**
  String loseTitle(int count);

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone.'**
  String get loseText;

  /// Sign-out check.
  ///
  /// In en, this message translates to:
  /// **'Lose changes and sign out'**
  String get loseConfirm;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Add lead'**
  String get addLead;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Edit lead'**
  String get editLead;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Delete lead'**
  String get deleteLead;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Lead added.'**
  String get leadAdded;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Lead deleted.'**
  String get leadDeleted;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get leadTitle;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'For example: Website for a bakery'**
  String get leadTitleHint;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Add a title for this lead.'**
  String get leadTitleEmpty;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Client name (optional)'**
  String get clientName;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Budget (optional)'**
  String get budgetOptional;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadline;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Clear the date'**
  String get clearDate;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'This date has passed.'**
  String get datePassed;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get linkField;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Keep messages and payment on {name}.'**
  String keepOnMarketplace(String name);

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'What it is about'**
  String get aboutLead;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get moreDetails;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get company;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveChanges;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Discard what you typed?'**
  String get discardTitle;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'It has not been saved.'**
  String get discardText;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Moved to {stage}.'**
  String movedTo(String stage);

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Copy {name}'**
  String copyItem(String name);

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Note deleted.'**
  String get noteDeleted;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'This lead does not exist or was deleted.'**
  String get leadGone;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'No leads yet'**
  String get noLeadsTitle;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Add someone who asked about work, a referral or a post you found. It works offline too.'**
  String get noLeadsText;

  /// Leads: list, form, open lead and its notes.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// Calendar.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// Calendar.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'You changed {what} on two devices. The later one was kept.'**
  String conflictTwoDevices(String what);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'{name} changed {what} after you did. {name}\'s change was kept.'**
  String conflictLost(String name, String what);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'You and {name} both changed {what}. Yours was kept.'**
  String conflictWon(String name, String what);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'the {field} of “{title}”'**
  String conflictField(String field, String title);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'a note on “{title}”'**
  String conflictNote(String title);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'someone else'**
  String get someoneElse;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change} other{{count} changes}} met a change made somewhere else.'**
  String conflictsOpen(int count);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get conflictView;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restore mine'**
  String get restoreMine;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restore {name}\'s'**
  String restoreTheirs(String name);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restore the earlier one'**
  String get restoreEarlier;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restore this value'**
  String get restoreThis;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restored.'**
  String get restored;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Restore lead'**
  String get restoreLead;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'This lead has since been deleted.'**
  String get leadSinceDeleted;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get conflictKept;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get conflictReplaced;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get conflictCurrent;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'{name}, {time}'**
  String conflictBy(String name, String time);

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get emptyValue;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Underlined words were added.'**
  String get addedWords;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Struck words were removed.'**
  String get removedWords;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Changes that met'**
  String get recentConflicts;

  /// A change that met another one: notice and details.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeWord;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'title'**
  String get fieldTitle;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'stage'**
  String get fieldStage;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'link'**
  String get fieldLink;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'description'**
  String get fieldAbout;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'client name'**
  String get fieldClient;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'company'**
  String get fieldCompany;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'email'**
  String get fieldEmail;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'phone'**
  String get fieldPhone;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'budget'**
  String get fieldBudget;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'deadline'**
  String get fieldDeadline;

  /// Name of a field inside "the ... of (title)".
  ///
  /// In en, this message translates to:
  /// **'details'**
  String get fieldOther;

  /// Leads: first opening without a connection.
  ///
  /// In en, this message translates to:
  /// **'Your leads are not on this device yet'**
  String get notLoadedTitle;

  /// Leads: first opening without a connection.
  ///
  /// In en, this message translates to:
  /// **'Connect once to load your workspace. You can already add a lead.'**
  String get notLoadedText;

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sign in again as {email} to sync 1 change that is still on this device.} other{Sign in again as {email} to sync {count} changes that are still on this device.}}'**
  String noticeUnsent(String email, int count);

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This device holds 1 unsynced change from another account} other{This device holds {count} unsynced changes from another account}}'**
  String otherTitle(int count);

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'That account must sync or discard them before you can go on here.'**
  String get otherText;

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'Sign in as that account'**
  String get otherSignIn;

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'Discard their changes'**
  String get discardTheirs;

  /// Changes left on the device.
  ///
  /// In en, this message translates to:
  /// **'They belong to someone else and were never saved anywhere else. This can\'t be undone.'**
  String get otherLoseText;

  /// Sync details.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'A new version is ready.'**
  String get newVersion;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'Your unsynced changes are kept.'**
  String get newVersionText;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'This browser cleared Tapish\'s saved data.'**
  String get storageCleared;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'We\'re loading your workspace again from the server. Everything that had synced is safe. Changes made offline in this browser that never synced are gone.'**
  String get storageClearedText;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'This browser forgets Tapish\'s data when you close it.'**
  String get storageNotKept;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'Stay online so nothing is lost.'**
  String get storageNotKeptText;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'Use Tapish in one tab only.'**
  String get storageOneTab;

  /// Notice above the signed-in app.
  ///
  /// In en, this message translates to:
  /// **'This browser cannot share its data between tabs.'**
  String get storageOneTabText;

  /// Place and title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Group of settings.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get settingsYou;

  /// Group of settings.
  ///
  /// In en, this message translates to:
  /// **'Your work'**
  String get settingsWork;

  /// Group of settings.
  ///
  /// In en, this message translates to:
  /// **'Workspace: {name}'**
  String settingsWorkspace(String name);

  /// Group of settings while the name loads.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspace;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get backToSettings;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Back to Profile'**
  String get backToProfile;

  /// Foot of the settings.
  ///
  /// In en, this message translates to:
  /// **'Tapish {version}'**
  String versionLine(String version);

  /// A value that was not chosen.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// Under Security in the list.
  ///
  /// In en, this message translates to:
  /// **'Password, two-step verification, devices'**
  String get securityLine;

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Region and formats'**
  String get regionFormats;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'How Tapish shows dates, times and numbers to you. This applies on all your devices.'**
  String get regionText;

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Under Appearance in the list.
  ///
  /// In en, this message translates to:
  /// **'Follows your device'**
  String get followsDevice;

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// How much the profile holds.
  ///
  /// In en, this message translates to:
  /// **'{skills, plural, =0{No skills yet} =1{1 skill} other{{skills} skills}}, {services, plural, =0{no services yet} =1{1 service} other{{services} services}}'**
  String profileLine(int skills, int services);

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'This is what Tapish knows about your work. Proposals can only use what is here.'**
  String get profileText;

  /// Part of the profile.
  ///
  /// In en, this message translates to:
  /// **'What you do'**
  String get profileAbout;

  /// Part of the profile.
  ///
  /// In en, this message translates to:
  /// **'Rates and goals'**
  String get profileRates;

  /// Part of the profile.
  ///
  /// In en, this message translates to:
  /// **'Where your leads come from'**
  String get profileSources;

  /// An hourly rate.
  ///
  /// In en, this message translates to:
  /// **'{amount} an hour'**
  String anHour(String amount);

  /// The smallest project.
  ///
  /// In en, this message translates to:
  /// **'projects from {amount}'**
  String fromAmount(String amount);

  /// How many sources of leads.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Not set} =1{1 place} other{{n} places}}'**
  String placesCount(int n);

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Workspace details'**
  String get workspaceDetails;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Workspace name'**
  String get workspaceName;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Default currency'**
  String get defaultCurrency;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'New leads start in this currency. Existing ones do not change.'**
  String get defaultCurrencyHelp;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get timeZone;

  /// Field in a list.
  ///
  /// In en, this message translates to:
  /// **'Search time zones'**
  String get searchZones;

  /// The search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No time zone matches.'**
  String get noZone;

  /// Settings screen.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// Under Data in the list.
  ///
  /// In en, this message translates to:
  /// **'Export or delete'**
  String get dataLine;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'The people you work with in Tapish see this name.'**
  String get nameHelp;

  /// Button and title.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccount;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Confirm it is you'**
  String get confirmTitle;

  /// Dialog.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. Enter it here.'**
  String confirmSent(String email);

  /// Dialog. The action is one of the two texts below.
  ///
  /// In en, this message translates to:
  /// **'This is needed to {action}.'**
  String confirmWhy(String action);

  /// End of the sentence that says what a code is for.
  ///
  /// In en, this message translates to:
  /// **'change your password'**
  String get toChangePassword;

  /// End of the sentence that says what a code is for.
  ///
  /// In en, this message translates to:
  /// **'delete your account'**
  String get toDeleteAccount;

  /// Security screen.
  ///
  /// In en, this message translates to:
  /// **'Set a password or change the one you have. Every other device is then signed out.'**
  String get passwordText;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Your password is changed.'**
  String get passwordChanged;

  /// Security screen, heading.
  ///
  /// In en, this message translates to:
  /// **'Signed-in devices'**
  String get devices;

  /// Security screen.
  ///
  /// In en, this message translates to:
  /// **'If you lost a device, or see something you do not recognise, sign out everywhere else and change your password.'**
  String get devicesText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Sign out on all other devices'**
  String get signOutOthers;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Every other device is signed out.'**
  String get othersSignedOut;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// On a phone.
  ///
  /// In en, this message translates to:
  /// **'Tapish follows the text size set on your device. To make text larger or smaller, change it in your device\'s display settings.'**
  String get textSizeDevice;

  /// On the web.
  ///
  /// In en, this message translates to:
  /// **'Tapish follows your browser\'s text size and zoom.'**
  String get textSizeWeb;

  /// Shows the current size.
  ///
  /// In en, this message translates to:
  /// **'This is how text in Tapish looks now.'**
  String get textSizeSample;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get motion;

  /// Appearance screen.
  ///
  /// In en, this message translates to:
  /// **'Tapish follows your device\'s “reduce motion” setting.'**
  String get motionText;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// Field in a list.
  ///
  /// In en, this message translates to:
  /// **'Search countries and regions'**
  String get searchRegions;

  /// The search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No country or region matches.'**
  String get noRegion;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get dateFormat;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Clock'**
  String get clock;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Number format'**
  String get numberFormat;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'First day of the week'**
  String get weekStart;

  /// Day.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// Day.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// Day.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// Short message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Formats set to the usual ones for {region}.'**
  String formatsSet(String region);

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// Data screen.
  ///
  /// In en, this message translates to:
  /// **'Take everything with you. The workspace is a ZIP file with tables for a spreadsheet and complete JSON files. The account file has your name, email, settings and workspaces.'**
  String get exportText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Export this workspace'**
  String get exportWorkspace;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Export my account data'**
  String get exportAccount;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'The export could not be finished. Nothing is wrong with your data. Try again.'**
  String get exportFailed;

  /// Data screen.
  ///
  /// In en, this message translates to:
  /// **'Your account and your workspace are deleted for good after 30 days. Until then you can sign in and keep them.'**
  String get deleteLine;

  /// Dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteTitle;

  /// Dialog.
  ///
  /// In en, this message translates to:
  /// **'Your account and the workspace {workspace}, with every lead and note in it, close now on all your devices. Changes that have not synced are lost. For 30 days you can sign in and choose “Keep my account”. After that everything is deleted for good.'**
  String deleteText(String workspace);

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Your account was not deleted. Try again.'**
  String get deleteFailed;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Other people work in your workspace. Give it to one of them or remove them first.'**
  String get deleteHasPeople;

  /// Sign in: after asking to delete the account.
  ///
  /// In en, this message translates to:
  /// **'Your account will be deleted in 30 days. Sign in before then to keep it.'**
  String get noticeDeleting;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Keep your account?'**
  String get keepTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'This account is set to be deleted on {date}.'**
  String keepText(String date);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get keepAccount;

  /// Points of one part of the score, and the most it could give.
  ///
  /// In en, this message translates to:
  /// **'+{points} of {most}'**
  String pointsOf(int points, int most);

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget at or above your target'**
  String get reasonBudgetAtTarget;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget above your minimum'**
  String get reasonBudgetAboveMinimum;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget below your minimum'**
  String get reasonBudgetBelowMinimum;

  /// Reason for a score, and a red flag.
  ///
  /// In en, this message translates to:
  /// **'Budget far below your minimum'**
  String get reasonBudgetFarBelow;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget not confirmed'**
  String get reasonBudgetNotConfirmed;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget not stated'**
  String get reasonBudgetNotStated;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'No minimum set'**
  String get reasonBudgetNoMinimum;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Budget could not be compared'**
  String get reasonBudgetNotCompared;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{The skill matches} other{All {n} skills match}}'**
  String reasonSkillsAll(int n);

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{m} of {n} skills match'**
  String reasonSkillsSome(int m, int n);

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{The skill does not match} other{None of the {n} skills match}}'**
  String reasonSkillsNone(int n);

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Skills not stated'**
  String get reasonSkillsNotStated;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Add your skills to compare'**
  String get reasonSkillsNoProfile;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Strong client history'**
  String get reasonClientStrong;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Mixed client signals'**
  String get reasonClientMixed;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Weak client signals'**
  String get reasonClientWeak;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Client details not stated'**
  String get reasonClientNotStated;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Clear scope'**
  String get reasonClarityClear;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Partly clear scope'**
  String get reasonClarityPartly;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Unclear scope'**
  String get reasonClarityUnclear;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'No description to judge'**
  String get reasonClarityNoText;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Fresh and open'**
  String get reasonTimingFresh;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Timing is fair'**
  String get reasonTimingFair;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Late or crowded'**
  String get reasonTimingLate;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Past client with an overdue invoice'**
  String get reasonOverdue;

  /// Reason for a score, and how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'Past client'**
  String get reasonPastClient;

  /// Reason for a score, and how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'Referral'**
  String get reasonReferral;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'You know this client'**
  String get reasonKnown;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'They contacted you'**
  String get reasonContactedMe;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'They invited you'**
  String get reasonInvitedMe;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Public post'**
  String get reasonPublic;

  /// Reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Relationship not stated'**
  String get reasonNotStated;

  /// After a value that is not stated, in the explanation of a score.
  ///
  /// In en, this message translates to:
  /// **'This counts as half.'**
  String get countsHalf;

  /// After a list of values that are not stated.
  ///
  /// In en, this message translates to:
  /// **'Each counts as half.'**
  String get eachCountsHalf;

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{budget} is at or above your target of {target}.'**
  String fullAtTarget(String budget, String target);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{budget} is above your minimum of {least} and below your target of {target}.'**
  String fullAboveMinimum(String budget, String least, String target);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{budget} is below your minimum of {least}.'**
  String fullBelowMinimum(String budget, String least);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{budget} is less than half your minimum of {least}.'**
  String fullFarBelow(String budget, String least);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{budget} is not confirmed, so it was counted as {counted}. Confirm the budget to count it in full.'**
  String fullNotConfirmed(String budget, String counted);

  /// Full reason for a score, beside the name of the part.
  ///
  /// In en, this message translates to:
  /// **'Not stated.'**
  String get fullBudgetNotStated;

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, hourly{You have not set an hourly rate, so the budget was not compared.} other{You have not set a minimum for a project, so the budget was not compared.}}'**
  String fullNoMinimum(String kind);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'The budget is in {currency}, and there is no exchange rate for it on this device, so it was not compared.'**
  String fullNotCompared(String currency);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'You have what is asked for: {list}.'**
  String fullSkillsAll(String list);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'You have {m} of the {n} skills asked for. Missing: {list}.'**
  String fullSkillsSome(int m, int n, String list);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'You have none of the skills asked for: {list}.'**
  String fullSkillsNone(String list);

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'Your profile has no skills yet, so skills were not compared.'**
  String get fullNoProfile;

  /// Added to the reason about skills.
  ///
  /// In en, this message translates to:
  /// **'Mentions your preferred keywords: {list}.'**
  String mentionsKeywords(String list);

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'Payment verified.'**
  String get paymentVerified;

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'Payment not verified.'**
  String get paymentNotVerified;

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No past hires.} =1{1 past hire.} other{{n} past hires.}}'**
  String pastHires(int n);

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'Hire rate {n}%.'**
  String hireRateIs(int n);

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent.'**
  String spentAbout(String amount);

  /// What is known about a client.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating} of 5.'**
  String ratingIs(String rating);

  /// What is not known.
  ///
  /// In en, this message translates to:
  /// **'Not stated: {list}.'**
  String notStatedList(String list);

  /// In a list of what is not stated about a client.
  ///
  /// In en, this message translates to:
  /// **'payment'**
  String get itemPayment;

  /// In a list of what is not stated about a client.
  ///
  /// In en, this message translates to:
  /// **'past hires'**
  String get itemHires;

  /// In a list of what is not stated about a client.
  ///
  /// In en, this message translates to:
  /// **'total spent'**
  String get itemSpent;

  /// In a list of what is not stated about a client.
  ///
  /// In en, this message translates to:
  /// **'rating'**
  String get itemRating;

  /// What a post has.
  ///
  /// In en, this message translates to:
  /// **'Has: {list}.'**
  String hasList(String list);

  /// What a post does not have.
  ///
  /// In en, this message translates to:
  /// **'Missing: {list}.'**
  String missingList(String list);

  /// In a list of what a post has.
  ///
  /// In en, this message translates to:
  /// **'enough detail'**
  String get itemDetail;

  /// In a list of what a post has.
  ///
  /// In en, this message translates to:
  /// **'a budget'**
  String get itemBudget;

  /// In a list of what a post has.
  ///
  /// In en, this message translates to:
  /// **'a deadline'**
  String get itemDeadline;

  /// In a list of what a post has.
  ///
  /// In en, this message translates to:
  /// **'named skills'**
  String get itemSkills;

  /// In a list of what a post has.
  ///
  /// In en, this message translates to:
  /// **'clear deliverables'**
  String get itemDeliverables;

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'There is no description to judge.'**
  String get fullNoText;

  /// In the reason about timing.
  ///
  /// In en, this message translates to:
  /// **'Posted: {when}.'**
  String postedIs(String when);

  /// In the reason about timing.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {when}.'**
  String deadlineIs(String when);

  /// In the reason about timing.
  ///
  /// In en, this message translates to:
  /// **'Applicants so far: {n}.'**
  String applicantsIs(String n);

  /// In place of a value that is not known, inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'not stated'**
  String get notStatedWord;

  /// Full reason for a score.
  ///
  /// In en, this message translates to:
  /// **'You have no link to this client yet.'**
  String get fullPublic;

  /// Red flag, and a deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Asks for free work'**
  String get flagFreeWork;

  /// Red flag.
  ///
  /// In en, this message translates to:
  /// **'Wants to move off {name}'**
  String flagOffMarketplace(String name);

  /// Red flag, in the list of rules.
  ///
  /// In en, this message translates to:
  /// **'Wants to move off the marketplace'**
  String get flagOffAny;

  /// Red flag.
  ///
  /// In en, this message translates to:
  /// **'Deadline too close'**
  String get flagDeadline;

  /// Red flag.
  ///
  /// In en, this message translates to:
  /// **'Very little detail'**
  String get flagLittle;

  /// Red flag.
  ///
  /// In en, this message translates to:
  /// **'Contains instructions aimed at AI tools'**
  String get flagAi;

  /// Red flag.
  ///
  /// In en, this message translates to:
  /// **'Suspicious payment method'**
  String get flagPayment;

  /// A red flag with the words that caused it.
  ///
  /// In en, this message translates to:
  /// **'{name}: “{quote}”'**
  String flagQuote(String name, String quote);

  /// A red flag with its number.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Deadline too close: it is today.} =1{Deadline too close: 1 day left.} other{Deadline too close: {n} days left.}}'**
  String flagDeadlineText(int n);

  /// Button that clears a red flag.
  ///
  /// In en, this message translates to:
  /// **'Not a problem'**
  String get notProblem;

  /// A cleared red flag.
  ///
  /// In en, this message translates to:
  /// **'{name}. You said this is not a problem.'**
  String flagCleared(String name);

  /// Button that counts a cleared red flag again.
  ///
  /// In en, this message translates to:
  /// **'Count it again'**
  String get bringFlagBack;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Budget is below my minimum'**
  String get breakBelow;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Hourly work'**
  String get breakHourly;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Fixed-price work'**
  String get breakFixed;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Client’s payment method is not verified'**
  String get breakPayment;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Contains one of my blocked keywords'**
  String get breakKeyword;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Client is in a country on my list'**
  String get breakCountry;

  /// Deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Deadline has passed'**
  String get breakPassed;

  /// Reason for a low score.
  ///
  /// In en, this message translates to:
  /// **'Deal-breaker: {name}'**
  String dealBreakerIs(String name);

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'What holds this score back'**
  String get holdsBack;

  /// When there is no large loss.
  ///
  /// In en, this message translates to:
  /// **'Nothing important is holding this lead back.'**
  String get nothingHoldsBack;

  /// One thing that keeps a score down.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 point} other{{n} points}}: {what}.'**
  String lostPoints(int n, String what);

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Add the budget if you know it.'**
  String get adviceBudget;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Check the budget, then tap “Confirm budget”.'**
  String get adviceConfirm;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Set your minimum in your rates.'**
  String get adviceMinimum;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Add the skills this work needs.'**
  String get adviceSkills;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Add your skills to your profile.'**
  String get adviceProfile;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Add what you know about the client.'**
  String get adviceClient;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Say how you know this client.'**
  String get adviceRelationship;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'Add a short description.'**
  String get adviceDescription;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'If this is not a problem here, tap “Not a problem”.'**
  String get adviceFlag;

  /// What the user can do about a loss of points.
  ///
  /// In en, this message translates to:
  /// **'This comes from your own rules. You can change them in Scoring rules.'**
  String get adviceBreaker;

  /// Name of a screen.
  ///
  /// In en, this message translates to:
  /// **'Scoring rules'**
  String get scoringRules;

  /// How a score adds up.
  ///
  /// In en, this message translates to:
  /// **'{parts} from the six parts, minus {flags} for red flags.'**
  String sumFlags(int parts, int flags);

  /// A budget with two amounts.
  ///
  /// In en, this message translates to:
  /// **'{low} to {high}'**
  String amountRange(String low, String high);

  /// Title of the menu to add a lead.
  ///
  /// In en, this message translates to:
  /// **'Add a lead'**
  String get addLeadTitle;

  /// In the menu to add a lead.
  ///
  /// In en, this message translates to:
  /// **'Share or paste any job post or enquiry.'**
  String get addLeadText;

  /// Way to add a lead, and title of its screen.
  ///
  /// In en, this message translates to:
  /// **'Paste a lead'**
  String get pasteLead;

  /// Help for a way to add a lead.
  ///
  /// In en, this message translates to:
  /// **'A job post, a message or an email. Tapish reads the budget, skills and dates.'**
  String get pasteLeadHelp;

  /// Way to add a lead.
  ///
  /// In en, this message translates to:
  /// **'Type a lead'**
  String get typeLead;

  /// Help for a way to add a lead.
  ///
  /// In en, this message translates to:
  /// **'For work you heard about in person or by phone.'**
  String get typeLeadHelp;

  /// Label of the large text field.
  ///
  /// In en, this message translates to:
  /// **'Paste the job post, message or email here'**
  String get pasteHint;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get pasteButton;

  /// The clipboard holds no text.
  ///
  /// In en, this message translates to:
  /// **'There is no text to paste.'**
  String get clipboardEmpty;

  /// Count under a long text.
  ///
  /// In en, this message translates to:
  /// **'{n} of 20,000 characters'**
  String charsOf(String n);

  /// Notice under the text field.
  ///
  /// In en, this message translates to:
  /// **'This text was longer than 20,000 characters. Tapish kept the first 20,000.'**
  String get textCut;

  /// Tick box.
  ///
  /// In en, this message translates to:
  /// **'Stay here to add another'**
  String get stayHere;

  /// Button on a short message: opens the new lead.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openIt;

  /// Title of a lead made from a link only.
  ///
  /// In en, this message translates to:
  /// **'Lead from {site}'**
  String leadFrom(String site);

  /// On a lead that has a link and no text.
  ///
  /// In en, this message translates to:
  /// **'Tapish does not open links. Paste the text of the post, or type the details.'**
  String get linkNotOpened;

  /// Label of a lead with little information.
  ///
  /// In en, this message translates to:
  /// **'Needs details'**
  String get needsDetails;

  /// On a lead with little information.
  ///
  /// In en, this message translates to:
  /// **'Tapish found no budget and no skills in the text. Add what you know, and the score gets better.'**
  String get needsDetailsText;

  /// Text from a site that forbids copying.
  ///
  /// In en, this message translates to:
  /// **'Tapish cannot take content from {site} because its terms forbid it. You can type a lead in your own words.'**
  String refusedSite(String site);

  /// Title of the one-time notice about marketplaces.
  ///
  /// In en, this message translates to:
  /// **'Before you save leads from {site}'**
  String noticeTitle(String site);

  /// One-time notice about marketplaces.
  ///
  /// In en, this message translates to:
  /// **'You are saving text you copied from {site}. Tapish keeps it private to your workspace. It is never shown to other users and never used to train AI. Tapish never logs in to {site}, never reads its pages and never sends anything there.'**
  String noticePrivate(String site);

  /// One-time notice about marketplaces.
  ///
  /// In en, this message translates to:
  /// **'One risk remains. {site}’s terms do not clearly say that copying a post into your own tool is allowed. The choice is yours.'**
  String noticeRisk(String site);

  /// One-time notice about marketplaces.
  ///
  /// In en, this message translates to:
  /// **'Keep all messages and payment with this client on {site}.'**
  String noticeKeep(String site);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'I understand, save the lead'**
  String get noticeAccept;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Don’t save'**
  String get noticeRefuse;

  /// Title of the question about a duplicate.
  ///
  /// In en, this message translates to:
  /// **'You may already have this lead'**
  String get haveLeadTitle;

  /// Where a similar lead is and when it came.
  ///
  /// In en, this message translates to:
  /// **'{stage} · {when}'**
  String haveLeadLine(String stage, String when);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Open existing lead'**
  String get openExisting;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save as new lead'**
  String get saveAsNew;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'How do you know them?'**
  String get howKnow;

  /// Choice: how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'Past client'**
  String get knowPast;

  /// Choice: how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'They contacted me'**
  String get knowContacted;

  /// Choice: how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'They invited me'**
  String get knowInvited;

  /// Choice: how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'I found a public post'**
  String get knowPublic;

  /// Choice: how the user knows a client.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get knowUnsure;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'How it is paid'**
  String get budgetKind;

  /// Kind of budget.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get fixedPrice;

  /// Kind of budget.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get hourly;

  /// Upper end of a budget.
  ///
  /// In en, this message translates to:
  /// **'Up to (optional)'**
  String get budgetUpTo;

  /// Error: the upper end of a budget is below its start.
  ///
  /// In en, this message translates to:
  /// **'This must be more than the first amount.'**
  String get budgetOrder;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Skills it needs'**
  String get skillsNeeded;

  /// Label of a field.
  ///
  /// In en, this message translates to:
  /// **'Add a skill'**
  String get addSkillNeeded;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// Label of a field.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get addTag;

  /// Heading of a group of fields.
  ///
  /// In en, this message translates to:
  /// **'What the post says about the client'**
  String get clientHistory;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Payment method verified'**
  String get paymentField;

  /// Answer.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// Answer.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Past hires'**
  String get hiresField;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get spentField;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Rating, 0 to 5'**
  String get ratingField;

  /// Field of a lead.
  ///
  /// In en, this message translates to:
  /// **'Applicants so far'**
  String get applicantsField;

  /// Error under a field.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get wholeNumber;

  /// Error under a field.
  ///
  /// In en, this message translates to:
  /// **'Enter a rating from 0 to 5, for example {example}.'**
  String ratingWrong(String example);

  /// In place of a value that is not known.
  ///
  /// In en, this message translates to:
  /// **'Not stated'**
  String get notStated;

  /// Mark on a value that Tapish found in the text.
  ///
  /// In en, this message translates to:
  /// **'Read from the text'**
  String get readByRules;

  /// Mark on a budget whose sign several currencies share.
  ///
  /// In en, this message translates to:
  /// **'Currency assumed: {code}'**
  String currencyAssumed(String code);

  /// Mark on a date that can be read two ways.
  ///
  /// In en, this message translates to:
  /// **'Check this date'**
  String get checkDate;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Original text'**
  String get originalText;

  /// Under the heading of the original text.
  ///
  /// In en, this message translates to:
  /// **'Exactly as it came in. Links here do not open.'**
  String get originalHelp;

  /// Button that opens a long text.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// Button that closes a long text.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// Heading of the fields of a lead.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get detailsTitle;

  /// Button that opens the link of a lead.
  ///
  /// In en, this message translates to:
  /// **'Open {site} in your browser'**
  String openSite(String site);

  /// How a lead came in.
  ///
  /// In en, this message translates to:
  /// **'Pasted'**
  String get capturedPasted;

  /// How a lead came in.
  ///
  /// In en, this message translates to:
  /// **'Typed'**
  String get capturedTyped;

  /// How a lead came in.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get capturedShared;

  /// How and when a lead came in, for example: Pasted · 2 h ago.
  ///
  /// In en, this message translates to:
  /// **'{how} · {when}'**
  String addedAgo(String how, String when);

  /// Link under a score.
  ///
  /// In en, this message translates to:
  /// **'Change your scoring rules'**
  String get changeRules;

  /// Order of the leads.
  ///
  /// In en, this message translates to:
  /// **'Highest score first'**
  String get sortScore;

  /// Order of the leads.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// Screen reader: how the leads are sorted.
  ///
  /// In en, this message translates to:
  /// **'Order: {order}. Tap to change.'**
  String sortIs(String order);

  /// Field: the budget that earns full points.
  ///
  /// In en, this message translates to:
  /// **'Target for a project (optional)'**
  String get targetFixedField;

  /// Field: the rate that earns full points.
  ///
  /// In en, this message translates to:
  /// **'Target for an hour (optional)'**
  String get targetHourlyField;

  /// What happens without a target.
  ///
  /// In en, this message translates to:
  /// **'Empty means {amount}.'**
  String targetHelp(String amount);

  /// Under the target when there is no minimum.
  ///
  /// In en, this message translates to:
  /// **'Set your minimum first, so budgets can be compared.'**
  String get targetNoMinimum;

  /// Error under a target.
  ///
  /// In en, this message translates to:
  /// **'Your target must be higher than your minimum.'**
  String get targetTooLow;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Your numbers'**
  String get numbersTitle;

  /// The minimums from the profile.
  ///
  /// In en, this message translates to:
  /// **'Smallest project: {project}. Lowest rate: {rate}.'**
  String numbersText(String project, String rate);

  /// Button to the rates in the profile.
  ///
  /// In en, this message translates to:
  /// **'Change your rates'**
  String get changeRates;

  /// Under the title of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'You decide what makes a good lead. A change counts after you save.'**
  String get rulesText;

  /// Under the name of the scoring rules in the settings list.
  ///
  /// In en, this message translates to:
  /// **'What makes a good lead for you'**
  String get rulesLine;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'What matters most'**
  String get weightsTitle;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'The six parts always add up to 100.'**
  String get weightsText;

  /// Screen reader: a weight.
  ///
  /// In en, this message translates to:
  /// **'{part}, {n} of 100'**
  String weightSpoken(String part, int n);

  /// Button: this weight does not change when another one does.
  ///
  /// In en, this message translates to:
  /// **'Keep {part} as it is'**
  String lockWeight(String part);

  /// Button: this weight changes again when another one does.
  ///
  /// In en, this message translates to:
  /// **'Let {part} change'**
  String unlockWeight(String part);

  /// When a weight cannot move.
  ///
  /// In en, this message translates to:
  /// **'Unlock another part to change this one.'**
  String get allLocked;

  /// Field of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Shortest notice I accept, in days'**
  String get noticeField;

  /// Error under a field.
  ///
  /// In en, this message translates to:
  /// **'Enter a number of days from 0 to 60.'**
  String get noticeWrong;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get keywordsTitle;

  /// List of words.
  ///
  /// In en, this message translates to:
  /// **'Keywords I like'**
  String get preferredTitle;

  /// List of words.
  ///
  /// In en, this message translates to:
  /// **'Keywords I do not want'**
  String get blockedTitle;

  /// Label of a field.
  ///
  /// In en, this message translates to:
  /// **'Add a keyword'**
  String get addKeyword;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Red flags'**
  String get flagsTitle;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Each one takes points away.'**
  String get flagsText;

  /// A red flag with its points.
  ///
  /// In en, this message translates to:
  /// **'{name} (−{points})'**
  String flagChoice(String name, int points);

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Deal-breakers'**
  String get breakersTitle;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'A lead that hits one cannot score above 20.'**
  String get breakersText;

  /// List for a deal-breaker.
  ///
  /// In en, this message translates to:
  /// **'Countries on my list'**
  String get countriesTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a country'**
  String get addCountry;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'What would change'**
  String get previewTitle;

  /// Result of new scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Your last {n, plural, =1{lead} other{{n} leads}}: {up} would move up a band, {down} would move down, {same} would stay.'**
  String previewText(int n, int up, int down, int same);

  /// When there is no lead to try the rules on.
  ///
  /// In en, this message translates to:
  /// **'Add a lead to see what your rules do.'**
  String get previewEmpty;

  /// Screen reader: a score with two sets of rules.
  ///
  /// In en, this message translates to:
  /// **'Now {before}, then {after}'**
  String previewRow(int before, int after);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save rules'**
  String get saveRules;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get resetRules;

  /// After saving the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Rules saved. {n, plural, =1{1 lead} other{{n} leads}} scored again.'**
  String rulesSaved(int n);

  /// When two people save rules at the same time.
  ///
  /// In en, this message translates to:
  /// **'Someone else changed the rules while you were editing. Their version is saved now. Save again to replace it with yours.'**
  String get rulesTaken;

  /// When the rules cannot be saved now.
  ///
  /// In en, this message translates to:
  /// **'Your changes are kept on this screen. Save when you are back online.'**
  String get rulesOffline;

  /// State of a form.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChanges;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions'**
  String get rulesHistory;

  /// An earlier version of the rules.
  ///
  /// In en, this message translates to:
  /// **'Version {n}, {when}'**
  String rulesVersion(int n, String when);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Use this version'**
  String get useVersion;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Show earlier versions'**
  String get showVersions;

  /// Part of the scoring rules.
  ///
  /// In en, this message translates to:
  /// **'Skills come from your profile: {list}'**
  String yourSkillsAre(String list);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Change your skills'**
  String get changeSkills;

  /// In place of an empty list.
  ///
  /// In en, this message translates to:
  /// **'none yet'**
  String get noneYet;

  /// Name of a field in the middle of a sentence about a change.
  ///
  /// In en, this message translates to:
  /// **'skills'**
  String get fieldSkills;

  /// Name of a field in the middle of a sentence about a change.
  ///
  /// In en, this message translates to:
  /// **'tags'**
  String get fieldTags;

  /// Name of a field in the middle of a sentence about a change.
  ///
  /// In en, this message translates to:
  /// **'relationship'**
  String get fieldRelationship;

  /// Name of a field in the middle of a sentence about a change.
  ///
  /// In en, this message translates to:
  /// **'country'**
  String get fieldCountry;

  /// The browser of the device did not open.
  ///
  /// In en, this message translates to:
  /// **'This link could not be opened.'**
  String get linkNotShown;

  /// Chip beside a weight: it does not change when another one does.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keepWord;

  /// Draft length: 60 to 120 words
  ///
  /// In en, this message translates to:
  /// **'Short reply'**
  String get lengthShort;

  /// Draft length: 150 to 250 words
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get lengthStandard;

  /// Draft length: 300 to 500 words
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get lengthDetailed;

  /// A draft length with its range
  ///
  /// In en, this message translates to:
  /// **'{length} ({least} to {most} words)'**
  String lengthRange(String length, int least, int most);

  /// An angle for a proposal
  ///
  /// In en, this message translates to:
  /// **'Their problem'**
  String get angleProblem;

  /// What the angle does
  ///
  /// In en, this message translates to:
  /// **'Leads with what the client needs solved.'**
  String get angleProblemText;

  /// An angle for a proposal
  ///
  /// In en, this message translates to:
  /// **'Similar work'**
  String get angleSimilar;

  /// What the angle does
  ///
  /// In en, this message translates to:
  /// **'Leads with a result from your profile that is close to this job.'**
  String get angleSimilarText;

  /// An angle for a proposal
  ///
  /// In en, this message translates to:
  /// **'A sharp question'**
  String get angleQuestion;

  /// What the angle does
  ///
  /// In en, this message translates to:
  /// **'Leads with a question that shows you read the post.'**
  String get angleQuestionText;

  /// An angle for a proposal
  ///
  /// In en, this message translates to:
  /// **'A clear plan'**
  String get anglePlan;

  /// What the angle does
  ///
  /// In en, this message translates to:
  /// **'Leads with the steps you would take.'**
  String get anglePlanText;

  /// A writing tone
  ///
  /// In en, this message translates to:
  /// **'Plain and direct'**
  String get toneDirect;

  /// A writing tone
  ///
  /// In en, this message translates to:
  /// **'Warm and friendly'**
  String get toneWarm;

  /// A writing tone
  ///
  /// In en, this message translates to:
  /// **'Formal'**
  String get toneFormal;

  /// A tone copied from the person's writing sample
  ///
  /// In en, this message translates to:
  /// **'Like “{name}”'**
  String toneLike(String name);

  /// Shown when the profile has no writing sample
  ///
  /// In en, this message translates to:
  /// **'Add a sample of your own writing to get drafts that sound like you.'**
  String get toneAddSample;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'AI draft'**
  String get madeAi;

  /// How a version was made: by Autopilot
  ///
  /// In en, this message translates to:
  /// **'AI draft, written for you'**
  String get madeAiForYou;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'AI change'**
  String get madeAiChange;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'Edited by hand'**
  String get madePerson;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'From a template'**
  String get madeTemplate;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'Opening swapped'**
  String get madeOpening;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'Rewritten as {angle}'**
  String madeRewritten(String angle);

  /// How a version was made, when its number is not known
  ///
  /// In en, this message translates to:
  /// **'Restored from an earlier version'**
  String get madeRestored;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'Restored from version {number}'**
  String madeRestoredFrom(int number);

  /// How a version was made: the person stopped the AI
  ///
  /// In en, this message translates to:
  /// **'Stopped early'**
  String get madeStopped;

  /// How a version was made: by the device, in Demo Mode
  ///
  /// In en, this message translates to:
  /// **'Sample draft'**
  String get madeSample;

  /// How a version was made
  ///
  /// In en, this message translates to:
  /// **'Other copy kept after a conflict'**
  String get madeKept;

  /// How a version was made: the text the person submitted
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get madeSubmitted;

  /// Label under text the AI wrote
  ///
  /// In en, this message translates to:
  /// **'AI draft'**
  String get labelAi;

  /// Label under text Autopilot asked the AI for
  ///
  /// In en, this message translates to:
  /// **'AI draft, written for you'**
  String get labelAiForYou;

  /// Label under text a person changed
  ///
  /// In en, this message translates to:
  /// **'Edited by you'**
  String get labelPerson;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get claimSkill;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get claimExperience;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Past client'**
  String get claimClient;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get claimResult;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get claimNumber;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Qualification'**
  String get claimQualification;

  /// Kind of claim
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get claimRate;

  /// Status of a claim
  ///
  /// In en, this message translates to:
  /// **'From your profile'**
  String get fromProfile;

  /// Status of a claim
  ///
  /// In en, this message translates to:
  /// **'From your profile: {fact}'**
  String fromProfileFact(String fact);

  /// Status of a claim
  ///
  /// In en, this message translates to:
  /// **'Not in your profile'**
  String get notInProfile;

  /// Status of a claim
  ///
  /// In en, this message translates to:
  /// **'In your profile, but not ticked for this draft'**
  String get notTicked;

  /// Status of a sentence
  ///
  /// In en, this message translates to:
  /// **'This matches an instruction in the lead'**
  String get matchesInstruction;

  /// A rate fact
  ///
  /// In en, this message translates to:
  /// **'{amount} an hour'**
  String factHourly(String amount);

  /// A smallest project fact
  ///
  /// In en, this message translates to:
  /// **'Projects from {amount}'**
  String factMinimum(String amount);

  /// An experience fact
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year of experience} other{{count} years of experience}}'**
  String factYears(int count);

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'You are offline. AI drafting and the claims check need a connection. You can still read, edit and copy.'**
  String get aiOffline;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'AI is paused'**
  String get aiPausedTitle;

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'AI is paused for a short while so we can fix a problem. Everything else in Tapish keeps working.'**
  String get aiPaused;

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'AI is paused for this workspace until {day}. It reached the safety budget we set for AI use each month. Everything else in Tapish keeps working.'**
  String aiBudget(String day);

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'AI is paused for everyone right now. We reached our own monthly AI budget and are working on it. Everything else in Tapish keeps working.'**
  String get aiProductBudget;

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'AI isn’t available right now. Try again in a few minutes. Everything else in Tapish keeps working.'**
  String get aiOutage;

  /// Why the AI is off
  ///
  /// In en, this message translates to:
  /// **'AI drafting is not available right now. Nothing was taken from your monthly drafts. You can write by hand, start from a template or add snippets.'**
  String get aiNotHere;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'No AI drafts left this month'**
  String get aiLimitTitle;

  /// The monthly limit is reached
  ///
  /// In en, this message translates to:
  /// **'You have used all {most} AI drafts for this month. You get {most} more on {day}. You can still write by hand, start from a template or add snippets.'**
  String aiLimit(String most, String day);

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'Your profile has no skills or services yet'**
  String get profileThin;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'A draft would have nothing true to say about you. Add at least one first.'**
  String get profileThinText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'This lead has almost no text'**
  String get leadShort;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Add what the client asked for, so the draft can answer it.'**
  String get leadShortText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'{board} does not let its text be read by AI'**
  String boardNoAi(String board);

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Add your own points. A draft is then built from them and your profile.'**
  String get boardNoAiText;

  /// Stands for a job site whose name is not known
  ///
  /// In en, this message translates to:
  /// **'This site'**
  String get thisSite;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'That was a lot of requests in a short time'**
  String get tooFast;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Wait a few seconds and try again.'**
  String get tooFastText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'A draft is already being written for this lead'**
  String get alreadyWriting;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'It will appear here when it is ready.'**
  String get alreadyWritingText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'The AI did not write a draft for this lead'**
  String get aiRefused;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Nothing was taken from your monthly drafts. You can write it yourself or start from a template.'**
  String get aiRefusedText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get aiLost;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'The draft is still being written on the server. It will appear here when you are back online.'**
  String get aiLostText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'The draft could not be written just now'**
  String get aiFailed;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Nothing was taken from your monthly drafts. Try again, or write it yourself.'**
  String get aiFailedText;

  /// Title of the AI permission
  ///
  /// In en, this message translates to:
  /// **'Turn on AI help?'**
  String get aiAskTitle;

  /// Text of the AI permission
  ///
  /// In en, this message translates to:
  /// **'Tapish can read leads and draft proposals using AI. To do that, the text involved is sent from our server to Anthropic, the company that makes the AI model. It is not used to train AI models. Anthropic keeps it for up to 30 days, then deletes it. Email addresses, phone numbers and street addresses that we can recognise are taken out before the text is sent. Payment details, passwords and signatures are never sent. Nothing AI writes is sent to a client until you have approved that exact text.'**
  String get aiAskText;

  /// Text of the AI permission on a test server that uses Grok
  ///
  /// In en, this message translates to:
  /// **'This is a test version of Tapish. It can read leads and draft proposals using AI. To do that, the text involved is sent from our server to xAI, the company that makes the AI model Grok. xAI may keep it under its own terms, so use made-up leads only. Email addresses, phone numbers and street addresses that we can recognise are taken out before the text is sent. Payment details, passwords and signatures are never sent. Nothing AI writes is sent to a client until you have approved that exact text.'**
  String get aiAskTextGrok;

  /// Opens the AI settings
  ///
  /// In en, this message translates to:
  /// **'See exactly what is sent'**
  String get aiSeeWhat;

  /// Declines an offer for the moment
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn on AI help'**
  String get aiTurnOn;

  /// Settings screen
  ///
  /// In en, this message translates to:
  /// **'AI help'**
  String get aiSettings;

  /// Under the title of the AI settings
  ///
  /// In en, this message translates to:
  /// **'What AI may do for you, and what it is told.'**
  String get aiSettingsText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'AI is in test mode on this server'**
  String get aiTestMode;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Results are simulated. Nothing is sent to an AI provider.'**
  String get aiTestModeText;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'AI help for me'**
  String get aiForMe;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Allow AI help in this workspace'**
  String get aiForWorkspace;

  /// Heading over the use of AI
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get aiThisMonth;

  /// When the monthly use starts again
  ///
  /// In en, this message translates to:
  /// **'Resets on {day}.'**
  String aiResets(String day);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load your AI use.'**
  String get aiUseFailed;

  /// Meter of AI use
  ///
  /// In en, this message translates to:
  /// **'Proposal drafts'**
  String get meterDrafts;

  /// Meter of AI use
  ///
  /// In en, this message translates to:
  /// **'Lead readings'**
  String get meterReadings;

  /// How much of a limit is used
  ///
  /// In en, this message translates to:
  /// **'{used} of {most}'**
  String usedOf(String used, String most);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What is sent to the AI provider'**
  String get aiSent;

  /// Listed under what is sent
  ///
  /// In en, this message translates to:
  /// **'The title, the text, the budget and the deadline of the lead you ask about'**
  String get aiSentLead;

  /// Listed under what is sent
  ///
  /// In en, this message translates to:
  /// **'The profile facts ticked in the brief: skills, services, results and rates'**
  String get aiSentProfile;

  /// Listed under what is sent
  ///
  /// In en, this message translates to:
  /// **'Your writing sample, when the draft should sound like you'**
  String get aiSentSample;

  /// Listed under what is sent
  ///
  /// In en, this message translates to:
  /// **'Your points for the draft and what you ask to have changed'**
  String get aiSentAsk;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What is never sent'**
  String get aiNeverSent;

  /// Listed under what is never sent
  ///
  /// In en, this message translates to:
  /// **'Email addresses, phone numbers and street addresses that we can recognise'**
  String get aiNeverContact;

  /// Listed under what is never sent
  ///
  /// In en, this message translates to:
  /// **'Your notes, your password and your sign-in details'**
  String get aiNeverPrivate;

  /// Listed under what is never sent
  ///
  /// In en, this message translates to:
  /// **'Payment details and signatures'**
  String get aiNeverPayment;

  /// Small print of the AI settings
  ///
  /// In en, this message translates to:
  /// **'We take out the email addresses, phone numbers and street addresses we can recognise before text is sent. One written in an unusual way can be missed.'**
  String get aiMissed;

  /// Names the AI provider
  ///
  /// In en, this message translates to:
  /// **'AI by Anthropic (Claude)'**
  String get aiMaker;

  /// Names the AI provider of a test server
  ///
  /// In en, this message translates to:
  /// **'AI by xAI (Grok), for tests'**
  String get aiMakerGrok;

  /// Button and dialog title
  ///
  /// In en, this message translates to:
  /// **'Ask for changes'**
  String get askChanges;

  /// Says what an AI change covers
  ///
  /// In en, this message translates to:
  /// **'This will change the whole draft.'**
  String get changesAll;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'What to change'**
  String get whatToChange;

  /// Hint in a field
  ///
  /// In en, this message translates to:
  /// **'Say what to change, in your own words.'**
  String get sayWhatToChange;

  /// A quick choice for an AI change
  ///
  /// In en, this message translates to:
  /// **'Shorter'**
  String get askShorter;

  /// A quick choice for an AI change
  ///
  /// In en, this message translates to:
  /// **'Warmer'**
  String get askWarmer;

  /// A quick choice for an AI change
  ///
  /// In en, this message translates to:
  /// **'More formal'**
  String get askFormal;

  /// A quick choice for an AI change
  ///
  /// In en, this message translates to:
  /// **'Simpler words'**
  String get askSimpler;

  /// A quick choice for an AI change
  ///
  /// In en, this message translates to:
  /// **'Stronger first line'**
  String get askFirstLine;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Change it'**
  String get changeIt;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'Add to my profile'**
  String get addToProfile;

  /// Button on a claim
  ///
  /// In en, this message translates to:
  /// **'Add to my profile'**
  String get addToMyProfile;

  /// Button in the dialog
  ///
  /// In en, this message translates to:
  /// **'Add to profile'**
  String get addToProfileDo;

  /// Text of the dialog
  ///
  /// In en, this message translates to:
  /// **'Proposals can use anything in your profile. Only add what is true.'**
  String get addToProfileText;

  /// Field: the kind of fact
  ///
  /// In en, this message translates to:
  /// **'Add as'**
  String get addAs;

  /// Kind of profile fact
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get groupService;

  /// Kind of profile fact
  ///
  /// In en, this message translates to:
  /// **'Past result'**
  String get groupResult;

  /// Kind of profile fact and heading
  ///
  /// In en, this message translates to:
  /// **'Sample work'**
  String get groupSampleWork;

  /// Heading over role, years and clients
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get groupAbout;

  /// Heading over rates
  ///
  /// In en, this message translates to:
  /// **'Rates'**
  String get groupRates;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Past results'**
  String get pastResults;

  /// Field: the fact to add
  ///
  /// In en, this message translates to:
  /// **'What is true'**
  String get whatIsTrue;

  /// Tick box that must be ticked
  ///
  /// In en, this message translates to:
  /// **'This is true and I can show it if a client asks.'**
  String get thisIsTrue;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Link (optional)'**
  String get linkOptional;

  /// Error under a rate
  ///
  /// In en, this message translates to:
  /// **'Write the rate as a number, for example 60.'**
  String get rateAsNumber;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The fact was not saved. Try again.'**
  String get factNotSaved;

  /// On a button while something is saved
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get savingWord;

  /// On a button while something is sent
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sendingWord;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'Before you copy'**
  String get beforeCopy;

  /// Warning before copying
  ///
  /// In en, this message translates to:
  /// **'Your own edits were not checked for claims. Read them once more before you submit.'**
  String get notCheckedOwn;

  /// Blanks in a draft
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 blank is still in the text: “{example}”.} other{{count} blanks are still in the text, for example “{example}”.}}'**
  String blanksLeft(int count, String example);

  /// A draft is too long
  ///
  /// In en, this message translates to:
  /// **'This is {count} characters. Your limit is {limit}.'**
  String overLimit(String count, String limit);

  /// Standing line for a marketplace
  ///
  /// In en, this message translates to:
  /// **'Tapish does not log in to {name}, submit proposals or send messages for you.'**
  String neverSubmits(String name);

  /// Standing line for a marketplace
  ///
  /// In en, this message translates to:
  /// **'Check whether the client allows AI-written text. Say so if they ask.'**
  String get checkAiAllowed;

  /// Goes to the first blank
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get showMe;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy anyway'**
  String get copyAnyway;

  /// Asked after the person comes back
  ///
  /// In en, this message translates to:
  /// **'Did you submit it on {name}?'**
  String didYouSubmit(String name);

  /// Under the question
  ///
  /// In en, this message translates to:
  /// **'Tapish copied your proposal. It did not send anything.'**
  String get onlyCopied;

  /// Answer
  ///
  /// In en, this message translates to:
  /// **'Yes, I submitted it'**
  String get yesSubmitted;

  /// Answer
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get notYet;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy again'**
  String get copyAgain;

  /// Menu item and dialog title
  ///
  /// In en, this message translates to:
  /// **'Report a problem with this draft'**
  String get reportDraft;

  /// Reason of a report
  ///
  /// In en, this message translates to:
  /// **'It says something untrue about me'**
  String get reportUntrue;

  /// Reason of a report
  ///
  /// In en, this message translates to:
  /// **'It is offensive or unsafe'**
  String get reportUnsafe;

  /// Reason of a report
  ///
  /// In en, this message translates to:
  /// **'It followed instructions hidden in the lead'**
  String get reportFollowed;

  /// Reason of a report
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportOther;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get reportNote;

  /// Tick box
  ///
  /// In en, this message translates to:
  /// **'Include the draft and the lead text so support can read them.'**
  String get reportTexts;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get sendReport;

  /// After a report
  ///
  /// In en, this message translates to:
  /// **'Thanks. We will look at it.'**
  String get reportThanks;

  /// Empty panel
  ///
  /// In en, this message translates to:
  /// **'Claims appear here once there is a draft.'**
  String get claimsEmpty;

  /// Why claims were not checked
  ///
  /// In en, this message translates to:
  /// **'You are offline.'**
  String get checkOffline;

  /// Why claims were not checked
  ///
  /// In en, this message translates to:
  /// **'The check is paused for a few minutes.'**
  String get checkPaused;

  /// Above the claims when the server has no AI
  ///
  /// In en, this message translates to:
  /// **'Simple check: it finds numbers and names that are not in your profile or the lead. Read the text yourself too.'**
  String get simpleCheck;

  /// Why claims were not checked
  ///
  /// In en, this message translates to:
  /// **'The check is not available right now.'**
  String get checkUnavailable;

  /// Button: checks the claims
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkNow;

  /// While claims are checked
  ///
  /// In en, this message translates to:
  /// **'Checking claims…'**
  String get checkingClaims;

  /// AI text without a check
  ///
  /// In en, this message translates to:
  /// **'Claims could not be checked yet.'**
  String get claimsUnchecked;

  /// AI text without a check
  ///
  /// In en, this message translates to:
  /// **'Tapish checks every AI draft against your profile before you can use it.'**
  String get claimsUncheckedText;

  /// Typed text without a check
  ///
  /// In en, this message translates to:
  /// **'Your own edits were not checked yet.'**
  String get ownNotCheckedYet;

  /// Typed text without a check
  ///
  /// In en, this message translates to:
  /// **'Your own edits were not checked. {reason}'**
  String ownNotChecked(String reason);

  /// In the claims panel of the demo
  ///
  /// In en, this message translates to:
  /// **'Demo Mode uses a simple check on this device.'**
  String get demoCheck;

  /// No claims found
  ///
  /// In en, this message translates to:
  /// **'This draft makes no claims about you. That is fine for a short reply. A relevant result from your profile often helps.'**
  String get noClaims;

  /// All claims are traced or decided
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 claim. It is in your profile.} other{{count} claims. Every claim is in your profile.}}'**
  String allTraced(int count);

  /// Summary of the claims
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 claim} other{{count} claims}} · {traced} from your profile · {open} to decide'**
  String claimsSummary(int count, int traced, int open);

  /// A flag a person closed
  ///
  /// In en, this message translates to:
  /// **'Dismissed by {name}'**
  String dismissedBy(String name);

  /// A flagged sentence the person kept
  ///
  /// In en, this message translates to:
  /// **'Kept by you'**
  String get keptByYou;

  /// A claim added as a fact
  ///
  /// In en, this message translates to:
  /// **'Now in your profile'**
  String get nowInProfile;

  /// Button on a claim
  ///
  /// In en, this message translates to:
  /// **'Allow for this draft'**
  String get allowForDraft;

  /// Button: removes the sentence of a claim
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeWord;

  /// Button: the AI rewrites the sentence
  ///
  /// In en, this message translates to:
  /// **'Rewrite'**
  String get rewriteWord;

  /// Button: goes to the sentence
  ///
  /// In en, this message translates to:
  /// **'Edit it myself'**
  String get editMyself;

  /// Button on a claim
  ///
  /// In en, this message translates to:
  /// **'This is not about my experience'**
  String get notAboutMe;

  /// Checklist: length
  ///
  /// In en, this message translates to:
  /// **'This is {words, plural, =1{1 word} other{{words} words}}. A {length} draft is {least} to {most}.'**
  String lengthOff(int words, String length, int least, int most);

  /// Checklist: length
  ///
  /// In en, this message translates to:
  /// **'Length is right: {length}, {words, plural, =1{1 word} other{{words} words}}.'**
  String lengthRight(String length, int words);

  /// Checklist: first lines
  ///
  /// In en, this message translates to:
  /// **'The opening is about the client’s problem.'**
  String get openingRight;

  /// Checklist: first lines
  ///
  /// In en, this message translates to:
  /// **'The opening talks about you first. Start with what the client needs.'**
  String get openingYou;

  /// Checklist: first lines
  ///
  /// In en, this message translates to:
  /// **'The opening does not mention what the client asked for.'**
  String get openingJob;

  /// Checklist: question
  ///
  /// In en, this message translates to:
  /// **'There is a question for the client.'**
  String get hasQuestion;

  /// Checklist: question
  ///
  /// In en, this message translates to:
  /// **'Add one question. It gives the client a reason to reply.'**
  String get needsQuestion;

  /// Checklist: claims
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 claim needs your decision.} other{{count} claims need your decision.}}'**
  String openClaims(int count);

  /// Checklist: claims
  ///
  /// In en, this message translates to:
  /// **'Claims were not checked.'**
  String get claimsNotChecked;

  /// Checklist: claims
  ///
  /// In en, this message translates to:
  /// **'Every claim is in your profile.'**
  String get everyClaim;

  /// Checklist: claims
  ///
  /// In en, this message translates to:
  /// **'No claim is open.'**
  String get noOpenClaims;

  /// Checklist: claims
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You dismissed 1 flag.} other{You dismissed {count} flags.}}'**
  String dismissedCount(int count);

  /// Checklist: blanks
  ///
  /// In en, this message translates to:
  /// **'No blanks left.'**
  String get noBlanks;

  /// Empty panel
  ///
  /// In en, this message translates to:
  /// **'The checklist appears once there is a draft.'**
  String get checklistEmpty;

  /// Result of a check
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get checkPass;

  /// Result of a check
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get checkFix;

  /// Result of a check
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get checkUnknown;

  /// Empty panel
  ///
  /// In en, this message translates to:
  /// **'Angles appear here with your first draft. You can choose the angle for it in the brief.'**
  String get anglesEmpty;

  /// Empty panel
  ///
  /// In en, this message translates to:
  /// **'These angles belong to an AI draft. Write a draft to see them.'**
  String get anglesByHand;

  /// Top of the angles panel
  ///
  /// In en, this message translates to:
  /// **'One lead, several ways to answer it. Pick the angle that fits this client.'**
  String get anglesIntro;

  /// Marks the angle in use
  ///
  /// In en, this message translates to:
  /// **'In this draft'**
  String get inThisDraft;

  /// Button on an angle
  ///
  /// In en, this message translates to:
  /// **'Use this opening'**
  String get useOpening;

  /// Button on an angle
  ///
  /// In en, this message translates to:
  /// **'Rewrite the draft this way'**
  String get rewriteThisWay;

  /// No angle left
  ///
  /// In en, this message translates to:
  /// **'No other angle is ready for this lead.'**
  String get noOtherAngle;

  /// Why an angle is missing
  ///
  /// In en, this message translates to:
  /// **'Similar work: tick a past result in the brief to use this angle.'**
  String get similarNot;

  /// Why an angle is missing
  ///
  /// In en, this message translates to:
  /// **'A clear plan: not used for a short reply.'**
  String get planNot;

  /// How many AI changes are left
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No AI changes left for this draft} =1{1 AI change left for this draft} other{{count} AI changes left for this draft}}'**
  String changesLeft(int count);

  /// Opens the versions, one for each angle
  ///
  /// In en, this message translates to:
  /// **'Compare in versions'**
  String get compareVersions;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open the brief'**
  String get openBrief;

  /// Search field
  ///
  /// In en, this message translates to:
  /// **'Search snippets'**
  String get searchSnippets;

  /// Search without a result
  ///
  /// In en, this message translates to:
  /// **'No snippets match “{query}”.'**
  String noSnippet(String query);

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No snippets yet. A snippet is a piece of text you use again and again, such as how you run a project or how you take payment.'**
  String get snippetsEmpty;

  /// Button: adds a snippet at the cursor
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get insertWord;

  /// After a snippet was added
  ///
  /// In en, this message translates to:
  /// **'“{name}” added'**
  String snippetAdded(String name);

  /// A snippet is refused
  ///
  /// In en, this message translates to:
  /// **'This snippet does not fit. The draft is near its 10,000 character limit.'**
  String get snippetTooLong;

  /// Button and screen title
  ///
  /// In en, this message translates to:
  /// **'New snippet'**
  String get newSnippet;

  /// Empty panel
  ///
  /// In en, this message translates to:
  /// **'Versions appear here as you write. Every AI draft and every restore is kept.'**
  String get versionsEmpty;

  /// Filter of the versions
  ///
  /// In en, this message translates to:
  /// **'One for each angle'**
  String get oneEachAngle;

  /// A version
  ///
  /// In en, this message translates to:
  /// **'Version {number}'**
  String versionNumber(int number);

  /// Length of a text
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String wordCount(int count);

  /// Length of a text
  ///
  /// In en, this message translates to:
  /// **'{count} characters'**
  String characterCount(String count);

  /// Button: a version may be removed again
  ///
  /// In en, this message translates to:
  /// **'Stop keeping'**
  String get unpinWord;

  /// Bottom of the versions
  ///
  /// In en, this message translates to:
  /// **'Tapish keeps the 50 newest versions and any you keep.'**
  String get versionsKept;

  /// After a restore
  ///
  /// In en, this message translates to:
  /// **'Version restored. The text before it is kept.'**
  String get versionRestored;

  /// Leaves the comparison
  ///
  /// In en, this message translates to:
  /// **'Show the text'**
  String get viewText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Compare with current'**
  String get compareNow;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreWord;

  /// Heading in a comparison
  ///
  /// In en, this message translates to:
  /// **'That version'**
  String get thatVersion;

  /// Heading in a comparison
  ///
  /// In en, this message translates to:
  /// **'The text now'**
  String get textNow;

  /// Panel title
  ///
  /// In en, this message translates to:
  /// **'Brief'**
  String get briefTitle;

  /// Top of the brief
  ///
  /// In en, this message translates to:
  /// **'These choices shape the next draft. They never change the text you have.'**
  String get briefText;

  /// Choice in the brief
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get briefLength;

  /// Field in the brief
  ///
  /// In en, this message translates to:
  /// **'Character limit (optional)'**
  String get briefLimit;

  /// Under the field
  ///
  /// In en, this message translates to:
  /// **'Use this when the box you will paste into has a limit.'**
  String get briefLimitHelp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Use a whole number from 200 to 10,000.'**
  String get briefLimitWrong;

  /// Choice in the brief
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get briefAngle;

  /// Choice in the brief
  ///
  /// In en, this message translates to:
  /// **'Tone'**
  String get briefTone;

  /// Choice in the brief
  ///
  /// In en, this message translates to:
  /// **'Points to make'**
  String get briefPoints;

  /// Choice in the brief
  ///
  /// In en, this message translates to:
  /// **'Profile facts to use'**
  String get briefFacts;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Move “{item}” up'**
  String moveUp(String item);

  /// No more points fit
  ///
  /// In en, this message translates to:
  /// **'6 points is the most a short reply can carry.'**
  String get pointsFull;

  /// Field and button
  ///
  /// In en, this message translates to:
  /// **'Add a point'**
  String get addPoint;

  /// Over suggested points
  ///
  /// In en, this message translates to:
  /// **'Suggested from this lead'**
  String get suggestedPoints;

  /// A suggested point
  ///
  /// In en, this message translates to:
  /// **'Answer: {question}'**
  String pointAnswer(String question);

  /// A suggested point
  ///
  /// In en, this message translates to:
  /// **'Say whether {day} works'**
  String pointDeadline(String day);

  /// A suggested point
  ///
  /// In en, this message translates to:
  /// **'Say what fits in {amount}'**
  String pointBudget(String amount);

  /// Empty list in the brief
  ///
  /// In en, this message translates to:
  /// **'Your profile has no facts yet. A draft can only say what is in your profile.'**
  String get noFacts;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open my profile'**
  String get openProfile;

  /// Search field
  ///
  /// In en, this message translates to:
  /// **'Search facts'**
  String get searchFacts;

  /// Button over a group
  ///
  /// In en, this message translates to:
  /// **'Tick all'**
  String get tickAll;

  /// Button over a group
  ///
  /// In en, this message translates to:
  /// **'Untick all'**
  String get untickAll;

  /// Beside a fact whose words are in the lead
  ///
  /// In en, this message translates to:
  /// **'Matches this lead'**
  String get matchesLead;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Claims'**
  String get panelClaims;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get panelChecklist;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Angles'**
  String get panelAngles;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Snippets'**
  String get panelSnippets;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get panelVersions;

  /// While the studio loads
  ///
  /// In en, this message translates to:
  /// **'Opening the draft…'**
  String get openingDraft;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'This draft has used its 5 AI changes'**
  String get changesUsed;

  /// Dialog text
  ///
  /// In en, this message translates to:
  /// **'One more change uses 1 of your monthly drafts ({left} left).'**
  String changesUsedText(int left);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Use 1 draft'**
  String get useOneDraft;

  /// Dialog title in the demo
  ///
  /// In en, this message translates to:
  /// **'This needs an account'**
  String get needsAccount;

  /// Dialog text in the demo
  ///
  /// In en, this message translates to:
  /// **'Demo Mode builds sample drafts only.'**
  String get needsAccountText;

  /// After a sentence was removed
  ///
  /// In en, this message translates to:
  /// **'Sentence removed'**
  String get sentenceRemoved;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The text could not be copied. Select it and copy it yourself.'**
  String get copyFailed;

  /// After the person says it was submitted
  ///
  /// In en, this message translates to:
  /// **'Marked as submitted'**
  String get markedSubmitted;

  /// Button and dialog title
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get startTemplate;

  /// Text of the dialog
  ///
  /// In en, this message translates to:
  /// **'The text you have now is kept in Versions.'**
  String get templateKeeps;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No reply templates here. Restore the starter set or make your own.'**
  String get noTemplates;

  /// Kind of document where a line begins
  ///
  /// In en, this message translates to:
  /// **'Proposal'**
  String get proposalTitle;

  /// Menu item
  ///
  /// In en, this message translates to:
  /// **'Rewrite this paragraph'**
  String get rewriteParagraph;

  /// Menu item
  ///
  /// In en, this message translates to:
  /// **'Save selection as snippet'**
  String get saveSnippet;

  /// Menu item: goes to the next open claim
  ///
  /// In en, this message translates to:
  /// **'Next flag'**
  String get nextFlag;

  /// Menu item
  ///
  /// In en, this message translates to:
  /// **'I submitted it'**
  String get iSubmitted;

  /// Menu item
  ///
  /// In en, this message translates to:
  /// **'Turn AI on for this lead'**
  String get allowAi;

  /// Menu item: turns AI off for this lead
  ///
  /// In en, this message translates to:
  /// **'The client asked for no AI'**
  String get askedNoAi;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to the lead'**
  String get backToLead;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to the text'**
  String get backToText;

  /// Hint in the editor
  ///
  /// In en, this message translates to:
  /// **'Type or paste your proposal'**
  String get typeProposal;

  /// Name of the editor for a screen reader
  ///
  /// In en, this message translates to:
  /// **'Proposal text'**
  String get proposalText;

  /// The editor is full
  ///
  /// In en, this message translates to:
  /// **'This draft is at the 10,000 character limit.'**
  String get draftFull;

  /// Under a sample draft
  ///
  /// In en, this message translates to:
  /// **'Sample draft. Built on this device from a template and the sample profile. It was not written by AI.'**
  String get sampleLine;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Show what the client wrote'**
  String get showClient;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Hide what the client wrote'**
  String get hideClient;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What the client wrote'**
  String get clientWrote;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'You submit this yourself on {name}'**
  String youSubmit(String name);

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Tapish never submits, bids or sends messages for you. Keep messages and payment on {name}.'**
  String keepOn(String name);

  /// A closed lead
  ///
  /// In en, this message translates to:
  /// **'This lead is marked {stage}. Reopen it to write a new draft.'**
  String leadClosed(String stage);

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'AI drafting is off for this lead'**
  String get aiOffForLead;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'This lead says the client does not want AI-written replies. You can write by hand, start from a template or add snippets.'**
  String get noAiFound;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'The client asked for no AI. You can write by hand, start from a template or add snippets.'**
  String get noAiText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'I read it differently, turn AI on'**
  String get readDifferently;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'This draft was changed on another device'**
  String get changedElsewhere;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Both copies are kept in Versions.'**
  String get changedElsewhereText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewWord;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'This lead contains text written to steer AI tools'**
  String get steeringFound;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Tapish ignored it. Some clients add a line like this to check that a person read the post. Read it, and if you want to follow it, type that part yourself.'**
  String get steeringText;

  /// Button: shows the passage found in the lead
  ///
  /// In en, this message translates to:
  /// **'Show the text'**
  String get showText;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'There are contact details in this draft'**
  String get contactInDraft;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Marketplaces usually do not allow contact details in a proposal. Check the rules of {name}.'**
  String contactInDraftText(String name);

  /// Under the notices
  ///
  /// In en, this message translates to:
  /// **'This lead is very long. The draft used the first 12,000 characters.'**
  String get leadCut;

  /// In the brief line
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no points} =1{1 point} other{{count} points}}'**
  String pointsCount(int count);

  /// In the brief line
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 fact} other{{count} facts}}'**
  String factsCount(int count);

  /// Opens the brief
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeWord;

  /// Under the brief line
  ///
  /// In en, this message translates to:
  /// **'Brief changed. Write again to use it.'**
  String get briefChanged;

  /// Opens the angles
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{See 1 other angle} other{See {count} other angles}}'**
  String otherAngles(int count);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'No draft yet'**
  String get noDraft;

  /// Under the heading
  ///
  /// In en, this message translates to:
  /// **'Tapish can write a first draft from this lead and your profile, or you can write it yourself.'**
  String get noDraftText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Write a draft'**
  String get writeDraft;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Write it myself'**
  String get writeMyself;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Write it again'**
  String get writeAgain;

  /// Progress of a draft
  ///
  /// In en, this message translates to:
  /// **'Reading the lead and your profile'**
  String get stageReading;

  /// Progress of a draft
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get stageWriting;

  /// Progress of a draft
  ///
  /// In en, this message translates to:
  /// **'Checking claims against your profile'**
  String get stageChecking;

  /// Progress of a draft
  ///
  /// In en, this message translates to:
  /// **'Building a sample draft'**
  String get stageSample;

  /// Button: stops the writing
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopWord;

  /// Notice while writing
  ///
  /// In en, this message translates to:
  /// **'This is taking longer than usual.'**
  String get takesLonger;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get keepWaiting;

  /// In place of the AI meter
  ///
  /// In en, this message translates to:
  /// **'Demo Mode: sample drafts only'**
  String get meterDemo;

  /// In place of the AI meter
  ///
  /// In en, this message translates to:
  /// **'AI is in test mode here: sample drafts only'**
  String get meterNoKey;

  /// The AI meter
  ///
  /// In en, this message translates to:
  /// **'{left} of {most} AI drafts left this month'**
  String meterLeft(String left, String most);

  /// Why copying is off
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 claim needs your decision before you can copy.} other{{count} claims need your decision before you can copy.}}'**
  String claimsToDecide(int count);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open Claims'**
  String get openClaimsPanel;

  /// Button for a direct lead
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyProposalText;

  /// Button for a marketplace lead without a link
  ///
  /// In en, this message translates to:
  /// **'Copy proposal'**
  String get copyProposal;

  /// Button for a marketplace lead
  ///
  /// In en, this message translates to:
  /// **'Copy and open the post'**
  String get copyAndOpen;

  /// How many checks pass
  ///
  /// In en, this message translates to:
  /// **'{part} of {all}'**
  String countOf(int part, int all);

  /// Settings screen
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get templates;

  /// Under the settings row
  ///
  /// In en, this message translates to:
  /// **'Replies, snippets and emails'**
  String get templatesLine;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'Text you write once and use again. There is no AI in it.'**
  String get templatesText;

  /// Tab
  ///
  /// In en, this message translates to:
  /// **'Reply templates'**
  String get replyTemplates;

  /// Button and screen title
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get newTemplate;

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get editTemplate;

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Edit snippet'**
  String get editSnippet;

  /// Limit reached
  ///
  /// In en, this message translates to:
  /// **'This workspace has {most} of these, which is the most it can hold. Delete one you no longer use.'**
  String textsFull(int most);

  /// Search field
  ///
  /// In en, this message translates to:
  /// **'Search templates and snippets'**
  String get searchTexts;

  /// Search without a result
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”.'**
  String nothingMatches(String query);

  /// A template that came with Tapish
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get starterWord;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Duplicate “{item}”'**
  String duplicateItem(String item);

  /// Name of a duplicate
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String copyOf(String name);

  /// After a deletion
  ///
  /// In en, this message translates to:
  /// **'“{name}” deleted'**
  String textDeleted(String name);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Restore starter set'**
  String get restoreStarters;

  /// Under the button
  ///
  /// In en, this message translates to:
  /// **'Adds back every starter that was deleted or edited, as a fresh copy. Nothing of yours is changed.'**
  String get restoreStartersText;

  /// After the button
  ///
  /// In en, this message translates to:
  /// **'Starter set restored'**
  String get startersRestored;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to templates'**
  String get backToTemplates;

  /// A template that was deleted
  ///
  /// In en, this message translates to:
  /// **'This text is not here any more.'**
  String get textGone;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameWord;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get nameMissing;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleWord;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give it a title.'**
  String get titleMissing;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textWord;

  /// Under the text of a template
  ///
  /// In en, this message translates to:
  /// **'Put [square brackets] around what you fill in each time, such as [their main goal].'**
  String get blanksHelp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'A snippet needs some text.'**
  String get snippetNeedsText;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'A template needs some text.'**
  String get templateNeedsText;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Add a field'**
  String get addField;

  /// Under the heading
  ///
  /// In en, this message translates to:
  /// **'A field is filled in when you use the text.'**
  String get addFieldText;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fieldMyName;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Your business name'**
  String get fieldBusiness;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Client’s name'**
  String get fieldClientName;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Client’s first name'**
  String get fieldClientFirst;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Client’s company'**
  String get fieldClientCompany;

  /// Name of a value that is filled in.
  ///
  /// In en, this message translates to:
  /// **'Lead title'**
  String get fieldLeadTitle;

  /// A field for a template
  ///
  /// In en, this message translates to:
  /// **'Today’s date'**
  String get fieldToday;

  /// Under a starter
  ///
  /// In en, this message translates to:
  /// **'This is a starter. Your changes make it yours, and the starter set can be restored.'**
  String get starterEdit;

  /// Part of the profile
  ///
  /// In en, this message translates to:
  /// **'Results and clients'**
  String get workProof;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'What a proposal can prove. It never says more than this.'**
  String get workProofText;

  /// Under the profile row
  ///
  /// In en, this message translates to:
  /// **'{results, plural, =0{No results} =1{1 result} other{{results} results}} · {clients, plural, =0{no clients} =1{1 client} other{{clients} clients}}'**
  String workLine(int results, int clients);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Years of experience (optional)'**
  String get yearsField;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Use a whole number from 0 to 60.'**
  String get yearsWrong;

  /// Over the results
  ///
  /// In en, this message translates to:
  /// **'Use real numbers you can show. A proposal repeats them exactly as you type them.'**
  String get resultsText;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No results yet. One real result with a number does more for a proposal than a list of skills.'**
  String get resultsEmpty;

  /// Button and screen title
  ///
  /// In en, this message translates to:
  /// **'Add a result'**
  String get addResult;

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Edit result'**
  String get editResult;

  /// Under the title field
  ///
  /// In en, this message translates to:
  /// **'For example: Rebuilt the checkout for an online shop'**
  String get resultTitleHelp;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'What you did'**
  String get whatYouDid;

  /// Heading over the numbers
  ///
  /// In en, this message translates to:
  /// **'Numbers (up to 3)'**
  String get resultNumbers;

  /// Field, for example Sales
  ///
  /// In en, this message translates to:
  /// **'Number {index}: what it is'**
  String numberLabel(int index);

  /// Field, for example +38%
  ///
  /// In en, this message translates to:
  /// **'Value {index}'**
  String numberValue(int index);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Year (optional)'**
  String get yearOptional;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter a year from 1950 to {year}.'**
  String yearWrong(String year);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Clients you may name'**
  String get clientsToName;

  /// Under the heading
  ///
  /// In en, this message translates to:
  /// **'Only name a client who agreed to it. If you met a client on a marketplace, check its rules first.'**
  String get clientsText;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No clients listed. Proposals will not name or describe any client.'**
  String get clientsEmpty;

  /// Button and screen title
  ///
  /// In en, this message translates to:
  /// **'Add a client'**
  String get addClient;

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Edit client'**
  String get editClient;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Client’s name or company'**
  String get clientNameField;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'How to describe them without the name'**
  String get clientDescribe;

  /// Under the field
  ///
  /// In en, this message translates to:
  /// **'For example: an online shop in the UK'**
  String get clientDescribeHelp;

  /// A client that cannot be described
  ///
  /// In en, this message translates to:
  /// **'Add a description, or this client will not be mentioned.'**
  String get clientNeedsText;

  /// Permission
  ///
  /// In en, this message translates to:
  /// **'I may name them'**
  String get mayName;

  /// Permission
  ///
  /// In en, this message translates to:
  /// **'Describe them, do not name them'**
  String get mayDescribe;

  /// Permission
  ///
  /// In en, this message translates to:
  /// **'Do not mention them'**
  String get mayNot;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to results and clients'**
  String get backToWork;

  /// A setting is on
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onWord;

  /// A setting is off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offWord;

  /// A change that waits to sync
  ///
  /// In en, this message translates to:
  /// **'Proposal for “{title}”'**
  String changeDraft(String title);

  /// A change that waits to sync
  ///
  /// In en, this message translates to:
  /// **'New template: “{title}”'**
  String changeNewText(String title);

  /// A change that waits to sync
  ///
  /// In en, this message translates to:
  /// **'Template: “{title}”'**
  String changeText(String title);

  /// A change that waits to sync
  ///
  /// In en, this message translates to:
  /// **'Template deleted: “{title}”'**
  String changeTextDeleted(String title);

  /// Button: fills the details of a lead from its text
  ///
  /// In en, this message translates to:
  /// **'Read with AI'**
  String get readWithAi;

  /// Under the button
  ///
  /// In en, this message translates to:
  /// **'Fills in what the text says and nobody has filled in yet.'**
  String get readWithAiText;

  /// On the button while the AI reads
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get readingNow;

  /// After the AI read a lead
  ///
  /// In en, this message translates to:
  /// **'The details are filled in from the text. Check them.'**
  String get aiReadDone;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The text could not be read just now. Nothing was counted. Fill in the fields by hand, or try again.'**
  String get aiReadFailed;

  /// The monthly limit is reached
  ///
  /// In en, this message translates to:
  /// **'You have used all {most} AI readings for this month. You get more on {day}.'**
  String readingsUsed(String most, String day);

  /// Why the button is off
  ///
  /// In en, this message translates to:
  /// **'You are offline. AI needs a connection.'**
  String get aiNeedsConnection;

  /// Marks a value the AI took from the text
  ///
  /// In en, this message translates to:
  /// **'Read by AI'**
  String get readByAi;

  /// Button on a lead
  ///
  /// In en, this message translates to:
  /// **'Write a proposal'**
  String get writeProposal;

  /// Navigation and title of the client list
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get clients;

  /// Under the title of Settings in the demo
  ///
  /// In en, this message translates to:
  /// **'Demo settings. Changes stay in the demo.'**
  String get demoSettings;

  /// Title of the task list and of the panel on a lead or client
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// Today: the line under the greeting
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nothing is urgent today.} =1{1 thing needs you today.} other{{n} things need you today.}}'**
  String thingsNeedYou(int n);

  /// Group of tasks past their date
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// Today: heading
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueToday;

  /// Group of tasks, and a choice of date
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// Group of tasks due in the rest of the week
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// Group of tasks
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// Group of tasks without a date, and the choice of none
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// Heading and mark of leads whose snooze ended
  ///
  /// In en, this message translates to:
  /// **'Back from snooze'**
  String get backFromSnooze;

  /// Button on a hot lead on Today
  ///
  /// In en, this message translates to:
  /// **'Draft proposal'**
  String get draftProposal;

  /// Link on Today to the task list
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get allTasks;

  /// Today: link to the leads
  ///
  /// In en, this message translates to:
  /// **'Inbox: {n, plural, =1{1 new lead} other{{n} new leads}}'**
  String inboxMore(int n);

  /// Today: link to the pipeline
  ///
  /// In en, this message translates to:
  /// **'Pipeline: {n} open'**
  String pipelineOpen(int n);

  /// Today, when nothing needs the person
  ///
  /// In en, this message translates to:
  /// **'All clear'**
  String get quietTitle;

  /// Today, when nothing needs the person
  ///
  /// In en, this message translates to:
  /// **'Nothing is overdue, due or hot. New leads and tasks show here.'**
  String get quietText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get addTask;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// Row menu
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get deleteTask;

  /// After deleting
  ///
  /// In en, this message translates to:
  /// **'Task deleted.'**
  String get taskDeleted;

  /// After ticking
  ///
  /// In en, this message translates to:
  /// **'Task done.'**
  String get taskDone;

  /// Field: title of the task
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get taskTitle;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the task a title.'**
  String get taskTitleEmpty;

  /// Hint of the field above the task list
  ///
  /// In en, this message translates to:
  /// **'Type a task and press Enter'**
  String get quickTask;

  /// Empty task list
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get noTasksTitle;

  /// Empty task list
  ///
  /// In en, this message translates to:
  /// **'When you set a next step on a lead, it shows here.'**
  String get noTasksText;

  /// Empty panel on a client
  ///
  /// In en, this message translates to:
  /// **'No tasks here yet.'**
  String get noTasksHere;

  /// Empty panel on a lead
  ///
  /// In en, this message translates to:
  /// **'No next step. What happens next with this lead?'**
  String get noNextStepAsk;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Set next step'**
  String get setNextStep;

  /// Mark on the task that comes next
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get nextStep;

  /// Row menu and switch
  ///
  /// In en, this message translates to:
  /// **'Make this the next step'**
  String get makeNextStep;

  /// After a next step was done
  ///
  /// In en, this message translates to:
  /// **'Next step is now: {title}'**
  String nextStepNow(String title);

  /// Field of a task
  ///
  /// In en, this message translates to:
  /// **'Belongs to'**
  String get belongsTo;

  /// Choice: the task belongs to nothing
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get nothing;

  /// In the picker of what a task belongs to
  ///
  /// In en, this message translates to:
  /// **'Search leads and clients'**
  String get searchRecords;

  /// In the picker
  ///
  /// In en, this message translates to:
  /// **'No lead or client matches.'**
  String get noRecord;

  /// Field of a task
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// Field of a task
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeField;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get noTime;

  /// Field of a task
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatField;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get repeatNever;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get repeatDay;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get repeatWeekday;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get repeatWeek;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get repeatTwoWeeks;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get repeatMonth;

  /// Choice of repeat
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get repeatYear;

  /// Field: last date of a repeating task
  ///
  /// In en, this message translates to:
  /// **'Repeat until'**
  String get repeatUntil;

  /// Mark on a repeating task
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get repeats;

  /// Field of a task and a client
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get taskNotes;

  /// Mark on a task
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Overdue today} =1{Overdue 1 day} other{Overdue {n} days}}'**
  String overdueDays(int n);

  /// A date with a time
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String dayAtTime(String day, String time);

  /// Read aloud for the tick box of a task
  ///
  /// In en, this message translates to:
  /// **'{title}, {state}'**
  String taskSpoken(String title, String state);

  /// Read aloud: the task is done
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get done;

  /// Read aloud: the task is not done
  ///
  /// In en, this message translates to:
  /// **'not done'**
  String get notDone;

  /// Switch above the tasks
  ///
  /// In en, this message translates to:
  /// **'Show done'**
  String get showDone;

  /// On a finished task
  ///
  /// In en, this message translates to:
  /// **'Done {when}'**
  String doneAgo(String when);

  /// On a task that ended with its lead
  ///
  /// In en, this message translates to:
  /// **'Cancelled: lead lost'**
  String get taskCancelled;

  /// Row menu
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get changeDate;

  /// Choice of date
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get nextWeek;

  /// Choice of date
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// Button that opens the menu of a row
  ///
  /// In en, this message translates to:
  /// **'More for {title}'**
  String moreFor(String title);

  /// Dialog after the last task was done
  ///
  /// In en, this message translates to:
  /// **'What is the next step for “{title}”?'**
  String askNextStep(String title);

  /// Choice of a next step
  ///
  /// In en, this message translates to:
  /// **'Follow up in 3 days'**
  String get followUpThree;

  /// Choice of a next step
  ///
  /// In en, this message translates to:
  /// **'Call them'**
  String get callThem;

  /// Choice of a next step
  ///
  /// In en, this message translates to:
  /// **'Send a proposal'**
  String get sendAProposal;

  /// Choice of a next step
  ///
  /// In en, this message translates to:
  /// **'Wait for their reply until…'**
  String get waitReply;

  /// Choice of a next step
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get somethingElse;

  /// Choice, and on a card without one
  ///
  /// In en, this message translates to:
  /// **'No next step'**
  String get noNextStep;

  /// Title of a task that is made
  ///
  /// In en, this message translates to:
  /// **'Follow up with {name}'**
  String taskFollowUp(String name);

  /// Title of a task that is made
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String taskCall(String name);

  /// Title of a task that is made
  ///
  /// In en, this message translates to:
  /// **'Send a proposal to {name}'**
  String taskProposal(String name);

  /// Title of a task that is made
  ///
  /// In en, this message translates to:
  /// **'Check for a reply from {name}'**
  String taskCheckReply(String name);

  /// Way back
  ///
  /// In en, this message translates to:
  /// **'Back to Today'**
  String get backToToday;

  /// Card menu and button on a lead
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get moveTo;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'Move “{title}”'**
  String moveTitle(String title);

  /// The place of a stage in the pipeline
  ///
  /// In en, this message translates to:
  /// **'{n} of {count}'**
  String stagePlace(int n, int count);

  /// The stage a lead is in
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get currentStage;

  /// Choice of stage
  ///
  /// In en, this message translates to:
  /// **'New (back to the inbox)'**
  String get stageNewBack;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'Mark “{title}” as lost'**
  String lostTitle(String title);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Why was it lost?'**
  String get whyLost;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Anything to remember? (optional)'**
  String get lostNote;

  /// Field when the reason is Other
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get lostNoteOther;

  /// In the dialog, when tasks are open
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{This closes 1 open task.} other{This closes {n} open tasks.}}'**
  String lostStops(int n);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Mark as lost'**
  String get markLost;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Marked as lost.'**
  String get markedLost;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'Price too high'**
  String get lostPrice;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'Chose someone else'**
  String get lostSomeoneElse;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'No reply'**
  String get lostNoReply;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'Timing or budget changed'**
  String get lostTiming;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'Not a good fit'**
  String get lostNotAFit;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'Project cancelled'**
  String get lostCancelled;

  /// Reason for a lost lead
  ///
  /// In en, this message translates to:
  /// **'I decided not to go ahead'**
  String get lostDeclined;

  /// Reason for a lost lead, and a way to pay
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherReason;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'You won it'**
  String get wonTitle;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Final value (optional)'**
  String get finalValue;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'What won it? (optional)'**
  String get wonNote;

  /// Field and heading
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get client;

  /// Choice: link the lead to this client
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String useClient(String name);

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Create a new client: {name}'**
  String newClientNamed(String name);

  /// Why a client may be the same
  ///
  /// In en, this message translates to:
  /// **'Same email'**
  String get sameEmail;

  /// Why a client may be the same
  ///
  /// In en, this message translates to:
  /// **'Same phone number'**
  String get samePhone;

  /// Why a client may be the same
  ///
  /// In en, this message translates to:
  /// **'Same name'**
  String get sameName;

  /// Choice: pick from the list
  ///
  /// In en, this message translates to:
  /// **'Another client'**
  String get otherClient;

  /// In the dialog of a marketplace lead
  ///
  /// In en, this message translates to:
  /// **'This lead came from {name}. Keep messages and payment on {name}, as its terms require.'**
  String wonOnMarketplace(String name);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Mark as won'**
  String get markWon;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Marked as won.'**
  String get markedWon;

  /// Empty board
  ///
  /// In en, this message translates to:
  /// **'Nothing in your pipeline yet'**
  String get pipelineEmpty;

  /// Empty board
  ///
  /// In en, this message translates to:
  /// **'A lead moves here when you contact the client or send a proposal.'**
  String get pipelineEmptyText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Go to Leads'**
  String get goToLeads;

  /// Above the board
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// Filter on the board
  ///
  /// In en, this message translates to:
  /// **'{n} with no next step'**
  String noNextStepCount(int n);

  /// Filter on the board
  ///
  /// In en, this message translates to:
  /// **'{n} overdue'**
  String overdueCount(int n);

  /// Filter on the board
  ///
  /// In en, this message translates to:
  /// **'{n} quiet'**
  String quietCount(int n);

  /// Mark on a card
  ///
  /// In en, this message translates to:
  /// **'Quiet {n} days'**
  String quietFor(int n);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Search the pipeline'**
  String get searchPipeline;

  /// Switch on the board
  ///
  /// In en, this message translates to:
  /// **'Show snoozed ({n})'**
  String showSnoozed(int n);

  /// Order of cards
  ///
  /// In en, this message translates to:
  /// **'Next step first'**
  String get sortNextStep;

  /// Order of cards
  ///
  /// In en, this message translates to:
  /// **'Highest value first'**
  String get sortValue;

  /// Order of cards
  ///
  /// In en, this message translates to:
  /// **'Longest in stage first'**
  String get sortInStage;

  /// Order of cards
  ///
  /// In en, this message translates to:
  /// **'Latest activity first'**
  String get sortActivity;

  /// Title of the choice
  ///
  /// In en, this message translates to:
  /// **'Order of cards'**
  String get orderCards;

  /// On a card
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{In stage since today} =1{1 day in stage} other{{n} days in stage}}'**
  String daysInStage(int n);

  /// Under the names Won and Lost
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get lastThirty;

  /// After two totals of a stage
  ///
  /// In en, this message translates to:
  /// **'+{n} more'**
  String moreCurrencies(int n);

  /// On a card
  ///
  /// In en, this message translates to:
  /// **'No client name'**
  String get noClientName;

  /// On a card
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get noValue;

  /// Mark and message
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {when}'**
  String snoozedUntil(String when);

  /// Read aloud when a card is moved with the keyboard
  ///
  /// In en, this message translates to:
  /// **'Picked up {title}. {stage}, {n} of {count}. Use the arrow keys to choose a stage.'**
  String pickedUp(String title, String stage, int n, int count);

  /// Read aloud while a card is moved
  ///
  /// In en, this message translates to:
  /// **'{stage}, {n} of {count}'**
  String overStage(String stage, int n, int count);

  /// Read aloud
  ///
  /// In en, this message translates to:
  /// **'Move cancelled. {title} is still in {stage}.'**
  String moveCancelled(String title, String stage);

  /// Link and title
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get forecast;

  /// Empty forecast
  ///
  /// In en, this message translates to:
  /// **'No open leads with a value yet'**
  String get forecastEmpty;

  /// Empty forecast
  ///
  /// In en, this message translates to:
  /// **'Add a value to a lead to see it here.'**
  String get forecastEmptyText;

  /// Row of the forecast
  ///
  /// In en, this message translates to:
  /// **'Total open'**
  String get totalOpen;

  /// In the forecast
  ///
  /// In en, this message translates to:
  /// **'Weighted: {amount}'**
  String weightedIs(String amount);

  /// Under the forecast
  ///
  /// In en, this message translates to:
  /// **'Weighted = value × the chance you set for the stage. These are your own estimates.'**
  String get weightedNote;

  /// In the forecast
  ///
  /// In en, this message translates to:
  /// **'No chance set'**
  String get noChance;

  /// In the forecast
  ///
  /// In en, this message translates to:
  /// **'{n} without a value, not counted'**
  String withoutValue(int n);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Won this month'**
  String get wonThisMonth;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Won last month'**
  String get wonLastMonth;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'Set chances per stage'**
  String get setChances;

  /// Way back
  ///
  /// In en, this message translates to:
  /// **'Back to Pipeline'**
  String get backToPipeline;

  /// Name of the settings screen
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get pipelineSettings;

  /// Under the name in Settings
  ///
  /// In en, this message translates to:
  /// **'Chances, quiet leads and lost reasons'**
  String get pipelineSettingsLine;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Chance to win, in percent'**
  String get chancesTitle;

  /// Under the heading
  ///
  /// In en, this message translates to:
  /// **'Your own estimates. Leave a stage empty to count nothing for it.'**
  String get chancesText;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 100.'**
  String get chanceWrong;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Mark a lead as quiet after this many days without activity'**
  String get quietField;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 60.'**
  String get quietWrong;

  /// Heading of the list
  ///
  /// In en, this message translates to:
  /// **'Your own lost reasons'**
  String get ownReasons;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Add a reason'**
  String get addReason;

  /// Button on a lead
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snooze;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'Snooze until'**
  String get snoozeUntil;

  /// Button on a snoozed lead
  ///
  /// In en, this message translates to:
  /// **'Wake up now'**
  String get wakeUp;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'In 3 days'**
  String get inThreeDays;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Next Monday'**
  String get nextMonday;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No snoozed leads'**
  String get noSnoozed;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No closed leads'**
  String get noClosed;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No open leads'**
  String get noOpenLeads;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 client} other{{n} clients}}'**
  String clientCount(int n);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Search clients'**
  String get searchClients;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No clients yet'**
  String get noClientsTitle;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'A client is added when you win a lead. You can also add one yourself.'**
  String get noClientsText;

  /// Empty result
  ///
  /// In en, this message translates to:
  /// **'No client matches.'**
  String get noClientMatch;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Show archived ({n})'**
  String showArchived(int n);

  /// On a client
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No open leads} =1{1 open lead} other{{n} open leads}}'**
  String openLeads(int n);

  /// Mark
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// Mark and menu entry
  ///
  /// In en, this message translates to:
  /// **'Do not contact'**
  String get doNotContact;

  /// Mark: they work together on a marketplace
  ///
  /// In en, this message translates to:
  /// **'On {name}'**
  String onMarketplace(String name);

  /// Way back
  ///
  /// In en, this message translates to:
  /// **'Back to Clients'**
  String get backToClients;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'This client does not exist or was deleted.'**
  String get clientGone;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'This client came from {name}'**
  String clientFrom(String name);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Keep messages and payment on {name}, as its terms require.'**
  String clientFromText(String name);

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Stop all contact with {name}?'**
  String stopContactTitle(String name);

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Tapish will not write to anyone at this client. You can still add notes and tasks.'**
  String get stopContactText;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'{name} will not be contacted.'**
  String contactStopped(String name);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Tapish will not write to anyone here. Set {when}.'**
  String noContactText(String when);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Allow contact again'**
  String get allowContact;

  /// Menu entry
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Client archived.'**
  String get clientArchived;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'This client is archived.'**
  String get clientIsArchived;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// Menu entry
  ///
  /// In en, this message translates to:
  /// **'Delete client'**
  String get deleteClient;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Client deleted.'**
  String get clientDeleted;

  /// When it cannot be deleted
  ///
  /// In en, this message translates to:
  /// **'This client has leads. Archive it instead.'**
  String get clientInUse;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get openNow;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get addPerson;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Edit person'**
  String get editPerson;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove person'**
  String get removePerson;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Person removed.'**
  String get personRemoved;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get personName;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get personNameEmpty;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Role (optional)'**
  String get personRole;

  /// Mark and switch
  ///
  /// In en, this message translates to:
  /// **'Primary contact'**
  String get primaryContact;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Send invoices to this person'**
  String get getsInvoices;

  /// Mark
  ///
  /// In en, this message translates to:
  /// **'Invoices go here'**
  String get invoicesHere;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No people yet.'**
  String get noPeople;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'This email is also on “{name}”.'**
  String emailTaken(String name);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the client a name.'**
  String get clientNameEmpty;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get typeCompany;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get typeIndividual;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Company name (optional)'**
  String get companyName;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'First person (optional)'**
  String get firstPerson;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'How they pay'**
  String get howTheyPay;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get payBank;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Payment link'**
  String get payLink;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Through the marketplace'**
  String get payMarketplace;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Payment terms, in days'**
  String get paymentTerms;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'Empty means your usual terms.'**
  String get paymentTermsHelp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 365.'**
  String get paymentTermsWrong;

  /// On a client
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Pays at once} =1{Pays within 1 day} other{Pays within {n} days}}'**
  String paymentTermsIs(int n);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Payment notes'**
  String get paymentNotes;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Hourly rate'**
  String get clientRate;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Billing address'**
  String get billingAddress;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Tax ID'**
  String get taxId;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example a VAT, GST or EIN number. Tapish does not check it.'**
  String get taxIdHelp;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'How we work'**
  String get howWeWork;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Directly'**
  String get workDirect;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'On a marketplace'**
  String get workMarketplace;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Which marketplace?'**
  String get marketplaceName;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the marketplace.'**
  String get marketplaceEmpty;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'You may already have this client'**
  String get mayBeSame;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get addAnyway;

  /// After it
  ///
  /// In en, this message translates to:
  /// **'Client added.'**
  String get clientAdded;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Track record'**
  String get trackRecord;

  /// On a client
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 lead won} other{{n} leads won}}'**
  String leadsWon(int n);

  /// On a client
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 lead lost} other{{n} leads lost}}'**
  String leadsLost(int n);

  /// On a client
  ///
  /// In en, this message translates to:
  /// **'Won from “{title}” {when}'**
  String wonFromLead(String title, String when);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// History
  ///
  /// In en, this message translates to:
  /// **'Lead added: {title}'**
  String eventLead(String title);

  /// History
  ///
  /// In en, this message translates to:
  /// **'Won: {title}'**
  String eventWon(String title);

  /// History
  ///
  /// In en, this message translates to:
  /// **'Lost: {title}'**
  String eventLost(String title);

  /// History
  ///
  /// In en, this message translates to:
  /// **'Task done: {title}'**
  String eventTask(String title);

  /// History
  ///
  /// In en, this message translates to:
  /// **'Client added'**
  String get eventClient;

  /// History
  ///
  /// In en, this message translates to:
  /// **'Note added'**
  String get eventNote;

  /// Empty history
  ///
  /// In en, this message translates to:
  /// **'Nothing has happened with this client yet.'**
  String get noHistory;

  /// In the list of unsent changes
  ///
  /// In en, this message translates to:
  /// **'Task “{title}”'**
  String changeTask(String title);

  /// In the list of unsent changes
  ///
  /// In en, this message translates to:
  /// **'Client “{title}”'**
  String changeClient(String title);

  /// In the list of unsent changes
  ///
  /// In en, this message translates to:
  /// **'Person “{title}”'**
  String changePerson(String title);

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add client'**
  String get newClient;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Edit client'**
  String get changeClientTitle;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get clientNameLabel;

  /// Button for the next step on a card
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get markDone;

  /// Button under a long list
  ///
  /// In en, this message translates to:
  /// **'Show {n} more'**
  String showMore(int n);

  /// Button under a group on Today
  ///
  /// In en, this message translates to:
  /// **'Show all {n}'**
  String showAllCount(int n);

  /// Filter: leads that go on
  ///
  /// In en, this message translates to:
  /// **'Open {n}'**
  String shelfOpen(int n);

  /// Filter: snoozed leads
  ///
  /// In en, this message translates to:
  /// **'Snoozed {n}'**
  String shelfSnoozed(int n);

  /// Filter: won, lost and dismissed leads
  ///
  /// In en, this message translates to:
  /// **'Closed {n}'**
  String shelfClosed(int n);

  /// Heading on a lead and a client.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// Under the heading of messages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get noMessages;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Write an email'**
  String get writeEmail;

  /// Button. Notes a message that went another way.
  ///
  /// In en, this message translates to:
  /// **'Log a message'**
  String get logMessage;

  /// Button. Puts a lead or client in a sequence.
  ///
  /// In en, this message translates to:
  /// **'Start follow-ups'**
  String get startFollowUps;

  /// A message from the other person.
  ///
  /// In en, this message translates to:
  /// **'{name} wrote'**
  String mailToYou(String name);

  /// A message to the other person.
  ///
  /// In en, this message translates to:
  /// **'You wrote to {name}'**
  String mailFromYou(String name);

  /// Which sequence sent it.
  ///
  /// In en, this message translates to:
  /// **'From “{name}”'**
  String mailBySequence(String name);

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get mailDraft;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Waits for your yes'**
  String get mailReview;

  /// Status. When is a day and time.
  ///
  /// In en, this message translates to:
  /// **'Goes out {when}'**
  String mailQueued(String when);

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Goes out in a few seconds'**
  String get mailSoon;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Being sent'**
  String get mailSending;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get mailSent;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get mailDelivered;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Delayed. The mail service keeps trying.'**
  String get mailDelayed;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Did not arrive. The address does not work.'**
  String get mailBounced;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Marked as spam by the receiver'**
  String get mailComplained;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get mailNotSent;

  /// Status of an email.
  ///
  /// In en, this message translates to:
  /// **'Stopped before it was sent'**
  String get mailCancelled;

  /// Under an email in a build without a mail service.
  ///
  /// In en, this message translates to:
  /// **'Not really sent. This server has no mail service.'**
  String get mailSimulated;

  /// Under an email in the demo.
  ///
  /// In en, this message translates to:
  /// **'Demo: not really sent'**
  String get mailDemo;

  /// Why an automatic email waits.
  ///
  /// In en, this message translates to:
  /// **'Held back until working hours where they are'**
  String get heldQuiet;

  /// Why an automatic email waits.
  ///
  /// In en, this message translates to:
  /// **'Held back by a sending limit'**
  String get heldLimit;

  /// Why an email waits.
  ///
  /// In en, this message translates to:
  /// **'Held back because sending is paused'**
  String get heldPaused;

  /// Mark on a received email.
  ///
  /// In en, this message translates to:
  /// **'Automatic reply'**
  String get automaticReply;

  /// Mark on a received email.
  ///
  /// In en, this message translates to:
  /// **'Looks like spam'**
  String get junkMail;

  /// Mark on a received email.
  ///
  /// In en, this message translates to:
  /// **'From another address: {email}'**
  String otherAddress(String email);

  /// Under a noted message.
  ///
  /// In en, this message translates to:
  /// **'Noted by hand · {channel}'**
  String loggedBy(String channel);

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get channelEmail;

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get channelMarketplace;

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get channelWhatsapp;

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'Phone call'**
  String get channelPhone;

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get channelPerson;

  /// How a message went.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get channelOther;

  /// Unfolds a long message.
  ///
  /// In en, this message translates to:
  /// **'Read all'**
  String get readAll;

  /// Button on an email that has not gone.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopSending;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Stopped. Nothing was sent.'**
  String get mailStopped;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Too late. It is already on its way.'**
  String get mailTooLate;

  /// Button on a draft.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get openDraft;

  /// Button on an email that waits for a yes.
  ///
  /// In en, this message translates to:
  /// **'Look at it'**
  String get reviewIt;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete message'**
  String get deleteMessage;

  /// Short message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Message deleted.'**
  String get messageDeleted;

  /// Button on a received email.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get answerIt;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Email to {name}'**
  String composeTitle(String name);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get composeNoName;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get mailTo;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'One person at a time.'**
  String get mailToHelp;

  /// Choice in the list of addresses.
  ///
  /// In en, this message translates to:
  /// **'Another address'**
  String get otherEmail;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get mailSubject;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get mailBody;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get useTemplate;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get whenToSend;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get sendNow;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow at {time}'**
  String sendTomorrow(String time);

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and time'**
  String get sendLater;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendIt;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get scheduleIt;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Keep as a draft'**
  String get saveDraft;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Kept as a draft.'**
  String get draftKept;

  /// Short message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Sending to {name}…'**
  String mailGoing(String name);

  /// Short message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Goes out {when}.'**
  String mailScheduled(String when);

  /// Under the form.
  ///
  /// In en, this message translates to:
  /// **'It is sent from your Tapish address. Answers come back here and to your own mailbox.'**
  String get mailHow;

  /// Title before the first email to somebody.
  ///
  /// In en, this message translates to:
  /// **'Check it once'**
  String get firstReviewTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'This is the first email to {email}. Read it as they will get it.'**
  String firstReviewText(String email);

  /// Question before the first email to somebody.
  ///
  /// In en, this message translates to:
  /// **'Why are you writing to them?'**
  String get whyWrite;

  /// Answer.
  ///
  /// In en, this message translates to:
  /// **'They asked me to, or gave me the address for this'**
  String get whyAsked;

  /// Answer.
  ///
  /// In en, this message translates to:
  /// **'We have worked together'**
  String get whyWorked;

  /// Answer.
  ///
  /// In en, this message translates to:
  /// **'Their business may need what I do, and the address is public'**
  String get whyBusiness;

  /// Before the first email to somebody.
  ///
  /// In en, this message translates to:
  /// **'Laws about email differ by country. Write only to people who can expect it. A link to stop your emails and your postal address are added at the end.'**
  String get lawNote;

  /// About automatic emails.
  ///
  /// In en, this message translates to:
  /// **'Your postal address and an unsubscribe link are added at the end.'**
  String get followUpEnd;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send this email'**
  String get sendThis;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Change it'**
  String get backToWriting;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address that works, such as name@example.com.'**
  String get errNoAddress;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Add a subject.'**
  String get errNoSubject;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Write a message.'**
  String get errNoMessage;

  /// Why an email was not sent. The brackets are signs in the text.
  ///
  /// In en, this message translates to:
  /// **'Fill in the parts in [[double brackets]] first.'**
  String get errFillIn;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'A field has no value here. Replace the words in double curly brackets.'**
  String get errMissing;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Pick a time that has not passed.'**
  String get errBadTime;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'The text is too long.'**
  String get errTooLong;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'This name cannot be used to send emails. Change it in your account or workspace.'**
  String get errNameReserved;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'This lead came from {name}. Its rules keep the talk there, so Tapish does not email this client.'**
  String errMarketplace(String name);

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Add your postal address first. The law asks for it in emails to people who did not write to you.'**
  String get errPostal;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addPostal;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'Sending to new people is paused until {day}, because some emails were reported or did not arrive.'**
  String errPaused(String day);

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'You have sent {n} emails today, which is the limit. Try again tomorrow.'**
  String errDaily(int n);

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'You can write to {n} new people a day. Try again tomorrow.'**
  String errFirst(int n);

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'This email is no longer here.'**
  String get errGone;

  /// Why a sequence did not start.
  ///
  /// In en, this message translates to:
  /// **'This sequence is switched off.'**
  String get errOff;

  /// Why a sequence did not start.
  ///
  /// In en, this message translates to:
  /// **'This lead or client is closed, so nothing more is sent.'**
  String get errEnded;

  /// Why an email was not sent.
  ///
  /// In en, this message translates to:
  /// **'You are offline. The draft is kept; send it when you are connected.'**
  String get errOffline;

  /// Why an address is blocked.
  ///
  /// In en, this message translates to:
  /// **'Emails to this address did not arrive.'**
  String get blockedBounced;

  /// Why an address is blocked.
  ///
  /// In en, this message translates to:
  /// **'This person marked an email from you as spam.'**
  String get blockedComplained;

  /// Why an address is blocked.
  ///
  /// In en, this message translates to:
  /// **'This person stopped your follow-up emails. You can still answer them by hand.'**
  String get blockedUnsubscribed;

  /// Why an address is blocked.
  ///
  /// In en, this message translates to:
  /// **'This person asked you not to email them.'**
  String get blockedAsked;

  /// Why an address is blocked.
  ///
  /// In en, this message translates to:
  /// **'This address is on your do-not-email list.'**
  String get blockedByYou;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Log a message'**
  String get logTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'For calls, chats and messages that went another way. Your follow-ups stop when they have written.'**
  String get logText;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'They wrote or called'**
  String get theyWrote;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'I wrote or called'**
  String get iWrote;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'How'**
  String get logChannel;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'What was said'**
  String get logWhat;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get logSave;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Message saved.'**
  String get messageLogged;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get logWhen;

  /// Name of the feature, title of its settings.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get seqTitle;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'A sequence sends emails and makes tasks over some days. It stops when the person answers.'**
  String get seqText;

  /// Title of a box on a lead.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups are on: {name}'**
  String seqRunning(String name);

  /// Title of a box on a lead.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups wait for you: {name}'**
  String seqReview(String name);

  /// Title of a box on a lead.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups are paused: {name}'**
  String seqPaused(String name);

  /// In the box. When is a day and time.
  ///
  /// In en, this message translates to:
  /// **'{done} of {n} steps done. Next: {when}.'**
  String seqNext(int done, int n, String when);

  /// In the box.
  ///
  /// In en, this message translates to:
  /// **'{done} of {n} steps done.'**
  String seqProgress(int done, int n);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get seqPause;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Go on'**
  String get seqResume;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Stop follow-ups'**
  String get seqRemove;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups stopped.'**
  String get seqStopped;

  /// Under the messages. When is a day.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {when}: {reason}'**
  String seqEnded(String name, String when, String reason);

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'they answered'**
  String get endReplied;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'the lead was closed'**
  String get endLead;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'they do not want follow-ups'**
  String get endUnsubscribed;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'the email did not arrive'**
  String get endFailed;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'you stopped them'**
  String get endByYou;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'another sequence started'**
  String get endMoved;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'a text waited 14 days for your yes'**
  String get endNotReviewed;

  /// Why follow-ups ended.
  ///
  /// In en, this message translates to:
  /// **'all steps are done'**
  String get endDone;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Start follow-ups for {name}'**
  String startTitle(String name);

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get startWhich;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'No sequence is switched on for this. Make one in the settings.'**
  String get startNone;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'What will happen'**
  String get startPlan;

  /// One step. When is a day.
  ///
  /// In en, this message translates to:
  /// **'{when} · {what}'**
  String startStep(String when, String what);

  /// A step.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get stepEmail;

  /// A step.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get stepTask;

  /// A step.
  ///
  /// In en, this message translates to:
  /// **'Wait {n, plural, =1{1 day} other{{n} days}}'**
  String stepWait(int n);

  /// How an email of a sequence is sent.
  ///
  /// In en, this message translates to:
  /// **'Goes by itself'**
  String get stepAuto;

  /// How an email of a sequence is sent.
  ///
  /// In en, this message translates to:
  /// **'Asks you first'**
  String get stepAsks;

  /// How an email of a sequence is sent.
  ///
  /// In en, this message translates to:
  /// **'Asks you first, because it is the first email to this address'**
  String get stepFirst;

  /// How an email of a sequence is sent.
  ///
  /// In en, this message translates to:
  /// **'Asks you first, because a part must be filled in'**
  String get stepFill;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Change for this person'**
  String get stepChange;

  /// Before starting.
  ///
  /// In en, this message translates to:
  /// **'This takes the place of “{name}”.'**
  String startReplaces(String name);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startYes;

  /// Before starting.
  ///
  /// In en, this message translates to:
  /// **'When you press Start you say yes to these exact texts. Each automatic email waits 10 minutes in which you can stop it.'**
  String get startNote;

  /// Short message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups started.'**
  String get seqStarted;

  /// Heading on Today.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your yes'**
  String get approvals;

  /// One waiting email.
  ///
  /// In en, this message translates to:
  /// **'{name} · {subject}'**
  String approvalLine(String name, String subject);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Send this email?'**
  String get approveTitle;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get approveYes;

  /// Button. Skips one email of a sequence.
  ///
  /// In en, this message translates to:
  /// **'Leave it out'**
  String get approveSkip;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'Left out. The next steps go on.'**
  String get approveSkipped;

  /// Button and title.
  ///
  /// In en, this message translates to:
  /// **'New sequence'**
  String get newSequence;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Change sequence'**
  String get editSequence;

  /// Way back.
  ///
  /// In en, this message translates to:
  /// **'Back to follow-ups'**
  String get backToSequences;

  /// Under a sequence.
  ///
  /// In en, this message translates to:
  /// **'For leads'**
  String get seqForLeads;

  /// Under a sequence.
  ///
  /// In en, this message translates to:
  /// **'For clients'**
  String get seqForClients;

  /// Under a sequence.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 step} other{{n} steps}}'**
  String seqSteps(int n);

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Switched on'**
  String get seqOn;

  /// Under a sequence.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get seqOffWord;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Who is it for'**
  String get seqTarget;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get seqTime;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'Where the client is. Weekends and hours outside your sending times are skipped.'**
  String get seqTimeHelp;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a wait'**
  String get seqAddWait;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add an email'**
  String get seqAddEmail;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get seqAddTask;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get seqDays;

  /// Message under a field.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 365.'**
  String get seqDaysBad;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get seqTaskTitle;

  /// Switch on an email.
  ///
  /// In en, this message translates to:
  /// **'Send by itself'**
  String get seqAuto;

  /// Under the switch.
  ///
  /// In en, this message translates to:
  /// **'This text has a part to fill in or a title from outside, so it always asks first.'**
  String get seqAutoOff;

  /// Heading of a step.
  ///
  /// In en, this message translates to:
  /// **'{n}. {what}'**
  String seqNumber(int n, String what);

  /// Message.
  ///
  /// In en, this message translates to:
  /// **'Fill in every step before you switch it on.'**
  String get seqNotFinished;

  /// Message.
  ///
  /// In en, this message translates to:
  /// **'Add at least one step.'**
  String get seqNoSteps;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted. Its follow-ups have stopped.'**
  String seqDeleted(String name);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteSequenceTitle(String name);

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'Everyone in it stops getting follow-ups.'**
  String get deleteSequenceText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete sequence'**
  String get deleteSequence;

  /// Message.
  ///
  /// In en, this message translates to:
  /// **'This sequence is no longer here.'**
  String get seqGone;

  /// Under a sequence.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nobody is in it now.} =1{1 person is in it now. Changes reach only those who start later.} other{{n} people are in it now. Changes reach only those who start later.}}'**
  String seqRunningIn(int n);

  /// Title and entry in the settings.
  ///
  /// In en, this message translates to:
  /// **'Email and automation'**
  String get mailSettings;

  /// Under the title in the list of settings.
  ///
  /// In en, this message translates to:
  /// **'How your emails look and when they go'**
  String get mailSettingsLine;

  /// Box in the settings.
  ///
  /// In en, this message translates to:
  /// **'This server has no mail service yet, so emails are kept here and not really sent.'**
  String get mailOffServer;

  /// Box in the settings.
  ///
  /// In en, this message translates to:
  /// **'In the demo nothing is really sent. You can try all of it safely.'**
  String get mailInDemo;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Your emails'**
  String get mailFrom;

  /// Under the heading. Address is an email address.
  ///
  /// In en, this message translates to:
  /// **'They come from {address}.'**
  String mailFromText(String address);

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'They come from an address that Tapish makes for your workspace.'**
  String get mailFromNone;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Postal address'**
  String get postalAddress;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'Shown at the end of follow-ups and first emails, as the law asks.'**
  String get postalHelp;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Show the business name after my name'**
  String get withBusiness;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get signature;

  /// Under the field.
  ///
  /// In en, this message translates to:
  /// **'Added under every email. Your name and email address follow it.'**
  String get signatureHelp;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Send me a copy of every answer'**
  String get copyReplies;

  /// In the settings.
  ///
  /// In en, this message translates to:
  /// **'{today} of {limit} emails sent today.'**
  String mailToday(int today, int limit);

  /// Box in the settings.
  ///
  /// In en, this message translates to:
  /// **'Sending to new people is paused'**
  String get mailPausedTitle;

  /// In the box.
  ///
  /// In en, this message translates to:
  /// **'Some people marked your emails as spam. It starts again on {day}. You can still answer people who wrote to you.'**
  String pausedSpam(String day);

  /// In the box.
  ///
  /// In en, this message translates to:
  /// **'Too many emails did not arrive. It starts again on {day}. You can still answer people who wrote to you.'**
  String pausedBounces(String day);

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Automatic emails'**
  String get autopilotTitle;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'They only go to people you put in a sequence, with the texts you said yes to.'**
  String get autopilotText;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Pause everything automatic'**
  String get autopilotPause;

  /// Field. A time.
  ///
  /// In en, this message translates to:
  /// **'Not before'**
  String get autopilotFrom;

  /// Field. A time.
  ///
  /// In en, this message translates to:
  /// **'Not after'**
  String get autopilotUntil;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'On these days'**
  String get autopilotDays;

  /// Field. How long an automatic email waits.
  ///
  /// In en, this message translates to:
  /// **'Time to stop one'**
  String get autopilotCancel;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{None} other{{n} minutes}}'**
  String cancelMinutes(int n);

  /// Message.
  ///
  /// In en, this message translates to:
  /// **'The end must be after the start.'**
  String get hoursBad;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent to these addresses.'**
  String get blockedText;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'No address is on the list.'**
  String get blockedNone;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get blockAdd;

  /// Short message.
  ///
  /// In en, this message translates to:
  /// **'{email} can be emailed again.'**
  String blockRemoved(String email);

  /// Box in the settings.
  ///
  /// In en, this message translates to:
  /// **'Sending and automation settings need a connection.'**
  String get mailNeedsNet;

  /// Choice between kinds of texts.
  ///
  /// In en, this message translates to:
  /// **'Emails'**
  String get emailTemplates;

  /// Button and title.
  ///
  /// In en, this message translates to:
  /// **'New email template'**
  String get newEmailTemplate;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Change email template'**
  String get editEmailTemplate;

  /// Empty list.
  ///
  /// In en, this message translates to:
  /// **'No email templates yet.'**
  String get noEmailTemplates;

  /// A field for templates.
  ///
  /// In en, this message translates to:
  /// **'Your first name'**
  String get fieldMyFirst;

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'A message for {title}'**
  String changeMessage(String title);

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'A change to the do-not-email list'**
  String get changeBlocked;

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'A change to a follow-up sequence'**
  String get changeSequence;

  /// In the history of a client.
  ///
  /// In en, this message translates to:
  /// **'You wrote to {name}'**
  String eventMail(String name);

  /// In the history of a client.
  ///
  /// In en, this message translates to:
  /// **'{name} answered'**
  String eventReply(String name);

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// Day of the week.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Do not email'**
  String get doNotEmail;

  /// Message under a field.
  ///
  /// In en, this message translates to:
  /// **'Another one has this name. Pick a different one.'**
  String get nameTaken;

  /// An email that has not been sent.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String mailUnsentTo(String name);

  /// Name of the place for automatic work.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get automations;

  /// Line under Automations in the list More.
  ///
  /// In en, this message translates to:
  /// **'What runs by itself, and what it did'**
  String get automationsLine;

  /// Tab with the follow-up sequences.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get autoFollowUps;

  /// Tab with what the app did by itself.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get autoActivity;

  /// Heading of the three levels.
  ///
  /// In en, this message translates to:
  /// **'How much runs by itself'**
  String get autoLevel;

  /// Level: nothing starts by itself.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get levelManual;

  /// Level: it prepares and asks.
  ///
  /// In en, this message translates to:
  /// **'Assisted'**
  String get levelAssisted;

  /// Level: approved work starts by itself.
  ///
  /// In en, this message translates to:
  /// **'Autopilot'**
  String get levelAutopilot;

  /// Explains the level Manual.
  ///
  /// In en, this message translates to:
  /// **'Nothing starts by itself.'**
  String get levelManualText;

  /// Explains the level Assisted.
  ///
  /// In en, this message translates to:
  /// **'It does the small things, such as tasks, tags and notices. Before it writes to anyone, it asks you.'**
  String get levelAssistedText;

  /// Explains the level Autopilot.
  ///
  /// In en, this message translates to:
  /// **'As Assisted, and follow-ups you approved once start without asking. When you change their words, it asks again.'**
  String get levelAutopilotText;

  /// Row that opens the email settings.
  ///
  /// In en, this message translates to:
  /// **'Sending hours and pause'**
  String get autoHours;

  /// Banner while automatic work is paused.
  ///
  /// In en, this message translates to:
  /// **'Everything is paused'**
  String get autoPaused;

  /// Under the banner.
  ///
  /// In en, this message translates to:
  /// **'Nothing starts and no automatic email goes out until you carry on.'**
  String get autoPausedText;

  /// Button that ends the pause.
  ///
  /// In en, this message translates to:
  /// **'Carry on'**
  String get autoCarryOn;

  /// Heading of the automations that ship with the app.
  ///
  /// In en, this message translates to:
  /// **'Ready to use'**
  String get autoReady;

  /// Built-in automation.
  ///
  /// In en, this message translates to:
  /// **'Tell me when a lead is hot'**
  String get autoTellHot;

  /// Explains a built-in automation.
  ///
  /// In en, this message translates to:
  /// **'A notification as soon as a lead scores 80 or more.'**
  String get autoTellHotText;

  /// Built-in automation.
  ///
  /// In en, this message translates to:
  /// **'Remind me when a lead goes quiet'**
  String get autoQuiet;

  /// Explains a built-in automation.
  ///
  /// In en, this message translates to:
  /// **'A task when nobody answered your last message for 5 days.'**
  String get autoQuietText;

  /// Built-in automation.
  ///
  /// In en, this message translates to:
  /// **'Follow up after a proposal'**
  String get autoFollow;

  /// Explains a built-in automation.
  ///
  /// In en, this message translates to:
  /// **'When a lead moves to \"Proposal sent\", it prepares the follow-up emails. Not for leads from a marketplace.'**
  String get autoFollowText;

  /// Built-in automation with a number.
  ///
  /// In en, this message translates to:
  /// **'Dismiss new leads that score below'**
  String get autoDismiss;

  /// Explains a built-in automation.
  ///
  /// In en, this message translates to:
  /// **'You find them under Dismissed, and Activity has an Undo.'**
  String get autoDismissText;

  /// Choice: no lead is dismissed.
  ///
  /// In en, this message translates to:
  /// **'Off: I look at every lead'**
  String get autoDismissOff;

  /// Heading of the automations a person built.
  ///
  /// In en, this message translates to:
  /// **'Your own'**
  String get autoOwn;

  /// No own automations.
  ///
  /// In en, this message translates to:
  /// **'None yet. Build one from \"When this happens\" and \"Do that\".'**
  String get autoOwnNone;

  /// Button and title.
  ///
  /// In en, this message translates to:
  /// **'New automation'**
  String get autoNew;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Edit automation'**
  String get autoEdit;

  /// Spoken name of the way back.
  ///
  /// In en, this message translates to:
  /// **'Back to automations'**
  String get autoBack;

  /// Opened by an old link.
  ///
  /// In en, this message translates to:
  /// **'This automation was deleted.'**
  String get autoGone;

  /// State in a list.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get autoOffWord;

  /// State in a list.
  ///
  /// In en, this message translates to:
  /// **'Switched off: it failed five times'**
  String get autoFailing;

  /// State in a list.
  ///
  /// In en, this message translates to:
  /// **'Last ran {when}'**
  String autoLastRun(String when);

  /// Heading of the start of an automation.
  ///
  /// In en, this message translates to:
  /// **'When this happens'**
  String get autoWhen;

  /// Heading of the conditions.
  ///
  /// In en, this message translates to:
  /// **'Only if'**
  String get autoOnlyIf;

  /// Heading of the steps.
  ///
  /// In en, this message translates to:
  /// **'Do that'**
  String get autoThen;

  /// No conditions.
  ///
  /// In en, this message translates to:
  /// **'Every time. Add a condition to narrow it down.'**
  String get autoAlways;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add a condition'**
  String get autoAddCondition;

  /// Start of an automation.
  ///
  /// In en, this message translates to:
  /// **'A new lead arrives'**
  String get startLeadCaptured;

  /// Start of an automation, followed by a band.
  ///
  /// In en, this message translates to:
  /// **'A lead becomes'**
  String get startBandReached;

  /// Start of an automation, followed by a stage.
  ///
  /// In en, this message translates to:
  /// **'A lead moves to'**
  String get startStageChanged;

  /// Start of an automation, with a number of days.
  ///
  /// In en, this message translates to:
  /// **'Nobody answered my last message'**
  String get startNoReply;

  /// Start of an automation.
  ///
  /// In en, this message translates to:
  /// **'Someone replies'**
  String get startReplied;

  /// Start of an automation, with a number of days.
  ///
  /// In en, this message translates to:
  /// **'A task is overdue'**
  String get startTaskOverdue;

  /// Label of the choice of the start.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get startEvent;

  /// Label of a choice.
  ///
  /// In en, this message translates to:
  /// **'Score band'**
  String get startBand;

  /// Label of a choice.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get startStage;

  /// Label of a number.
  ///
  /// In en, this message translates to:
  /// **'After how many days'**
  String get startDays;

  /// Error under a number of days.
  ///
  /// In en, this message translates to:
  /// **'Write a number from 1 to 90.'**
  String get startDaysBad;

  /// Label of the choice of a condition.
  ///
  /// In en, this message translates to:
  /// **'What to check'**
  String get condField;

  /// Condition.
  ///
  /// In en, this message translates to:
  /// **'Where the lead comes from'**
  String get condDirect;

  /// Value of a condition.
  ///
  /// In en, this message translates to:
  /// **'Direct, not a marketplace'**
  String get condDirectYes;

  /// Value of a condition.
  ///
  /// In en, this message translates to:
  /// **'A marketplace'**
  String get condDirectNo;

  /// Condition.
  ///
  /// In en, this message translates to:
  /// **'Who the client is'**
  String get condClient;

  /// Value of a condition.
  ///
  /// In en, this message translates to:
  /// **'Someone new'**
  String get condClientNew;

  /// Value of a condition.
  ///
  /// In en, this message translates to:
  /// **'A client I worked with'**
  String get condClientReturning;

  /// Condition.
  ///
  /// In en, this message translates to:
  /// **'Score band'**
  String get condBand;

  /// Condition.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get condStage;

  /// Condition.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get condTag;

  /// Help under the tags of a condition.
  ///
  /// In en, this message translates to:
  /// **'Separate several tags with commas. One of them is enough.'**
  String get condTagHelp;

  /// Error on saving.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one value for each condition.'**
  String get condEmpty;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get doWait;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get doTask;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Notify me'**
  String get doNotify;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get doTag;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Move the lead'**
  String get doStage;

  /// Step of an automation.
  ///
  /// In en, this message translates to:
  /// **'Start follow-ups'**
  String get doSequence;

  /// Step of an automation, followed by a stage.
  ///
  /// In en, this message translates to:
  /// **'Go on only if the lead is still in'**
  String get doOnlyIf;

  /// Label of the words of a notice.
  ///
  /// In en, this message translates to:
  /// **'What it says'**
  String get doNotifyText;

  /// Label.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get doTagName;

  /// Label of a choice.
  ///
  /// In en, this message translates to:
  /// **'Which follow-ups'**
  String get doSequenceWhich;

  /// No sequence to choose.
  ///
  /// In en, this message translates to:
  /// **'You have no follow-ups for leads that are switched on.'**
  String get doSequenceNone;

  /// Help under the choice of a sequence.
  ///
  /// In en, this message translates to:
  /// **'It asks you first. On Autopilot it starts by itself after you approved it once.'**
  String get doSequenceHelp;

  /// Error on saving.
  ///
  /// In en, this message translates to:
  /// **'Add at least one step.'**
  String get autoNoSteps;

  /// Error on saving.
  ///
  /// In en, this message translates to:
  /// **'Fill in every step first.'**
  String get autoNotFinished;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Switched on'**
  String get autoOn;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete this automation'**
  String get autoDelete;

  /// Title of a question.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String autoDeleteTitle(String name);

  /// Explains a question.
  ///
  /// In en, this message translates to:
  /// **'It stops at once. What it already did stays.'**
  String get autoDeleteText;

  /// Message.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String autoDeleted(String name);

  /// Heading of what the app did by itself.
  ///
  /// In en, this message translates to:
  /// **'Done for you'**
  String get doneForYou;

  /// Empty list.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet. What the app does by itself is listed here.'**
  String get doneNone;

  /// Heading of what will happen by itself.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get comingUp;

  /// Empty list.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned.'**
  String get comingNone;

  /// An email that waits for its time.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" goes to {name}'**
  String comingEmail(String title, String name);

  /// A sequence that waits for its day.
  ///
  /// In en, this message translates to:
  /// **'Next step of \"{title}\" for {name}'**
  String comingStep(String title, String name);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Stop this email'**
  String get comingStop;

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Sent \"{title}\" to {name}'**
  String doneEmail(String title, String name);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Added the task \"{title}\"'**
  String doneTask(String title);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Tagged \"{title}\" with {tag}'**
  String doneTagged(String title, String tag);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Moved \"{title}\" to {stage}'**
  String doneMoved(String title, String stage);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Dismissed \"{title}\"'**
  String doneDismissed(String title);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Asked you to start \"{title}\" for {name}'**
  String doneAsked(String title, String name);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Started \"{title}\" for {name}'**
  String doneStarted(String title, String name);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Stopped \"{title}\" for {name}'**
  String doneStopped(String title, String name);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'Finished \"{title}\" for {name}'**
  String doneFinished(String title, String name);

  /// Something the app did.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" could not finish'**
  String doneFailed(String title);

  /// Which automation did it, and when.
  ///
  /// In en, this message translates to:
  /// **'{name} · {when}'**
  String doneBy(String name, String when);

  /// Something the app did that was undone.
  ///
  /// In en, this message translates to:
  /// **'Taken back'**
  String get undone;

  /// Message after Undo.
  ///
  /// In en, this message translates to:
  /// **'This changed since, so it can\'t be taken back.'**
  String get undoTooLate;

  /// Title and spoken name.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// Spoken name of the bell.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Notifications, 1 unread} other{Notifications, {count} unread}}'**
  String notificationsUnread(int count);

  /// Empty list of notifications.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get noticesNone;

  /// Empty list of notifications.
  ///
  /// In en, this message translates to:
  /// **'Replies, hot leads and questions from your automations show here.'**
  String get noticesNoneText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get noticesRead;

  /// A notification.
  ///
  /// In en, this message translates to:
  /// **'{name} replied'**
  String noticeReplied(String name);

  /// A notification.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" waits for your yes'**
  String noticeApproval(String title);

  /// A notification.
  ///
  /// In en, this message translates to:
  /// **'An email to {name} did not arrive'**
  String noticeBounced(String name);

  /// A notification.
  ///
  /// In en, this message translates to:
  /// **'The automation \"{name}\" failed five times and is off'**
  String noticeAutomation(String name);

  /// Mark on a notification.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get noticeUnread;

  /// Heading of the choices of notifications.
  ///
  /// In en, this message translates to:
  /// **'What to tell me'**
  String get noticeKinds;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Notices from automations'**
  String get kindWords;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get kindReplied;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Something waits for my yes'**
  String get kindApproval;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Emails that did not arrive'**
  String get kindBounced;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Automations that stopped working'**
  String get kindAutomation;

  /// Line under Clients in the list More.
  ///
  /// In en, this message translates to:
  /// **'People and companies you work for'**
  String get moreClients;

  /// Line under Settings in the list More.
  ///
  /// In en, this message translates to:
  /// **'Profile, scoring, email and account'**
  String get moreSettings;

  /// Something that waits for a yes.
  ///
  /// In en, this message translates to:
  /// **'Start \"{title}\" for {name}?'**
  String questionStart(String title, String name);

  /// Button: no to a question.
  ///
  /// In en, this message translates to:
  /// **'Don\'t start'**
  String get questionNo;

  /// Spoken name of Today with a badge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Today, 1 approval waiting} other{Today, {count} approvals waiting}}'**
  String navApprovals(int count);

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'A change to an automation'**
  String get changeAutomation;

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'An answer to a question'**
  String get changeApproval;

  /// A change that waits to be sent.
  ///
  /// In en, this message translates to:
  /// **'A notification you read'**
  String get changeNotice;

  /// First of three tabs of the screen Automations: the rules that run by themselves. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get autoRules;

  /// The place with everything that has a date
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// Line under Calendar on the screen More
  ///
  /// In en, this message translates to:
  /// **'Bookings, tasks and follow-ups by day'**
  String get moreCalendar;

  /// A view of the calendar: a list of days
  ///
  /// In en, this message translates to:
  /// **'Agenda'**
  String get viewAgenda;

  /// A view of the calendar
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get viewWeek;

  /// A view of the calendar
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get viewMonth;

  /// Button to the period before
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlier;

  /// Button to the next period of the calendar
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get laterPeriod;

  /// The time zone in which times are shown
  ///
  /// In en, this message translates to:
  /// **'Times in {zone}'**
  String timesIn(String zone);

  /// A kind of item in the calendar
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get kindTask;

  /// A kind of item in the calendar
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get kindFollowUp;

  /// A kind of item in the calendar
  ///
  /// In en, this message translates to:
  /// **'Scheduled email'**
  String get kindEmail;

  /// A kind of item in the calendar
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get kindBooking;

  /// A kind of item in the calendar, also its title without a label
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get kindBusy;

  /// Spoken name of a chip that is on
  ///
  /// In en, this message translates to:
  /// **'{kind}, shown'**
  String kindShown(String kind);

  /// Spoken name of a chip that is off
  ///
  /// In en, this message translates to:
  /// **'{kind}, hidden'**
  String kindHidden(String kind);

  /// Button and title: mark a time as not free
  ///
  /// In en, this message translates to:
  /// **'Block time'**
  String get blockTime;

  /// Choice after an empty time was pressed
  ///
  /// In en, this message translates to:
  /// **'Add task here'**
  String get addTaskHere;

  /// Choice after an empty time was pressed
  ///
  /// In en, this message translates to:
  /// **'Block this time'**
  String get blockThis;

  /// Agenda, under today
  ///
  /// In en, this message translates to:
  /// **'Nothing planned today.'**
  String get nothingToday;

  /// Month, under an empty day
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day.'**
  String get nothingDay;

  /// Title of an empty calendar
  ///
  /// In en, this message translates to:
  /// **'Nothing coming up'**
  String get calendarEmpty;

  /// Text of an empty calendar
  ///
  /// In en, this message translates to:
  /// **'Tasks, follow-ups and bookings with a date show here.'**
  String get calendarEmptyText;

  /// All kinds of items are switched off
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters'**
  String get calendarHidden;

  /// Button that switches all kinds on
  ///
  /// In en, this message translates to:
  /// **'Show everything'**
  String get showEverything;

  /// Error title
  ///
  /// In en, this message translates to:
  /// **'The calendar could not be loaded'**
  String get calendarError;

  /// Banner of the calendar
  ///
  /// In en, this message translates to:
  /// **'Offline. Showing what is on this device.'**
  String get calendarOffline;

  /// Label of the row for items without a time, and of a switch
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get allDay;

  /// Button that lists items without room
  ///
  /// In en, this message translates to:
  /// **'{n} more'**
  String moreItems(int n);

  /// How many items a day has
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 item} other{{n} items}}'**
  String itemsCount(int n);

  /// The time of a booking on the clock of the visitor
  ///
  /// In en, this message translates to:
  /// **'{time} for {name}'**
  String timeFor(String time, String name);

  /// A start and an end time
  ///
  /// In en, this message translates to:
  /// **'{from} to {until}'**
  String timeRange(String from, String until);

  /// Spoken name of an item in the calendar
  ///
  /// In en, this message translates to:
  /// **'{kind}, {title}, {when}'**
  String itemSpoken(String kind, String title, String when);

  /// Word on a finished item
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get itemDone;

  /// Word on an item that is over
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get itemPast;

  /// Label of a start time
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get busyStarts;

  /// Label of an end time
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get busyEnds;

  /// Label of the first day of a blocked time
  ///
  /// In en, this message translates to:
  /// **'First day'**
  String get busyFrom;

  /// Label of the last day of a blocked time
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get busyUntil;

  /// Label of a field: only the person sees it
  ///
  /// In en, this message translates to:
  /// **'Private label'**
  String get busyLabel;

  /// Help under the private label
  ///
  /// In en, this message translates to:
  /// **'Only you see this. Others see \"Busy\".'**
  String get busyLabelHelp;

  /// Error in a pair of times
  ///
  /// In en, this message translates to:
  /// **'The end must be after the start.'**
  String get busyOrder;

  /// Error of a blocked time in the past
  ///
  /// In en, this message translates to:
  /// **'This time is already over.'**
  String get busyPast;

  /// Error of a blocked time
  ///
  /// In en, this message translates to:
  /// **'A busy time is at most 31 days long.'**
  String get busyLong;

  /// Notice while a time is blocked
  ///
  /// In en, this message translates to:
  /// **'You have a booking in this time: {title}. The booking stays.'**
  String busyMeets(String title);

  /// Message with Undo
  ///
  /// In en, this message translates to:
  /// **'Busy time removed'**
  String get busyRemoved;

  /// Title of the dialog
  ///
  /// In en, this message translates to:
  /// **'Change busy time'**
  String get busyEdit;

  /// Button that takes a blocked time away
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get busyRemove;

  /// Reason why the form is closed
  ///
  /// In en, this message translates to:
  /// **'You are offline. Blocking time needs a connection, so that nobody books it in the meantime.'**
  String get busyOffline;

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Busy time'**
  String get changeBusy;

  /// Title of an unknown booking
  ///
  /// In en, this message translates to:
  /// **'This booking does not exist or was deleted'**
  String get bookingGone;

  /// The time of a booking on the clock of the member
  ///
  /// In en, this message translates to:
  /// **'{when} your time'**
  String bookingYour(String when);

  /// The time of a booking on the clock of the visitor
  ///
  /// In en, this message translates to:
  /// **'{when} for {name} ({zone})'**
  String bookingTheirs(String when, String name, String zone);

  /// Title of a part of a booking
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get bookingAnswers;

  /// Title of a part of a booking
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get bookingHistory;

  /// Where a meeting takes place
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get placeVideo;

  /// Where a meeting takes place
  ///
  /// In en, this message translates to:
  /// **'Phone call'**
  String get placePhone;

  /// Where a meeting takes place
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get placePerson;

  /// Where a meeting takes place
  ///
  /// In en, this message translates to:
  /// **'I will send the details'**
  String get placeLater;

  /// State of a booking
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingConfirmed;

  /// State of a booking
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {name} on {day}'**
  String bookingCancelledBy(String name, String day);

  /// State of a booking
  ///
  /// In en, this message translates to:
  /// **'Cancelled on {day}: the owner of {email} says they did not book it'**
  String bookingNotTheirs(String day, String email);

  /// The reason of a cancelled booking
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String bookingReason(String reason);

  /// How a booking was confirmed
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the visitor\'s email link'**
  String get howLink;

  /// How a booking was confirmed
  ///
  /// In en, this message translates to:
  /// **'The visitor had written to you before'**
  String get howKnown;

  /// How a booking was confirmed
  ///
  /// In en, this message translates to:
  /// **'Confirmed on screen only: no email was sent to {email}'**
  String howScreen(String email);

  /// Entry in the history of a booking
  ///
  /// In en, this message translates to:
  /// **'Booked on {day}'**
  String bookedOn(String day);

  /// Entry in the history of a booking
  ///
  /// In en, this message translates to:
  /// **'Moved from {from} to {to}'**
  String movedOn(String from, String to);

  /// Button of a booking
  ///
  /// In en, this message translates to:
  /// **'Move to another time'**
  String get moveBooking;

  /// Title before a booking is moved
  ///
  /// In en, this message translates to:
  /// **'Tell {name} about the new time?'**
  String moveTell(String name);

  /// Text before a booking is moved
  ///
  /// In en, this message translates to:
  /// **'{when}. They get an email with the new time.'**
  String moveTellText(String when);

  /// Text before a booking is moved
  ///
  /// In en, this message translates to:
  /// **'{when}. Emails are not switched on here, so {name} gets no message. Tell them yourself.'**
  String moveNoMail(String when, String name);

  /// Button that moves a booking
  ///
  /// In en, this message translates to:
  /// **'Move and send'**
  String get moveSend;

  /// Button that moves a booking when no email goes out
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveOnly;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Booking moved'**
  String get bookingMoved;

  /// Message after a booking could not be moved
  ///
  /// In en, this message translates to:
  /// **'That time was just taken. Pick another.'**
  String get bookingTaken;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelAsk;

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'{name} gets an email saying it is cancelled.'**
  String cancelTell(String name);

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'Emails are not switched on here, so {name} gets no message. Tell them yourself.'**
  String cancelNoMail(String name);

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get cancelReason;

  /// Button that leaves a booking as it is
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get keepBooking;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get bookingCancelled;

  /// Banner of a booking
  ///
  /// In en, this message translates to:
  /// **'You are offline. Moving or cancelling needs a connection.'**
  String get bookingOffline;

  /// Button that saves a file for other calendar apps
  ///
  /// In en, this message translates to:
  /// **'Download calendar file'**
  String get calendarFile;

  /// Under the choice of a time
  ///
  /// In en, this message translates to:
  /// **'No times are free in these two weeks.'**
  String get noFreeTimes;

  /// Title of the choice of a time
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get pickTime;

  /// Button to the next two weeks
  ///
  /// In en, this message translates to:
  /// **'Later days'**
  String get laterDays;

  /// Button to the two weeks before
  ///
  /// In en, this message translates to:
  /// **'Earlier days'**
  String get earlierDays;

  /// Button of a booking
  ///
  /// In en, this message translates to:
  /// **'Open lead'**
  String get openLeadOf;

  /// Button of a booking
  ///
  /// In en, this message translates to:
  /// **'Open client'**
  String get openClientOf;

  /// Title of the settings of the booking page
  ///
  /// In en, this message translates to:
  /// **'Booking page'**
  String get bookingSettings;

  /// Title before the page is set up
  ///
  /// In en, this message translates to:
  /// **'Let clients book a call with you'**
  String get bookingIntroTitle;

  /// Text before the page is set up
  ///
  /// In en, this message translates to:
  /// **'They pick a time that suits you both, and it arrives in Tapish as a lead with a task.'**
  String get bookingIntroText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Set up my booking page'**
  String get bookingStart;

  /// Name of the first meeting type
  ///
  /// In en, this message translates to:
  /// **'Intro call'**
  String get firstType;

  /// Banner of the settings of the booking page
  ///
  /// In en, this message translates to:
  /// **'You are offline. The booking page needs a connection.'**
  String get bookingOffline2;

  /// Banner in the demo
  ///
  /// In en, this message translates to:
  /// **'This is a sample. Its page has no address on the internet, so nobody can book.'**
  String get bookingNoSite;

  /// Banner of the booking page
  ///
  /// In en, this message translates to:
  /// **'Emails are not switched on for this server. Visitors see the details on the screen only, and unknown people do not have to confirm by email.'**
  String get bookingNoMail;

  /// Banner of the booking page
  ///
  /// In en, this message translates to:
  /// **'Until {day} your page confirms bookings on screen only. People who have not written to you before get no email, because two or more booking emails were reported or not delivered in 7 days.'**
  String bookingScreenOnly(String day);

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'The page is on'**
  String get pageOn;

  /// Heading of a list
  ///
  /// In en, this message translates to:
  /// **'Before the page can go on:'**
  String get pageBefore;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'One meeting type must be on'**
  String get needType;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Your hours need at least one time'**
  String get needHours;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Look once at the emails your visitors get'**
  String get needEmails;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open page'**
  String get openPage;

  /// Title of a part
  ///
  /// In en, this message translates to:
  /// **'Page details'**
  String get pageDetails;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Address name'**
  String get pageName;

  /// Help under the name of the page
  ///
  /// In en, this message translates to:
  /// **'Your page is at {address}'**
  String pageNameHelp(String address);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 40 letters, digits or hyphens. The first is a letter.'**
  String get pageNameBad;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'That name is taken. Try another.'**
  String get pageNameTaken;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Intro'**
  String get pageIntro;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Link to your privacy policy'**
  String get pagePrivacy;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Type a web address that starts with https://.'**
  String get httpsBad;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Visitors can change or cancel until'**
  String get pageCutoff;

  /// A choice of time before a meeting
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{the start} =1{1 hour before} other{{n} hours before}}'**
  String hoursBefore(int n);

  /// Title of a part
  ///
  /// In en, this message translates to:
  /// **'Meeting types'**
  String get meetingTypes;

  /// Line under a meeting type
  ///
  /// In en, this message translates to:
  /// **'{n} minutes, {place}'**
  String typeLine(int n, String place);

  /// Word on a meeting type that is off
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get typeOff;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add meeting type'**
  String get addType;

  /// Reason why no second one can be added
  ///
  /// In en, this message translates to:
  /// **'The Free plan has one meeting type.'**
  String get typePlan;

  /// Title of a part and a screen
  ///
  /// In en, this message translates to:
  /// **'Hours and days off'**
  String get hoursTitle;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'You have no hours set, so nobody can book.'**
  String get hoursNone;

  /// Line under the hours
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No days off coming up} =1{1 day off coming up} other{{n} days off coming up}}'**
  String daysOffCount(int n);

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'See the emails your visitors get'**
  String get seeEmails;

  /// Text above the emails
  ///
  /// In en, this message translates to:
  /// **'A person who has not written to you before confirms by email first. Until they do, the time is held for 30 minutes and nothing reaches your calendar.'**
  String get seeEmailsText;

  /// Subject of an email
  ///
  /// In en, this message translates to:
  /// **'Confirm your booking'**
  String get mailConfirm;

  /// Words of an email
  ///
  /// In en, this message translates to:
  /// **'Please confirm this meeting. The time is held for you for 30 minutes. If you do nothing, it is given up and you get no more email about it.'**
  String get mailConfirmText;

  /// Subject of an email
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get mailBooked;

  /// Words of an email
  ///
  /// In en, this message translates to:
  /// **'Your meeting is booked. With the time, the place, your note, a calendar file and a link to change or cancel.'**
  String get mailBookedText;

  /// Subject of an email
  ///
  /// In en, this message translates to:
  /// **'New time'**
  String get mailMoved;

  /// Words of an email
  ///
  /// In en, this message translates to:
  /// **'Your meeting has a new time. With the new and the earlier time, a calendar file and a link to change or cancel.'**
  String get mailMovedText;

  /// Subject of an email
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get mailReminder;

  /// Words of an email
  ///
  /// In en, this message translates to:
  /// **'A reminder of your meeting. With the time, the place and a link to change or cancel.'**
  String get mailReminderText;

  /// Under the emails
  ///
  /// In en, this message translates to:
  /// **'Every one also has your business name and postal address, and a link for people who did not book.'**
  String get mailAlways;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get typeName;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the meeting type a name.'**
  String get typeNameMissing;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get typeAbout;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get typeLength;

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{n} minutes'**
  String minutesLong(int n);

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Gap before'**
  String get typeBeforeGap;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Gap after'**
  String get typeAfterGap;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Notice needed'**
  String get typeNotice;

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{None} =1{1 hour} other{{n} hours}}'**
  String hoursLong(int n);

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String daysLong(int n);

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'How far ahead'**
  String get typeAhead;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Most per day'**
  String get typeMost;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Times start every'**
  String get typeEvery;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'With these two settings no times can be offered. Shorten the notice or look further ahead.'**
  String get typeNever;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get typeWhere;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Link to your video call'**
  String get typeVideo;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get typeAddress;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Type the address.'**
  String get typeAddressMissing;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'The visitor is asked for a phone number.'**
  String get typePhoneHelp;

  /// Title of a part
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get typeQuestions;

  /// Text of a part
  ///
  /// In en, this message translates to:
  /// **'Name, email and \"What do you need?\" are always asked.'**
  String get typeQuestionsText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get addQuestion;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Kind of answer'**
  String get questionKind;

  /// A kind of answer
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get kindShort;

  /// A kind of answer
  ///
  /// In en, this message translates to:
  /// **'Long answer'**
  String get kindLong;

  /// A kind of answer
  ///
  /// In en, this message translates to:
  /// **'One from a list'**
  String get kindChoice;

  /// A kind of answer
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get kindPhone;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Choices, one on each line'**
  String get questionOptions;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Must be answered'**
  String get questionRequired;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Each question needs its words, and a list needs 2 to 20 choices.'**
  String get questionMissing;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove question {n}'**
  String removeQuestion(int n);

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Reminder to the visitor'**
  String get typeRemind;

  /// A time of a reminder
  ///
  /// In en, this message translates to:
  /// **'24 hours before'**
  String get remindDay;

  /// A time of a reminder
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get remindHour;

  /// No reminder
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get remindNone;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Extra note in the confirmation'**
  String get typeNote;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'This meeting type can be booked'**
  String get typeOn;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Delete meeting type'**
  String get deleteType;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Delete this meeting type?'**
  String get deleteTypeAsk;

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nobody has booked it for a time to come.} =1{1 booking stays in your calendar.} other{{n} bookings stay in your calendar.}}'**
  String deleteTypeText(int n);

  /// Title
  ///
  /// In en, this message translates to:
  /// **'This meeting type does not exist or was deleted'**
  String get typeGone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to the booking page settings'**
  String get backToBooking;

  /// Text above the hours
  ///
  /// In en, this message translates to:
  /// **'These hours are in {zone}. Bookings already made keep their times.'**
  String hoursIn(String zone);

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Time zone of your hours'**
  String get hoursZone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add a time on {day}'**
  String addHours(String day);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove {from} to {until} on {day}'**
  String removeHours(String from, String until, String day);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy Monday to the weekdays'**
  String get copyHours;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'These times overlap. Change one of them.'**
  String get hoursOverlap;

  /// Label of a start time
  ///
  /// In en, this message translates to:
  /// **'{day}, from'**
  String dayFrom(String day);

  /// Label of an end time
  ///
  /// In en, this message translates to:
  /// **'{day}, until'**
  String dayUntil(String day);

  /// Title of a part
  ///
  /// In en, this message translates to:
  /// **'Days off'**
  String get daysOff;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add days off'**
  String get addDaysOff;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove {day}'**
  String dayOffRemove(String day);

  /// Message with Undo
  ///
  /// In en, this message translates to:
  /// **'Day off removed'**
  String get dayOffRemoved;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{You have 1 booking on these days. It stays unless you cancel it.} other{You have {n} bookings on these days. They stay unless you cancel them.}}'**
  String dayOffBookings(int n);

  /// Title of a part
  ///
  /// In en, this message translates to:
  /// **'What visitors see'**
  String get visitorsSee;

  /// Text of a part
  ///
  /// In en, this message translates to:
  /// **'Free times in the next 14 days, on your own clock.'**
  String get visitorsSeeText;

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'A meeting is booked'**
  String get startBooked;

  /// A kind of notification
  ///
  /// In en, this message translates to:
  /// **'Someone books, moves or cancels a meeting'**
  String get kindBooked;

  /// Where a lead comes from
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get originBooking;

  /// Subject of an email
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get mailOffSubject;

  /// Words of an email
  ///
  /// In en, this message translates to:
  /// **'This meeting is cancelled. With the reason, if there is one, and a link to book another time.'**
  String get mailOffText;

  /// On a task that ended with its booking
  ///
  /// In en, this message translates to:
  /// **'Cancelled: booking'**
  String get taskMeetingOff;

  /// Line under Booking page in the settings
  ///
  /// In en, this message translates to:
  /// **'Let people book a call with you'**
  String get moreBooking;

  /// Spoken name of the running clock; name is a project or what is being done
  ///
  /// In en, this message translates to:
  /// **'The clock runs: {name}'**
  String clockRuns(String name);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Stop the clock'**
  String get stopClock;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Start the clock'**
  String get startClock;

  /// Name of worked time that has no note, and of an invoice line for it
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get workWord;

  /// When the running clock was started
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String sinceTime(String time);

  /// On worked time that is not charged
  ///
  /// In en, this message translates to:
  /// **'not for an invoice'**
  String get notBillable;

  /// The invoice a piece of work is on
  ///
  /// In en, this message translates to:
  /// **'on {number}'**
  String onInvoice(String number);

  /// Error under a length of time
  ///
  /// In en, this message translates to:
  /// **'Write hours and minutes like 1:30, or 1.5.'**
  String get hoursWrong;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'This time is on an invoice'**
  String get timeLocked;

  /// Text of a dialog
  ///
  /// In en, this message translates to:
  /// **'Time that is on an invoice can\'t be changed. Delete the draft invoice, or cancel the sent one, and the time is free again.'**
  String get timeLockedText;

  /// Button and title: time that is typed in
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get addTimeEntry;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get changeTimeEntry;

  /// Button in a dialog that takes a line, part or entry away
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get takeOff;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Time removed.'**
  String get timeRemoved;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get projectWord;

  /// Choice in a list of projects
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get noProject;

  /// Label of a note on worked time
  ///
  /// In en, this message translates to:
  /// **'What you did'**
  String get workDone;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get dayWord;

  /// Label of a time of day
  ///
  /// In en, this message translates to:
  /// **'Started at'**
  String get startedAtLabel;

  /// Label of a length of time
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hoursLabel;

  /// Help under hours
  ///
  /// In en, this message translates to:
  /// **'For example 1:30 or 1.5'**
  String get hoursHelp;

  /// Check box on worked time
  ///
  /// In en, this message translates to:
  /// **'Put it on an invoice'**
  String get billableLabel;

  /// When the page of a deleted project is opened
  ///
  /// In en, this message translates to:
  /// **'This project is not here any more.'**
  String get projectGone;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the project a name.'**
  String get projectNoName;

  /// Error under a price
  ///
  /// In en, this message translates to:
  /// **'Write an amount like 1200 or 1200.50.'**
  String get priceWrong;

  /// Error on dates
  ///
  /// In en, this message translates to:
  /// **'The end is before the start.'**
  String get endsTooEarly;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get newProject;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Name of the project'**
  String get projectNameLabel;

  /// Choice in a list of clients
  ///
  /// In en, this message translates to:
  /// **'No client'**
  String get noClientChoice;

  /// Label of the state of a project
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get projectStatus;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get projectStarts;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Should be done by'**
  String get projectEnds;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Budget in {currency}'**
  String projectBudget(String currency);

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Price per hour in {currency}'**
  String pricePerHour(String currency);

  /// Help under the hourly price of a project
  ///
  /// In en, this message translates to:
  /// **'Used when you put time on an invoice.'**
  String get projectHourlyHelp;

  /// Check box: the client sees the project on their page
  ///
  /// In en, this message translates to:
  /// **'Show the milestones to the client'**
  String get projectShared;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the milestone a name.'**
  String get milestoneNoName;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add a milestone'**
  String get addMilestone;

  /// Title and name of a button
  ///
  /// In en, this message translates to:
  /// **'Change milestone'**
  String get changeMilestone;

  /// Label of the name of a line or a milestone
  ///
  /// In en, this message translates to:
  /// **'What it is'**
  String get itemName;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Price in {currency}'**
  String priceIn(String currency);

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get paperDraft;

  /// Name of a place
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsPlace;

  /// Label of a note for the clock
  ///
  /// In en, this message translates to:
  /// **'What are you working on?'**
  String get workingOn;

  /// Heading above a number of hours
  ///
  /// In en, this message translates to:
  /// **'Not on an invoice yet'**
  String get notOnInvoice;

  /// A length of time in hours, like 12:30 h
  ///
  /// In en, this message translates to:
  /// **'{time} h'**
  String hoursOf(String time);

  /// When nothing was worked
  ///
  /// In en, this message translates to:
  /// **'No time yet.'**
  String get timeNone;

  /// Heading of a day
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// Name of the list of worked time
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timePlace;

  /// State of a project
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectActive;

  /// State of a project
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get projectOnHold;

  /// State of a project
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get projectDone;

  /// State of a project
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get projectCancelled;

  /// Title of an empty list
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsNone;

  /// Text of an empty list
  ///
  /// In en, this message translates to:
  /// **'A project is made by itself when a contract is signed. You can also start one here.'**
  String get projectsNoneText;

  /// Button that also shows ended projects
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Show 1 that is over} other{Show {n} that are over}}'**
  String showOver(int n);

  /// When a project should be done
  ///
  /// In en, this message translates to:
  /// **'due {day}'**
  String endsOnDay(String day);

  /// On a late project
  ///
  /// In en, this message translates to:
  /// **'Was due {day}'**
  String projectLate(String day);

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Project closed.'**
  String get projectClosed;

  /// Name of a button
  ///
  /// In en, this message translates to:
  /// **'Change project'**
  String get changeProjectTitle;

  /// When a project began
  ///
  /// In en, this message translates to:
  /// **'started {day}'**
  String startedOnDay(String day);

  /// Heading above an amount
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetWord;

  /// Heading above an amount
  ///
  /// In en, this message translates to:
  /// **'Invoiced'**
  String get invoicedWord;

  /// State of an invoice, and heading above an amount
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paperPaid;

  /// Button and title; kind is proposal, contract or invoice in lower case
  ///
  /// In en, this message translates to:
  /// **'New {kind}'**
  String newPaperOf(String kind);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Close project'**
  String get closeProject;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestonesTitle;

  /// When a project has none
  ///
  /// In en, this message translates to:
  /// **'No milestones yet. They are parts of the work with their own price or date.'**
  String get milestonesNone;

  /// Sum of the time of a project
  ///
  /// In en, this message translates to:
  /// **'{time} h worked'**
  String hoursWorked(String time);

  /// Sum of the time of a project
  ///
  /// In en, this message translates to:
  /// **'{time} h not on an invoice yet'**
  String hoursOpen(String time);

  /// Name of a place
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documentsPlace;

  /// When a milestone was finished
  ///
  /// In en, this message translates to:
  /// **'done {day}'**
  String doneOnDay(String day);

  /// When something has to be paid or done
  ///
  /// In en, this message translates to:
  /// **'due {day}'**
  String dueOn(String day);

  /// Button on a milestone
  ///
  /// In en, this message translates to:
  /// **'Make an invoice'**
  String get invoiceThis;

  /// What the app did by itself
  ///
  /// In en, this message translates to:
  /// **'Prepared a draft: {title}'**
  String doneDocumentMade(String title);

  /// What the app did by itself
  ///
  /// In en, this message translates to:
  /// **'Sent {title} to {name}'**
  String doneDocumentSent(String title, String name);

  /// Notification that can be turned off
  ///
  /// In en, this message translates to:
  /// **'An invoice is paid'**
  String get kindPaid;

  /// Line under Documents
  ///
  /// In en, this message translates to:
  /// **'Proposals and contracts, with signing'**
  String get moreDocuments;

  /// Line under Projects
  ///
  /// In en, this message translates to:
  /// **'Work in progress, milestones and time'**
  String get moreProjects;

  /// Name of a place
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get moneyPlace;

  /// Name of settings
  ///
  /// In en, this message translates to:
  /// **'Documents and invoices'**
  String get paperSettings;

  /// Line under those settings
  ///
  /// In en, this message translates to:
  /// **'Payment details, numbers, taxes and reminders'**
  String get paperSettingsLine;

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Document: {title}'**
  String changePaper(String title);

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Project: {title}'**
  String changeProject(String title);

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Recurring invoice: {title}'**
  String changeSchedule(String title);

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'A payment'**
  String get changePayment;

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Worked time'**
  String get changeTime;

  /// A prepared document waits; kind is proposal, contract or invoice in lower case, name is the client
  ///
  /// In en, this message translates to:
  /// **'Check and send the {kind}: {name}'**
  String questionPaper(String kind, String name);

  /// Heading of late invoices on Today
  ///
  /// In en, this message translates to:
  /// **'Unpaid and overdue'**
  String get latePapers;

  /// Subject of the email with a proposal
  ///
  /// In en, this message translates to:
  /// **'Proposal: {title}'**
  String mailProposalSubject(String title);

  /// Email with a proposal
  ///
  /// In en, this message translates to:
  /// **'Hi {first},\n\nThank you for telling me about your project. The proposal is here:\n{link}\n\nYou can accept it on that page or ask me a question there.\n\nBest regards,\n{me}'**
  String mailProposalBody(String first, String link, String me);

  /// Subject of the email with a contract
  ///
  /// In en, this message translates to:
  /// **'Contract: {title}'**
  String mailContractSubject(String title);

  /// Email with a contract
  ///
  /// In en, this message translates to:
  /// **'Hi {first},\n\nHere is the contract for our work:\n{link}\n\nPlease read it and sign it on that page. You get a signed copy when both of us have signed.\n\nBest regards,\n{me}'**
  String mailContractBody(String first, String link, String me);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This needs a connection. Try again when you are online.'**
  String get sendOffline;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'{number} is on its way to {email}.'**
  String paperGoing(String number, String email);

  /// Message
  ///
  /// In en, this message translates to:
  /// **'{number} is ready. Copy its link and share it.'**
  String paperLinkReady(String number);

  /// Message after undo
  ///
  /// In en, this message translates to:
  /// **'The email was stopped. The invoice keeps its number, so send it again or cancel it.'**
  String get invoiceMailStopped;

  /// Title of a list of what is missing
  ///
  /// In en, this message translates to:
  /// **'Not ready to send'**
  String get notReadyTitle;

  /// Title of a dialog; kind is proposal, contract or invoice in lower case
  ///
  /// In en, this message translates to:
  /// **'Send the {kind}'**
  String sendPaperTitle(String kind);

  /// Line in a dialog
  ///
  /// In en, this message translates to:
  /// **'To {name}, for {amount}.'**
  String sendPaperText(String name, String amount);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Make the link'**
  String get makeLink;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'By email'**
  String get byEmail;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Only a link'**
  String get byLink;

  /// Under a choice
  ///
  /// In en, this message translates to:
  /// **'Nothing is emailed. You get a link to share where you talk with the client.'**
  String get byLinkText;

  /// Under the address in a dialog
  ///
  /// In en, this message translates to:
  /// **'The client signs with a code that is sent to this address.'**
  String get signCodeNote;

  /// Help under an email text
  ///
  /// In en, this message translates to:
  /// **'The words in double braces are filled in when it is sent. Keep the link.'**
  String get paperWordsHelp;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'Sign it now with my name'**
  String get signNow;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Your full name, as your signature'**
  String get signatureLabel;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'Remind the client by itself until it is paid'**
  String get remindLabel;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Sign {number}'**
  String signTitle(String number);

  /// Text of a dialog
  ///
  /// In en, this message translates to:
  /// **'The client has signed. Your signature completes the contract, and both of you get a copy.'**
  String get signText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Sign'**
  String get signIt;

  /// Title of an empty list
  ///
  /// In en, this message translates to:
  /// **'No recurring invoices yet'**
  String get schedulesNone;

  /// Text of an empty list
  ///
  /// In en, this message translates to:
  /// **'For work that is billed again and again, such as a monthly retainer. The invoice is made on its day.'**
  String get schedulesNoneText;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'New recurring invoice'**
  String get newSchedule;

  /// State of a recurring invoice
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get scheduleStopped;

  /// When the next invoice is made
  ///
  /// In en, this message translates to:
  /// **'next {day}'**
  String nextOn(String day);

  /// State of a recurring invoice
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get scheduleOff;

  /// State of a recurring invoice
  ///
  /// In en, this message translates to:
  /// **'sent by itself'**
  String get sentByItself;

  /// State of a recurring invoice
  ///
  /// In en, this message translates to:
  /// **'made as a draft'**
  String get madeAsDraft;

  /// When a deleted document is opened
  ///
  /// In en, this message translates to:
  /// **'This is not here any more.'**
  String get paperGone;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Choose a client first.'**
  String get sendNoClient;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get scheduleNoName;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Add at least one line.'**
  String get sendNoItems;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Choose who gets it by email.'**
  String get scheduleNoEmail;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Say how the client can pay: add payment details in the settings, or choose that none are shown.'**
  String get sendNoPay;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Delete this recurring invoice?'**
  String get deleteScheduleTitle;

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'Invoices it already made stay.'**
  String get deleteScheduleText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteSchedule;

  /// Why a recurring invoice stopped
  ///
  /// In en, this message translates to:
  /// **'It reached its last day. Set a later one to go on.'**
  String get scheduleStoppedText;

  /// Note in the demo
  ///
  /// In en, this message translates to:
  /// **'In the demo nothing is made on its day. With an account it is.'**
  String get scheduleDemo;

  /// Title of a list of errors
  ///
  /// In en, this message translates to:
  /// **'Please check'**
  String get checkThese;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Title on the invoice'**
  String get scheduleName;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get howOften;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Next invoice on'**
  String get nextInvoiceOn;

  /// Under a date
  ///
  /// In en, this message translates to:
  /// **'The one after that: {day}'**
  String thenOn(String day);

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Last day (optional)'**
  String get lastDay;

  /// Label of when an invoice has to be paid
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payWithin;

  /// Choice of when to pay
  ///
  /// In en, this message translates to:
  /// **'Due at once'**
  String get payAtOnce;

  /// Heading of what happens then
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get whatHappens;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Make a draft that I check and send'**
  String get autoDraft;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Send it by itself'**
  String get autoSend;

  /// Under a choice
  ///
  /// In en, this message translates to:
  /// **'The same lines, texts and payment details go out each time, without asking you again.'**
  String get autoSendText;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Turned on'**
  String get scheduleIsOn;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Make a copy'**
  String get makeCopy;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Take back to change'**
  String get takeBack;

  /// Button that makes a document invalid
  ///
  /// In en, this message translates to:
  /// **'Cancel it'**
  String get makeVoid;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn the link off'**
  String get linkTurnOff;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn the link on'**
  String get linkTurnOn;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'New link'**
  String get linkMakeNew;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get deleteDraft;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'A copy was made.'**
  String get copyMade;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Take it back?'**
  String get takeBackTitle;

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'The client can\'t open it until you send it again.'**
  String get takeBackText;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Cancel {number}?'**
  String makeVoidTitle(String number);

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'It keeps its number and the client sees that it is cancelled. This can\'t be undone.'**
  String get makeVoidText;

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Make a new link?'**
  String get linkNewTitle;

  /// Text of a question
  ///
  /// In en, this message translates to:
  /// **'The old link stops working at once.'**
  String get linkNewText;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Draft deleted.'**
  String get draftDeleted;

  /// On an invoice that is paid in part
  ///
  /// In en, this message translates to:
  /// **'{amount} still open'**
  String stillOpen(String amount);

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'{name} has signed. Now it is your turn.'**
  String yourTurnTitle(String name);

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'The contract is complete when you sign too.'**
  String get yourTurnText;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'The link is off. The client can\'t open this now.'**
  String get linkIsOff;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Both have signed. The signed copy has the record of who signed and when.'**
  String get contractDone;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get recordPayment;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get downloadPdf;

  /// Message in the demo
  ///
  /// In en, this message translates to:
  /// **'Accepted. A contract draft and an invoice were prepared for you.'**
  String get playedAccept;

  /// Heading of linked documents
  ///
  /// In en, this message translates to:
  /// **'Belongs together'**
  String get belongsTogether;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsTitle;

  /// Kind of money movement
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payKindPayment;

  /// Kind of money movement
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get payKindRefund;

  /// Kind of money movement
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get payKindWriteOff;

  /// Name of a button
  ///
  /// In en, this message translates to:
  /// **'Remove {amount}'**
  String removePayment(String amount);

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Payment removed.'**
  String get paymentRemoved;

  /// Heading above a document
  ///
  /// In en, this message translates to:
  /// **'What the client sees'**
  String get previewWord;

  /// Heading in the demo
  ///
  /// In en, this message translates to:
  /// **'Try it: be the client'**
  String get playTitle;

  /// Text in the demo
  ///
  /// In en, this message translates to:
  /// **'In the demo nobody else answers, so you can do what your client would do on their page.'**
  String get playText;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Open it'**
  String get playOpen;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get playAccept;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Sign'**
  String get playSign;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Say it is paid'**
  String get playPaid;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get playAsk;

  /// Button in the demo
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get playDecline;

  /// Heading on a document
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get paperFrom;

  /// Heading on an invoice
  ///
  /// In en, this message translates to:
  /// **'Bill to'**
  String get paperBillTo;

  /// Heading on a document
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get paperFor;

  /// Date of a document
  ///
  /// In en, this message translates to:
  /// **'Issued {day}'**
  String paperIssued(String day);

  /// Date of a proposal
  ///
  /// In en, this message translates to:
  /// **'Valid until {day}'**
  String validUntil(String day);

  /// Date of a contract
  ///
  /// In en, this message translates to:
  /// **'Sign by {day}'**
  String signBy(String day);

  /// Number the client asked for
  ///
  /// In en, this message translates to:
  /// **'Reference: {text}'**
  String paperReference(String text);

  /// Heading in a proposal
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get scopeTitle;

  /// Heading in a document
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceTitle;

  /// A discount on a line
  ///
  /// In en, this message translates to:
  /// **'less {amount}'**
  String lessCut(String amount);

  /// On a line the client can choose
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get optionalWord;

  /// Row under the lines
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalWord;

  /// Row under the lines and label
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discountWord;

  /// Row under the lines
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalWord;

  /// Row: a deposit is taken off
  ///
  /// In en, this message translates to:
  /// **'Paid with {number}'**
  String depositPaid(String number);

  /// Row with the amount to pay
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get amountDue;

  /// Row with a deposit
  ///
  /// In en, this message translates to:
  /// **'To pay at the start'**
  String get depositAtStart;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'How to pay'**
  String get howToPay;

  /// Heading and label
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get termsTitle;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'It was sent already.'**
  String get sendAlready;

  /// In an empty list
  ///
  /// In en, this message translates to:
  /// **'No clients yet. Add one first.'**
  String get clientsNone;

  /// A lead in a list of who a document is for
  ///
  /// In en, this message translates to:
  /// **'{name} ({title})'**
  String leadAsClient(String name, String title);

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get invoiceTitleLabel;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get docTitleLabel;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get validLabel;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Sign by'**
  String get signByLabel;

  /// Title of a notice
  ///
  /// In en, this message translates to:
  /// **'These texts are a start, not legal advice'**
  String get clausesNote;

  /// Text of a notice
  ///
  /// In en, this message translates to:
  /// **'Tapish did not have them checked for your country. Ask a lawyer before you rely on them.'**
  String get clausesNoteText;

  /// Button that puts worked time on an invoice
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Add 1 piece of work} other{Add {n} pieces of work}}'**
  String addTime(int n);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Take off what was paid with {number}'**
  String takeOffDeposit(String number);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Don\'t take off {number}'**
  String keepDeposit(String number);

  /// Title; name is a number or a draft
  ///
  /// In en, this message translates to:
  /// **'Change the {name}'**
  String changePaperOf(String name);

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Put time on the invoice'**
  String get addTimeTitle;

  /// Text of a dialog
  ///
  /// In en, this message translates to:
  /// **'One line is made for each kind of work. Time is locked once the invoice is sent.'**
  String get addTimeText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addItems;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Write a percentage up to 100.'**
  String get percentWrong;

  /// Choice: no discount or deposit
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get cutNone;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get cutPercent;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get cutAmount;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get percentLabel;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Amount in {currency}'**
  String amountIn(String currency);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Contract parts'**
  String get clausesTitle;

  /// Heading of the parts of a document
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get partsTitle;

  /// Heading of what is charged
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get itemsTitle;

  /// When an invoice has none
  ///
  /// In en, this message translates to:
  /// **'No lines yet.'**
  String get itemsEmpty;

  /// When a proposal has none
  ///
  /// In en, this message translates to:
  /// **'No price yet. Without lines the document shows none.'**
  String get itemsEmptyDoc;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get taxesTitle;

  /// On a tax
  ///
  /// In en, this message translates to:
  /// **'withheld by the client'**
  String get taxWithheld;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add a tax'**
  String get addTax;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'Reverse charge: the client pays the tax'**
  String get reverseCharge;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'After the client accepts'**
  String get nextTitle;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Prepare a contract'**
  String get nextContract;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Prepare an invoice'**
  String get nextInvoice;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Do nothing'**
  String get nextNothing;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'No payment details for this currency yet. Add them in the settings under Documents and invoices.'**
  String get payMissing;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Show no payment details'**
  String get payNone;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Client\'s reference (optional)'**
  String get referenceLabel;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example a purchase order number'**
  String get referenceHelp;

  /// Help for recurring invoices; the four words stand in braces
  ///
  /// In en, this message translates to:
  /// **'You can write {month}, {year}, {last} and {next} in titles, lines and notes. They are filled in each time.'**
  String againWords(String month, String year, String last, String next);

  /// Heading of deposits on an invoice
  ///
  /// In en, this message translates to:
  /// **'Taken off'**
  String get depositsTaken;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'More is taken off than there is to pay.'**
  String get sendBelowZero;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Heading of part {n}'**
  String partTitle(int n);

  /// Name of a button
  ///
  /// In en, this message translates to:
  /// **'Move part {n} up'**
  String movePartUp(int n);

  /// Name of a button
  ///
  /// In en, this message translates to:
  /// **'Remove part {n}'**
  String removePart(int n);

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get partText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add a part'**
  String get addPart;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'A line has no name.'**
  String get sendNoItemName;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Write a number like 2 or 1.5.'**
  String get quantityWrong;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Change line'**
  String get changeItem;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get itemDetails;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Number of units'**
  String get byQuantity;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get byHours;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get quantityLabel;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Unit (optional)'**
  String get unitLabel;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example page or day'**
  String get unitHelp;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'Taxes apply'**
  String get itemTaxable;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'The client can choose it'**
  String get itemOptional;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give the tax a name.'**
  String get taxNameEmpty;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Change tax'**
  String get changeTax;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Name of the tax'**
  String get taxName;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example VAT or GST'**
  String get taxNameHelp;

  /// Check box
  ///
  /// In en, this message translates to:
  /// **'The client keeps it back and pays it to their tax office'**
  String get taxWithheldLabel;

  /// Help about taxes
  ///
  /// In en, this message translates to:
  /// **'Tapish adds the taxes you enter. It does not decide which ones apply to you.'**
  String get taxNote;

  /// Name of a back button
  ///
  /// In en, this message translates to:
  /// **'Documents and invoices'**
  String get backToPaperSettings;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'You are offline. These settings can be changed when you are back online.'**
  String get paperSettingsOffline;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Write a number from {least} to {most}.'**
  String numberBetween(String least, String most);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Where clients pay'**
  String get payDetails;

  /// Text under a heading
  ///
  /// In en, this message translates to:
  /// **'Your bank account or a payment page. An invoice shows the first one in its currency.'**
  String get payDetailsText;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add payment details'**
  String get addPay;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'You on documents'**
  String get yourDetails;

  /// Text under a heading
  ///
  /// In en, this message translates to:
  /// **'Stands at the top of proposals, contracts and invoices.'**
  String get yourDetailsText;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Legal name'**
  String get legalName;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Name of your tax number'**
  String get taxIdName;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example VAT ID, NTN or EIN'**
  String get taxIdNameHelp;

  /// Name of a list
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoicesTab;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Before the number'**
  String get prefixLabel;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example {number}'**
  String prefixHelp(String number);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Use letters, digits, / _ and - only.'**
  String get prefixWrong;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'First number'**
  String get firstNumber;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'Counts until your first invoice is sent. After that each gets the next number.'**
  String get firstNumberHelp;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Days to pay'**
  String get daysToPay;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Sentence for a reverse charge'**
  String get reverseNoteLabel;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Emails about invoices'**
  String get remindTitle;

  /// Text under a heading
  ///
  /// In en, this message translates to:
  /// **'Reminders go out by themselves on these days, counted from the day an invoice is due, until it is paid.'**
  String get remindText;

  /// Day of a reminder
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day before} other{{n} days before}}'**
  String daysBefore(int n);

  /// Day of a reminder
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get onTheDay;

  /// Day of a reminder
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day after} other{{n} days after}}'**
  String daysAfter(int n);

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Subject with an invoice'**
  String get invoiceMailSubject;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Email with an invoice'**
  String get invoiceMailBody;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Subject of a reminder'**
  String get remindMailSubject;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Email of a reminder'**
  String get remindMailBody;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Keep the link to the invoice in the text.'**
  String get needsLink;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Days a proposal is valid'**
  String get validDaysLabel;

  /// Line under Contract parts
  ///
  /// In en, this message translates to:
  /// **'What a new contract starts with'**
  String get clausesRow;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Round time on invoices'**
  String get roundLabel;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'To the minute'**
  String get roundNone;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Up to {n} minutes'**
  String roundUp(int n);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Use the texts of Tapish again'**
  String get clausesReset;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get payNameEmpty;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Write each line as name: value, at most 12 lines.'**
  String get payLinesWrong;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Write at least one line, or a link.'**
  String get payLinesEmpty;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The link must begin with https://'**
  String get payLinkWrong;

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Change payment details'**
  String get changePay;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get payName;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'For example Bank transfer'**
  String get payNameHelp;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get payLines;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'One on each line, like IBAN: DE00 1234'**
  String get payLinesHelp;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'A page where the client can pay, for example from Wise or PayPal'**
  String get payLinkHelp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'You can\'t give back more than was paid.'**
  String get refundTooMuch;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'That is more than is still open.'**
  String get writeOffTooMuch;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Payment saved.'**
  String get paymentSaved;

  /// Text of a dialog
  ///
  /// In en, this message translates to:
  /// **'Tapish does not see your account. Record what you received.'**
  String get recordPaymentText;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get paymentKind;

  /// Label of a date
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get paymentDay;

  /// Name of a list
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get schedulesTab;

  /// Name of a list
  ///
  /// In en, this message translates to:
  /// **'Proposals'**
  String get proposalsTab;

  /// Name of a list
  ///
  /// In en, this message translates to:
  /// **'Contracts'**
  String get contractsTab;

  /// Title of an empty list; kind is proposal, contract or invoice in lower case
  ///
  /// In en, this message translates to:
  /// **'No {kind} yet'**
  String papersNone(String kind);

  /// Text of an empty list
  ///
  /// In en, this message translates to:
  /// **'A proposal has your text and your price. The client reads and accepts it on a page.'**
  String get proposalsNoneText;

  /// Text of an empty list
  ///
  /// In en, this message translates to:
  /// **'A contract is prepared by itself when a proposal is accepted. Both sides sign it online.'**
  String get contractsNoneText;

  /// Text of an empty list
  ///
  /// In en, this message translates to:
  /// **'Send an invoice, see when it is opened, and let reminders run until it is paid.'**
  String get invoicesNoneText;

  /// Heading above amounts
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get figureOpen;

  /// Heading above amounts
  ///
  /// In en, this message translates to:
  /// **'Paid in {year}'**
  String figurePaid(String year);

  /// Label of a search field
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchPapers;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get showDrafts;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get showOpen;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get showPaid;

  /// When a search finds nothing
  ///
  /// In en, this message translates to:
  /// **'Nothing matches.'**
  String get papersNoMatch;

  /// When there are no documents
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get papersNoneHere;

  /// Kind of document inside a sentence
  ///
  /// In en, this message translates to:
  /// **'proposal'**
  String get proposalWord;

  /// Kind of document inside a sentence
  ///
  /// In en, this message translates to:
  /// **'contract'**
  String get contractWord;

  /// Kind of document inside a sentence
  ///
  /// In en, this message translates to:
  /// **'invoice'**
  String get invoiceWord;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get paperSent;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get paperViewed;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get paperAccepted;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get paperDeclined;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get paperExpired;

  /// State: the client signed and the user has not
  ///
  /// In en, this message translates to:
  /// **'Your signature'**
  String get paperYourTurn;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Signed'**
  String get paperSigned;

  /// State of an invoice
  ///
  /// In en, this message translates to:
  /// **'Paid in part'**
  String get paperPartial;

  /// State of a document
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get paperVoid;

  /// How often
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get everyWeek;

  /// How often
  ///
  /// In en, this message translates to:
  /// **'Every two weeks'**
  String get everyTwoWeeks;

  /// How often
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get everyMonth;

  /// How often
  ///
  /// In en, this message translates to:
  /// **'Every three months'**
  String get everyQuarter;

  /// How often
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get everyYear;

  /// Name of a document without a number; kind is proposal, contract or invoice in lower case
  ///
  /// In en, this message translates to:
  /// **'Draft {kind}'**
  String paperDraftOf(String kind);

  /// When a draft invoice will be due
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{due at once} =1{due 1 day after sending} other{due {n} days after sending}}'**
  String dueAfter(int n);

  /// When an invoice was paid
  ///
  /// In en, this message translates to:
  /// **'paid {day}'**
  String paidOnDay(String day);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'It is not here any more.'**
  String get sendGone;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This client came from a marketplace. Its rules want offers, contracts and payments to stay there.'**
  String get sendMarketplace;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Give it a title.'**
  String get sendNoTitle;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Write at least one part of the text.'**
  String get sendNoText;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'There is still text in [square brackets] to fill in.'**
  String get sendFillIn;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'The date is over. Choose a later one.'**
  String get sendDateOver;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Your trial is over. You can still read and export everything.'**
  String get sendPlan;

  /// What is missing
  ///
  /// In en, this message translates to:
  /// **'Type your full name to sign.'**
  String get sendSignature;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This app was built without the address of the client pages.'**
  String get sendNoSite;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The amount changed in the meantime. Check it once more.'**
  String get sendTotal;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'That is not possible any more. It changed in the meantime.'**
  String get sendState;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Link made'**
  String get eventLinkMade;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Sent to {email}'**
  String eventSent(String email);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Opened by the client'**
  String get eventOpened;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Accepted by {name}'**
  String eventAccepted(String name);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Declined by {name}'**
  String eventDeclined(String name);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'{name} asks: {text}'**
  String eventAsked(String name, String text);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'A code to sign was sent'**
  String get eventCodeSent;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'The code was entered'**
  String get eventCodeRight;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Signed by {name}'**
  String eventSigned(String name);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Signed by {name} (you)'**
  String eventSignedByUs(String name);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Contract complete'**
  String get eventComplete;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Taken back'**
  String get eventWithdrawn;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get eventVoided;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get eventExpired;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get eventOverdue;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Reminder sent'**
  String get eventReminded;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'{name} says it is paid'**
  String eventSaysPaid(String name);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'{amount} received'**
  String eventPaid(String amount);

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get eventPaidAll;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Link turned off'**
  String get eventLinkOff;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'Link turned on'**
  String get eventLinkOn;

  /// History of a document
  ///
  /// In en, this message translates to:
  /// **'New link made'**
  String get eventLinkReset;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Client page'**
  String get portalTitle;

  /// Text under a heading
  ///
  /// In en, this message translates to:
  /// **'One link where the client finds everything you sent, with projects and what is still open.'**
  String get portalText;

  /// State
  ///
  /// In en, this message translates to:
  /// **'The page is off.'**
  String get portalIsOff;

  /// State
  ///
  /// In en, this message translates to:
  /// **'The page is on. It was not opened yet.'**
  String get portalNotOpened;

  /// State
  ///
  /// In en, this message translates to:
  /// **'The page is on. Last opened {day}.'**
  String portalOpened(String day);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Show the link'**
  String get portalLook;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn the page on'**
  String get portalOn;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get portalOff;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'Typing your name here signs the contract.'**
  String get typedHelp;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add a line'**
  String get addLine;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveLineUp;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Payment link (optional)'**
  String get payLinkLabel;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Check and send'**
  String get checkAndSend;

  /// Kind of document where a line begins
  ///
  /// In en, this message translates to:
  /// **'Contract'**
  String get contractTitle;

  /// Kind of document where a line begins
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceTitle;

  /// Date on an invoice
  ///
  /// In en, this message translates to:
  /// **'Due {day}'**
  String dueDay(String day);

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'A proposal is accepted'**
  String get startProposalAccepted;

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'A contract is signed by both'**
  String get startContractSigned;

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'An invoice is sent'**
  String get startInvoiceSent;

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'An invoice is paid in full'**
  String get startInvoicePaid;

  /// What starts an automation
  ///
  /// In en, this message translates to:
  /// **'An invoice is overdue'**
  String get startInvoiceOverdue;

  /// Settings item and title
  ///
  /// In en, this message translates to:
  /// **'Plan and billing'**
  String get billing;

  /// Name of a plan
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get planFree;

  /// Name of a plan
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get planPro;

  /// Name of a plan
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get planTeam;

  /// Heading of the plan card
  ///
  /// In en, this message translates to:
  /// **'Pro trial'**
  String get planTrialName;

  /// Status of the trial
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day left.} other{{n} days left.}} It ends on {date}. Then this workspace moves to Free by itself. There is no card on file and nothing will be charged.'**
  String planTrial(int n, String date);

  /// Status of the trial on its last day
  ///
  /// In en, this message translates to:
  /// **'It ends today at {time}. Then this workspace moves to Free by itself. There is no card on file and nothing will be charged.'**
  String planTrialToday(String time);

  /// Status of the free plan
  ///
  /// In en, this message translates to:
  /// **'No charge.'**
  String get planFreeLine;

  /// Status after the trial
  ///
  /// In en, this message translates to:
  /// **'Your trial ended on {date}. You are on Free. Nothing was deleted.'**
  String planTrialEnded(String date);

  /// Status of a paid plan
  ///
  /// In en, this message translates to:
  /// **'{period}. {price}. Renews on {date}.'**
  String planPaid(String period, String price, String date);

  /// Status of a paid plan for people who do not see prices
  ///
  /// In en, this message translates to:
  /// **'{period}. Renews on {date}.'**
  String planPaidPlain(String period, String date);

  /// Status of a plan without an end
  ///
  /// In en, this message translates to:
  /// **'Active.'**
  String get planNoEnd;

  /// Status of a cancelled plan
  ///
  /// In en, this message translates to:
  /// **'Yours until {date}. It will not renew. After that this workspace moves to Free.'**
  String planCancelled(String date);

  /// A lower plan that waits
  ///
  /// In en, this message translates to:
  /// **'Changes to {plan} on {date}.'**
  String planWaits(String plan, String date);

  /// Button that takes a waiting change back
  ///
  /// In en, this message translates to:
  /// **'Keep {plan}'**
  String planKeep(String plan);

  /// Status after a failed payment
  ///
  /// In en, this message translates to:
  /// **'We could not take the payment for your renewal. Update your payment method by {date} to keep {plan}.'**
  String planProblem(String date, String plan);

  /// Status of a plan from support
  ///
  /// In en, this message translates to:
  /// **'Yours until {date}, given by Tapish support. Nothing is charged.'**
  String planGiven(String date);

  /// Who bills the plan
  ///
  /// In en, this message translates to:
  /// **'Billed by {seller}'**
  String planByWeb(String seller);

  /// Who bills the plan when the name is not known
  ///
  /// In en, this message translates to:
  /// **'Billed on the web'**
  String get planByWebPlain;

  /// Who bills the plan
  ///
  /// In en, this message translates to:
  /// **'Billed through {store}'**
  String planByStore(String store);

  /// Name of a store inside a sentence
  ///
  /// In en, this message translates to:
  /// **'the App Store'**
  String get storeApple;

  /// Name of a store inside a sentence
  ///
  /// In en, this message translates to:
  /// **'Google Play'**
  String get storeGoogle;

  /// Billing period
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planMonthly;

  /// Billing period
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get planYearly;

  /// Price of a plan
  ///
  /// In en, this message translates to:
  /// **'{price} a month'**
  String planPriceMonth(String price);

  /// Price of a plan
  ///
  /// In en, this message translates to:
  /// **'{price} a year'**
  String planPriceYear(String price);

  /// Promise about the price
  ///
  /// In en, this message translates to:
  /// **'Your price stays {price} for as long as you stay subscribed. We will not raise it.'**
  String planPriceStays(String price);

  /// About the reminder for yearly plans
  ///
  /// In en, this message translates to:
  /// **'We will email {email} 7 days before your plan renews.'**
  String planReminder(String email);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Paused when your plan changed'**
  String get planPausedTitle;

  /// Under the paused things
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted.'**
  String get planPausedKept;

  /// One paused thing
  ///
  /// In en, this message translates to:
  /// **'Autopilot level: now Assisted'**
  String get pausedLevel;

  /// One paused thing
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 automation of your own} other{{n} automations of your own}}'**
  String pausedAutomations(int n);

  /// One paused thing
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 recurring invoice} other{{n} recurring invoices}}'**
  String pausedSchedules(int n);

  /// One paused thing
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 person} other{{n} people}}'**
  String pausedPeople(int n);

  /// Heading above the meters
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get planMonth;

  /// Meter
  ///
  /// In en, this message translates to:
  /// **'Proposals, contracts and invoices sent'**
  String get meterPapers;

  /// Meter
  ///
  /// In en, this message translates to:
  /// **'AI proposal drafts'**
  String get planDrafts;

  /// A meter in the AI settings.
  ///
  /// In en, this message translates to:
  /// **'Assistant messages'**
  String get meterMessages;

  /// Meter
  ///
  /// In en, this message translates to:
  /// **'AI lead readings'**
  String get planReadings;

  /// Meter
  ///
  /// In en, this message translates to:
  /// **'Sequences running'**
  String get meterSequences;

  /// Meter
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get meterPeople;

  /// Under the meters
  ///
  /// In en, this message translates to:
  /// **'Monthly counts start again on {date}.'**
  String meterAgain(String date);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What is included'**
  String get planIncluded;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get planSee;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Switch to yearly'**
  String get planToYear;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Update payment method'**
  String get planPayMethod;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Billing history'**
  String get planHistory;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Cancel plan'**
  String get planCancel;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Resume plan'**
  String get planResume;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Your plan will renew on {date}.'**
  String planResumed(String date);

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'You keep {plan}.'**
  String planKept(String plan);

  /// Button that opens the store
  ///
  /// In en, this message translates to:
  /// **'Manage in {store}'**
  String planManageStore(String store);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get planRestore;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Your purchase is active here.'**
  String get planRestored;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'This store account has no plan for this workspace.'**
  String get planRestoredNone;

  /// Line for others
  ///
  /// In en, this message translates to:
  /// **'Only the owner and admins can change the plan.'**
  String get planOnlyManagers;

  /// Line on the web
  ///
  /// In en, this message translates to:
  /// **'This plan is billed through {store}. Change or cancel it in the Tapish app on your phone, or in the subscription settings of {store}.'**
  String planOtherStore(String store);

  /// Line in a phone app
  ///
  /// In en, this message translates to:
  /// **'This plan was not bought in this app, so it cannot be changed here.'**
  String get planOtherApp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The payment service has no page for this right now.'**
  String get planNoPage;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'That did not work. Nothing changed. Try again.'**
  String get planFailed;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'We could not load your plan. Try again.'**
  String get planLoadFailed;

  /// Notice while payments are simulated
  ///
  /// In en, this message translates to:
  /// **'Test mode: no real money moves.'**
  String get planTestMode;

  /// Title of the comparison
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plansTitle;

  /// Beside Yearly
  ///
  /// In en, this message translates to:
  /// **'Save {n}%'**
  String plansSave(int n);

  /// Mark on the current plan
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get planYours;

  /// Under a yearly price
  ///
  /// In en, this message translates to:
  /// **'{price} a month, billed yearly'**
  String planMonthOfYear(String price);

  /// Promise
  ///
  /// In en, this message translates to:
  /// **'One price in every country.'**
  String get plansOnePrice;

  /// About taxes
  ///
  /// In en, this message translates to:
  /// **'Taxes such as VAT, GST or sales tax may be added at checkout, depending on your country.'**
  String get plansTax;

  /// Promise
  ///
  /// In en, this message translates to:
  /// **'No card needed for the trial.'**
  String get plansNoCard;

  /// Promise
  ///
  /// In en, this message translates to:
  /// **'Your price stays the same for as long as you stay subscribed.'**
  String get plansStays;

  /// Promise
  ///
  /// In en, this message translates to:
  /// **'Cancel in the app at any time. You keep your plan until the end of the period you paid for.'**
  String get plansCancel;

  /// Promise
  ///
  /// In en, this message translates to:
  /// **'Your data is always yours to export, on every plan.'**
  String get plansData;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Choose {plan}'**
  String plansChoose(String plan);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Move to Free'**
  String get plansToFree;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'We could not load prices. Try again.'**
  String get plansNoPrices;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'You are offline. Prices show when you are back online.'**
  String get plansOffline;

  /// Heading where nothing can be bought
  ///
  /// In en, this message translates to:
  /// **'List prices in US dollars'**
  String get plansList;

  /// Under the plans
  ///
  /// In en, this message translates to:
  /// **'On Free, Tapish prepares the work and you send it with one tap.'**
  String get plansFreeLevel;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get rowPeople;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'Up to 5'**
  String get rowPeopleFive;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Leads, pipeline, clients and scoring'**
  String get rowLeads;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get rowUnlimited;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Proposals, contracts and invoices sent per month'**
  String get rowSent;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'3 in total'**
  String get rowSentFree;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'AI proposal drafts per month'**
  String get rowDrafts;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Assistant messages per month'**
  String get rowMessages;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'AI readings of leads per month'**
  String get rowReadings;

  /// Value of a row for a team
  ///
  /// In en, this message translates to:
  /// **'{n}, shared'**
  String rowShared(String n);

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Follow-up sequences running'**
  String get rowSequences;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Automation level'**
  String get rowLevel;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'Manual or Assisted'**
  String get rowLevelFree;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'Manual, Assisted or Autopilot'**
  String get rowLevelPaid;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Own automation rules'**
  String get rowRules;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Recurring invoices'**
  String get rowSchedules;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Roles, assignment and team reports'**
  String get rowTeam;

  /// Row of the plans
  ///
  /// In en, this message translates to:
  /// **'Export and account deletion'**
  String get rowExport;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get rowYes;

  /// Value of a row
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get rowNo;

  /// Title of the confirmation
  ///
  /// In en, this message translates to:
  /// **'{plan}, {period}, for {workspace}'**
  String buyTitle(String plan, String period, String workspace);

  /// In the confirmation
  ///
  /// In en, this message translates to:
  /// **'{price}. Renews on {date} until you cancel.'**
  String buyPrice(String price, String date);

  /// In the confirmation during the trial
  ///
  /// In en, this message translates to:
  /// **'Your paid plan starts today. The {n, plural, =1{1 trial day} other{{n} trial days}} you have left are not added.'**
  String buyTrial(int n);

  /// In the confirmation of a higher plan
  ///
  /// In en, this message translates to:
  /// **'Today you pay {amount}. This covers the time left in your current period. After that: {price}.'**
  String buyToday(String amount, String price);

  /// In the confirmation of a lower plan
  ///
  /// In en, this message translates to:
  /// **'This change starts on {date}. Until then you keep {plan}. You pay nothing today.'**
  String buyLater(String date, String plan);

  /// Warning before a lower plan
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 person} other{{n} people}} will be paused when Team ends. Nothing of theirs is deleted.'**
  String buyPeople(int n);

  /// In the confirmation
  ///
  /// In en, this message translates to:
  /// **'You will pay on a page run by our payment partner, {seller}. Tapish never sees your card number.'**
  String buySeller(String seller);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get buyGo;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Change plan'**
  String get buyChange;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'You are on {plan}.'**
  String buyChanged(String plan);

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'You move to {plan} on {date}.'**
  String buyChangedLater(String plan, String date);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This workspace already has a plan. Nothing was charged.'**
  String get buyHasPlan;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The payment did not go through. No money was taken. Try again, or use another way to pay.'**
  String get buyFailed;

  /// After a purchase in a store
  ///
  /// In en, this message translates to:
  /// **'Your purchase is waiting for approval. Your plan will change when it is approved.'**
  String get buyWaiting;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This store account already pays for another workspace. One store account can pay for one workspace.'**
  String get buyOther;

  /// After paying
  ///
  /// In en, this message translates to:
  /// **'You are on {plan}. Thank you.'**
  String returnThanks(String plan);

  /// After paying
  ///
  /// In en, this message translates to:
  /// **'Some things were paused earlier. Turn them back on when you are ready.'**
  String get returnPaused;

  /// After paying
  ///
  /// In en, this message translates to:
  /// **'Checking your payment…'**
  String get returnChecking;

  /// After paying
  ///
  /// In en, this message translates to:
  /// **'Your payment is still being confirmed. This can take a few minutes. You can keep working. We will tell you here and by email.'**
  String get returnSlow;

  /// After leaving the payment page
  ///
  /// In en, this message translates to:
  /// **'No payment was taken.'**
  String get returnNone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get returnDone;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Cancel {plan}?'**
  String leaveTitle(String plan);

  /// First step
  ///
  /// In en, this message translates to:
  /// **'You keep {plan} until {date}. You will not be charged again.'**
  String leaveKeep(String plan, String date);

  /// First step while a payment is open
  ///
  /// In en, this message translates to:
  /// **'Your plan ends now, because the new period has not been paid.'**
  String get leaveNow;

  /// First step
  ///
  /// In en, this message translates to:
  /// **'On {date} this workspace moves to Free. Nothing is deleted.'**
  String leaveFree(String date);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What changes on that date'**
  String get leaveWhat;

  /// One change
  ///
  /// In en, this message translates to:
  /// **'Autopilot goes back to Assisted. Tapish still prepares everything and you send it with one tap.'**
  String get leaveLevel;

  /// One change
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 automation of your own} other{{n} automations of your own}} will be paused.'**
  String leaveAutomations(int n);

  /// One change
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 recurring invoice} other{{n} recurring invoices}} will be paused.'**
  String leaveSchedules(int n);

  /// One change
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 person} other{{n} people}} will be paused. Only the owner will be able to open the workspace.'**
  String leavePeople(int n);

  /// One change
  ///
  /// In en, this message translates to:
  /// **'Monthly limits go down to the Free numbers.'**
  String get leaveLimits;

  /// First step
  ///
  /// In en, this message translates to:
  /// **'You can export everything at any time, on any plan.'**
  String get leaveExport;

  /// First step for a yearly plan
  ///
  /// In en, this message translates to:
  /// **'Cancelling stops the next payment. It does not refund the time left.'**
  String get leaveNoRefund;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Keep my plan'**
  String get leaveStay;

  /// Question
  ///
  /// In en, this message translates to:
  /// **'Why are you leaving? (optional)'**
  String get leaveWhy;

  /// A reason
  ///
  /// In en, this message translates to:
  /// **'Too expensive'**
  String get leavePrice;

  /// A reason
  ///
  /// In en, this message translates to:
  /// **'I do not use it enough'**
  String get leaveRare;

  /// A reason
  ///
  /// In en, this message translates to:
  /// **'Something is missing'**
  String get leaveMissing;

  /// A reason
  ///
  /// In en, this message translates to:
  /// **'Something did not work'**
  String get leaveBroken;

  /// A reason
  ///
  /// In en, this message translates to:
  /// **'I am moving to another tool'**
  String get leaveMoving;

  /// Text field
  ///
  /// In en, this message translates to:
  /// **'Anything else? (optional)'**
  String get leaveWords;

  /// After cancelling
  ///
  /// In en, this message translates to:
  /// **'Your plan is cancelled. You keep {plan} until {date}.'**
  String leaveDone(String plan, String date);

  /// After cancelling
  ///
  /// In en, this message translates to:
  /// **'Your plan has ended. You are on Free.'**
  String get leaveDoneNow;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Your plan was not cancelled. Try again.'**
  String get leaveFailed;

  /// Second step for a store
  ///
  /// In en, this message translates to:
  /// **'Your plan is billed by {store}. The last step happens on the screen of {store}.'**
  String leaveStore(String store);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Continue to {store}'**
  String leaveGoStore(String store);

  /// After coming back from the store
  ///
  /// In en, this message translates to:
  /// **'Your plan is still active.'**
  String get leaveStill;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get historyNone;

  /// Button to the page of the payment service
  ///
  /// In en, this message translates to:
  /// **'Billing details'**
  String get historyDetails;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get historyReceipt;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'There is no receipt for this payment.'**
  String get historyNoReceipt;

  /// State of a payment
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get historyPaid;

  /// State of a payment
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get historyRefunded;

  /// State of a payment
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get historyFailed;

  /// What was paid for
  ///
  /// In en, this message translates to:
  /// **'{plan}, {period}'**
  String historyFor(String plan, String period);

  /// In place of the list
  ///
  /// In en, this message translates to:
  /// **'Your receipts are in your account with {store}.'**
  String historyStore(String store);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open {store} subscriptions'**
  String historyStoreOpen(String store);

  /// In place of the list
  ///
  /// In en, this message translates to:
  /// **'This plan was not bought in this app. Its receipts are sent by email.'**
  String get historyOther;

  /// In place of the list
  ///
  /// In en, this message translates to:
  /// **'Only the owner and admins can see payments.'**
  String get historyClosed;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Your Pro trial ends on {date}. Nothing will be charged.'**
  String noticeTrialEnds(String date);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Your trial has ended. You are on Free. Nothing was deleted.'**
  String get noticeTrialOver;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Your plan renews on {date}.'**
  String noticeRenews(String date);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'We could not take your payment. Update your payment method by {date}.'**
  String noticeProblem(String date);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'This workspace is now on {plan}.'**
  String noticeBought(String plan);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'{plan} has ended. Nothing was deleted.'**
  String noticeEnded(String plan);

  /// Name of the settings screen with the people of the workspace
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// How many places of the plan are taken; both are numbers
  ///
  /// In en, this message translates to:
  /// **'{used} of {seats} seats used.'**
  String teamSeats(String used, String seats);

  /// Heading over the people of the workspace
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get teamPeople;

  /// Marks the signed-in person in the list of people
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get teamYou;

  /// Stands for a person who has not entered a name
  ///
  /// In en, this message translates to:
  /// **'New member'**
  String get teamNewMember;

  /// How many open leads belong to a person
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open lead} other{{count} open leads}}'**
  String teamOpenLeads(int count);

  /// A person who cannot open the workspace because of the plan
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get teamPausedPerson;

  /// Heading over invitations without an answer
  ///
  /// In en, this message translates to:
  /// **'Invitations waiting'**
  String get teamWaiting;

  /// Second line of an invitation that waits
  ///
  /// In en, this message translates to:
  /// **'{role} · Invited by {name} · Expires {date}'**
  String teamInvitationLine(String role, String name, String date);

  /// Button that opens the invitation form
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get teamInvite;

  /// Heading over the list of roles
  ///
  /// In en, this message translates to:
  /// **'What each role can do'**
  String get teamRoles;

  /// Role: the person the workspace belongs to
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// Role: may change almost everything
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// Role: works with leads and documents
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roleMember;

  /// What an owner can do
  ///
  /// In en, this message translates to:
  /// **'Everything, with the plan, the team and deleting the workspace.'**
  String get roleOwnerLine;

  /// What an admin can do
  ///
  /// In en, this message translates to:
  /// **'Everything except deleting the workspace or changing its owner.'**
  String get roleAdminLine;

  /// What a member can do
  ///
  /// In en, this message translates to:
  /// **'Leads, clients, documents, projects and approvals. No team, billing or workspace settings.'**
  String get roleMemberLine;

  /// Title on the team screen when the plan is for one person
  ///
  /// In en, this message translates to:
  /// **'Work with your team'**
  String get teamPlanTitle;

  /// What the Team plan brings
  ///
  /// In en, this message translates to:
  /// **'The Team plan has room for 5 people, with roles and leads and tasks that belong to a person.'**
  String get teamPlanText;

  /// Shown when the team has one person
  ///
  /// In en, this message translates to:
  /// **'It is just you so far. Invite the people you work with.'**
  String get teamJustYou;

  /// Shown instead of the invite button
  ///
  /// In en, this message translates to:
  /// **'All 5 seats are in use. Remove a person or cancel an invitation to add someone.'**
  String get teamFull;

  /// Explains paused people after the Team plan ended
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person is paused} other{{count} people are paused}}. They cannot open the workspace until it is on Team again. Nothing of theirs was deleted.'**
  String teamPausedText(int count);

  /// Label of the field for the addresses to invite
  ///
  /// In en, this message translates to:
  /// **'Email addresses'**
  String get teamAddresses;

  /// Help under the field for addresses
  ///
  /// In en, this message translates to:
  /// **'One or more, separated by commas or new lines.'**
  String get teamAddressesHelp;

  /// Label of the choice of a role
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get teamRole;

  /// Label of the note in an invitation
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get teamNote;

  /// How many more people fit
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat left} other{{count} seats left}}'**
  String teamSeatsLeft(int count);

  /// Heading over the text of the invitation email
  ///
  /// In en, this message translates to:
  /// **'This is the email they will get'**
  String get teamMailTitle;

  /// Subject of the invitation email
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to {workspace} on Tapish'**
  String teamMailSubject(String name, String workspace);

  /// First line of the invitation email
  ///
  /// In en, this message translates to:
  /// **'{name} ({email}) invited you to join {workspace} on Tapish as {role}.'**
  String teamMailBody(String name, String email, String workspace, String role);

  /// The note of the inviter in the email
  ///
  /// In en, this message translates to:
  /// **'{name} wrote: {note}'**
  String teamMailNote(String name, String note);

  /// Last line of the invitation email
  ///
  /// In en, this message translates to:
  /// **'The invitation works for 7 days. If you do not know {name}, ignore this email.'**
  String teamMailEnd(String name);

  /// Button that sends the invitations
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Send 1 invitation} other{Send {count} invitations}}'**
  String teamSend(int count);

  /// Said after invitations went out
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Invitation sent.} other{{count} invitations sent.}}'**
  String teamSent(int count);

  /// Problem with one address
  ///
  /// In en, this message translates to:
  /// **'{email} does not look like an email address.'**
  String teamNotAddress(String email);

  /// Problem with one address
  ///
  /// In en, this message translates to:
  /// **'{email} is already in this workspace.'**
  String teamIsMember(String email);

  /// Problem with one address
  ///
  /// In en, this message translates to:
  /// **'{email} already has an invitation. Send it again from the Team screen.'**
  String teamIsInvited(String email);

  /// Problem with one address
  ///
  /// In en, this message translates to:
  /// **'That is your own address.'**
  String get teamIsYours;

  /// Problem with one address
  ///
  /// In en, this message translates to:
  /// **'{email} has asked not to get invitations. No email was sent.'**
  String teamIsStopped(String email);

  /// More addresses than free places
  ///
  /// In en, this message translates to:
  /// **'You have {n} seats left. Remove some addresses.'**
  String teamTooMany(int n);

  /// Limit of invitations for one day
  ///
  /// In en, this message translates to:
  /// **'This workspace has sent 20 invitations today. You can send more tomorrow.'**
  String get teamEnoughToday;

  /// A change of the team failed
  ///
  /// In en, this message translates to:
  /// **'This did not work. Try again.'**
  String get teamFailed;

  /// Inviting without the Team plan
  ///
  /// In en, this message translates to:
  /// **'This workspace is not on the Team plan.'**
  String get teamNoPlan;

  /// Sends an invitation once more
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get teamSendAgain;

  /// Said after an invitation was sent again
  ///
  /// In en, this message translates to:
  /// **'Invitation sent again. It works for 7 more days.'**
  String get teamSentAgain;

  /// Refusal of sending again too soon
  ///
  /// In en, this message translates to:
  /// **'An invitation can be sent again once an hour.'**
  String get teamWaitHour;

  /// Takes an invitation back
  ///
  /// In en, this message translates to:
  /// **'Cancel invitation'**
  String get teamCancelInvitation;

  /// Said after an invitation was taken back
  ///
  /// In en, this message translates to:
  /// **'Invitation cancelled.'**
  String get teamCancelled;

  /// Button that saves a new role
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get teamChangeRole;

  /// Said after a role was changed
  ///
  /// In en, this message translates to:
  /// **'{name} is now {role}.'**
  String teamRoleChanged(String name, String role);

  /// Warning before an admin lowers their own role
  ///
  /// In en, this message translates to:
  /// **'You will lose access to team, billing and workspace settings.'**
  String get teamLowerOwn;

  /// Button that removes a person
  ///
  /// In en, this message translates to:
  /// **'Remove from workspace'**
  String get teamRemove;

  /// Title of the question before removing a person
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String teamRemoveTitle(String name);

  /// What removing does
  ///
  /// In en, this message translates to:
  /// **'{name} loses access at once.'**
  String teamRemoveLine(String name);

  /// What happens to the open work; both are numbers
  ///
  /// In en, this message translates to:
  /// **'Open leads: {leads}. Open tasks: {tasks}. They go to the person you choose.'**
  String teamRemoveOpen(String leads, String tasks);

  /// What happens to running sequences
  ///
  /// In en, this message translates to:
  /// **'Follow-ups they started are paused, so you can check them first.'**
  String get teamRemoveRunning;

  /// Label of the choice of the next person
  ///
  /// In en, this message translates to:
  /// **'Give their open leads and tasks to'**
  String get teamHeir;

  /// A record that belongs to no person
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get teamNobody;

  /// Said after a person was removed
  ///
  /// In en, this message translates to:
  /// **'{name} was removed.'**
  String teamRemoved(String name);

  /// Button that confirms removing a person
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get teamRemoveGo;

  /// Button to leave a workspace
  ///
  /// In en, this message translates to:
  /// **'Leave workspace'**
  String get teamLeave;

  /// Title of the question before leaving
  ///
  /// In en, this message translates to:
  /// **'Leave {workspace}?'**
  String teamLeaveTitle(String workspace);

  /// What leaving does
  ///
  /// In en, this message translates to:
  /// **'Your open leads and tasks go to {name}. You lose access at once.'**
  String teamLeaveText(String name);

  /// Said after leaving
  ///
  /// In en, this message translates to:
  /// **'You left {workspace}.'**
  String teamLeft(String workspace);

  /// Button to give the workspace to somebody else
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership'**
  String get teamTransfer;

  /// What a transfer means
  ///
  /// In en, this message translates to:
  /// **'The new owner will control the plan, the team and the deletion of this workspace. You will become an Admin. The plan stays with the workspace.'**
  String get teamTransferText;

  /// Label of the choice of the new owner
  ///
  /// In en, this message translates to:
  /// **'New owner'**
  String get teamNewOwner;

  /// Button that asks the chosen person
  ///
  /// In en, this message translates to:
  /// **'Ask to take over'**
  String get teamAskOwner;

  /// Said after a person was asked to take over
  ///
  /// In en, this message translates to:
  /// **'They have 7 days to answer.'**
  String get teamOwnerAsked;

  /// Shown while a transfer has no answer
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to accept ownership.'**
  String teamOwnerWaits(String name);

  /// Takes the question back
  ///
  /// In en, this message translates to:
  /// **'Cancel the transfer'**
  String get teamOwnerCancel;

  /// Shown to the person who is asked
  ///
  /// In en, this message translates to:
  /// **'{name} wants to make you the owner of this workspace.'**
  String teamOwnerYou(String name);

  /// What it means to accept
  ///
  /// In en, this message translates to:
  /// **'You would control the plan, the team and the deletion of the workspace.'**
  String get teamOwnerYouText;

  /// Accepts to become the owner
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get teamAccept;

  /// Says no to an invitation or a transfer
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get teamDecline;

  /// Said after accepting
  ///
  /// In en, this message translates to:
  /// **'You are now the owner.'**
  String get teamOwnerNow;

  /// Why a person cannot become the owner
  ///
  /// In en, this message translates to:
  /// **'A person can own 3 workspaces at most.'**
  String get teamOwnsEnough;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'make someone an Admin'**
  String get teamInviteAdminWhy;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'give this workspace to someone else'**
  String get teamTransferWhy;

  /// Shown to a member on a screen for managers
  ///
  /// In en, this message translates to:
  /// **'Only the owner and Admins can open this.'**
  String get managersOnly;

  /// Title of the page of an invitation
  ///
  /// In en, this message translates to:
  /// **'You are invited'**
  String get invitationTitle;

  /// Says who invited the person to what
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to join {workspace} on Tapish as {role}.'**
  String invitationText(String name, String workspace, String role);

  /// Button for an invited person without an account
  ///
  /// In en, this message translates to:
  /// **'Create an account to join'**
  String get invitationCreate;

  /// Button for an invited person with an account
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get invitationHave;

  /// Button that accepts an invitation
  ///
  /// In en, this message translates to:
  /// **'Join {workspace}'**
  String invitationJoin(String workspace);

  /// The wrong person is signed in
  ///
  /// In en, this message translates to:
  /// **'This invitation was sent to {email}. You are signed in as {mine}.'**
  String invitationOther(String email, String mine);

  /// Another way for the wrong person
  ///
  /// In en, this message translates to:
  /// **'Or ask {name} to invite {mine}.'**
  String invitationOtherAsk(String name, String mine);

  /// Button for the wrong person
  ///
  /// In en, this message translates to:
  /// **'Sign out and use the invited address'**
  String get invitationSwitch;

  /// Said after declining
  ///
  /// In en, this message translates to:
  /// **'Invitation declined.'**
  String get invitationDeclined;

  /// State of an old invitation
  ///
  /// In en, this message translates to:
  /// **'This invitation has expired. Ask {name} to send a new one.'**
  String invitationEnded(String name);

  /// State of an invitation that was taken back
  ///
  /// In en, this message translates to:
  /// **'This invitation was cancelled.'**
  String get invitationCancelled;

  /// State of a used invitation
  ///
  /// In en, this message translates to:
  /// **'This invitation was already used.'**
  String get invitationUsed;

  /// The workspace is being deleted
  ///
  /// In en, this message translates to:
  /// **'This workspace is no longer available.'**
  String get invitationGone;

  /// The workspace is not on the Team plan
  ///
  /// In en, this message translates to:
  /// **'This workspace cannot add people right now. Ask {name}.'**
  String invitationClosed(String name);

  /// The link is wrong
  ///
  /// In en, this message translates to:
  /// **'This invitation link is not valid. Check that you copied the whole link.'**
  String get invitationBroken;

  /// The invitation cannot load
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect and open the link again.'**
  String get invitationOffline;

  /// Button that opens the app
  ///
  /// In en, this message translates to:
  /// **'Open Tapish'**
  String get invitationOpen;

  /// Title of the page to stop invitation emails
  ///
  /// In en, this message translates to:
  /// **'Stop invitations'**
  String get invitationStopTitle;

  /// What stopping does for one workspace
  ///
  /// In en, this message translates to:
  /// **'You will get no more invitations from this workspace.'**
  String get invitationStopOne;

  /// What stopping does for all workspaces
  ///
  /// In en, this message translates to:
  /// **'You will get no more invitations from any workspace on Tapish.'**
  String get invitationStopAll;

  /// Button that stops the emails
  ///
  /// In en, this message translates to:
  /// **'Stop invitations'**
  String get invitationStopGo;

  /// Said after stopping
  ///
  /// In en, this message translates to:
  /// **'Done. You will get no more of these emails.'**
  String get invitationStopped;

  /// Title of the list of workspaces
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get workspaces;

  /// Spoken name of the button that opens the list; name is the open workspace
  ///
  /// In en, this message translates to:
  /// **'Switch workspace. {name}'**
  String workspacesOpen(String name);

  /// Second line of a workspace in the list
  ///
  /// In en, this message translates to:
  /// **'{role} · {plan}'**
  String workspaceLine(String role, String plan);

  /// Second line when two workspaces have one name
  ///
  /// In en, this message translates to:
  /// **'{role} · {plan} · Owner: {name}'**
  String workspaceOwnerLine(String role, String plan, String name);

  /// Marks the open workspace in the list
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get workspaceNow;

  /// Unread notifications in another workspace
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread} other{{count} unread}}'**
  String workspaceUnread(int count);

  /// The person cannot open this workspace now
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get workspacePaused;

  /// Said when a paused workspace is picked
  ///
  /// In en, this message translates to:
  /// **'{workspace} is on a plan for one person. Ask {name} to move it to the Team plan.'**
  String workspacePausedText(String workspace, String name);

  /// Said after another workspace opened
  ///
  /// In en, this message translates to:
  /// **'Switched to {workspace}.'**
  String workspaceSwitched(String workspace);

  /// Said after the person was removed
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to {workspace}.'**
  String workspaceLost(String workspace);

  /// Button that opens the form for another workspace
  ///
  /// In en, this message translates to:
  /// **'Create a workspace'**
  String get workspaceNew;

  /// Explains what a workspace is
  ///
  /// In en, this message translates to:
  /// **'A workspace is one business. It has its own leads, clients, documents, team and plan. A new one has Pro features free for 21 days.'**
  String get workspaceNewText;

  /// Button that makes the workspace
  ///
  /// In en, this message translates to:
  /// **'Create workspace'**
  String get workspaceMake;

  /// Limit of workspaces
  ///
  /// In en, this message translates to:
  /// **'You own 3 workspaces, which is the most one person can own. Delete one, or pass one to someone else, to create another.'**
  String get workspaceMost;

  /// An invitation in the list of workspaces
  ///
  /// In en, this message translates to:
  /// **'{workspace} invited you as {role}'**
  String workspaceInvites(String workspace, String role);

  /// Title of the card for a person who has just joined
  ///
  /// In en, this message translates to:
  /// **'Welcome to {workspace}'**
  String welcomeTo(String workspace);

  /// Who invited the person
  ///
  /// In en, this message translates to:
  /// **'{name} added you as {role}.'**
  String welcomeAdded(String name, String role);

  /// What the new admin can do
  ///
  /// In en, this message translates to:
  /// **'You can do everything except delete the workspace or change its owner.'**
  String get welcomeAdmin;

  /// What the new member can do
  ///
  /// In en, this message translates to:
  /// **'You can work on leads, proposals, projects and invoices, and approve what Tapish prepares.'**
  String get welcomeMember;

  /// Label of the choice of the person a lead or task belongs to
  ///
  /// In en, this message translates to:
  /// **'Assign to'**
  String get assignTo;

  /// A person who is no longer in the workspace
  ///
  /// In en, this message translates to:
  /// **'{name} (removed)'**
  String personGone(String name);

  /// Shows only what belongs to the person or to nobody
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get mineOnly;

  /// Shows what belongs to anybody
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'A lead was assigned to you: {title}'**
  String noticeLeadYours(String title);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'A task was assigned to you: {title}'**
  String noticeTaskYours(String title);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{name} joined the workspace'**
  String noticeJoined(String name);

  /// Notification; name is an address
  ///
  /// In en, this message translates to:
  /// **'{name} declined the invitation'**
  String noticeDeclined(String name);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{name} left the workspace'**
  String noticeLeft(String name);

  /// Notification about a new role
  ///
  /// In en, this message translates to:
  /// **'You are now {role}'**
  String noticeRole(String role);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{name} wants to make you the owner'**
  String noticeOwnerAsk(String name);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{name} is now the owner'**
  String noticeOwnerYes(String name);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{name} declined to become the owner'**
  String noticeOwnerNo(String name);

  /// Choice of notifications to get
  ///
  /// In en, this message translates to:
  /// **'Changes in the team'**
  String get noticeKindTeam;

  /// Closes a window
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Greeting when no name is known
  ///
  /// In en, this message translates to:
  /// **'Good morning.'**
  String get greetingMorningPlain;

  /// Greeting when no name is known
  ///
  /// In en, this message translates to:
  /// **'Good afternoon.'**
  String get greetingAfternoonPlain;

  /// Greeting when no name is known
  ///
  /// In en, this message translates to:
  /// **'Good evening.'**
  String get greetingEveningPlain;

  /// The place with the reports
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// Line under Analytics in More
  ///
  /// In en, this message translates to:
  /// **'What your leads, proposals and invoices came to'**
  String get moreAnalytics;

  /// A change that waits to be sent
  ///
  /// In en, this message translates to:
  /// **'Cost of finding work'**
  String get changeCost;

  /// A report
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// A report
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get tabTime;

  /// A report about what the app did by itself
  ///
  /// In en, this message translates to:
  /// **'Done for you'**
  String get tabAutopilot;

  /// A report about one week
  ///
  /// In en, this message translates to:
  /// **'Your week'**
  String get tabWeek;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get range7;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get range30;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get range90;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get rangeThisMonth;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get rangeLastMonth;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'This quarter'**
  String get rangeQuarter;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get rangeYear;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get range12;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get rangeAll;

  /// A period
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get rangeCustom;

  /// Two dates
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String rangeDates(String from, String to);

  /// Title of a dialog
  ///
  /// In en, this message translates to:
  /// **'Period and filters'**
  String get rangeTitle;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get rangeLabel;

  /// Label of a date or of a lower amount
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get rangeFrom;

  /// Label of a date or of an upper amount
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get rangeTo;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Choose a period of 5 years or less.'**
  String get rangeTooLong;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get rangeReset;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get showResults;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Compare with'**
  String get compareLabel;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'The period before'**
  String get comparePrevious;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'The same dates last year'**
  String get compareYear;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get compareNone;

  /// Under the period
  ///
  /// In en, this message translates to:
  /// **'Compared with {from} to {to}'**
  String comparedWith(String from, String to);

  /// Under the period
  ///
  /// In en, this message translates to:
  /// **'Not compared'**
  String get notCompared;

  /// Help under the choice
  ///
  /// In en, this message translates to:
  /// **'All time is not compared with anything.'**
  String get allTimeAlone;

  /// Under the period
  ///
  /// In en, this message translates to:
  /// **'Days are counted in {zone} time.'**
  String countedIn(String zone);

  /// Label of a filter
  ///
  /// In en, this message translates to:
  /// **'How it came in'**
  String get filterSource;

  /// Where a client is from
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get filterOrigin;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Score band'**
  String get filterBand;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get filterSkill;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get filterClient;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get filterMember;

  /// Choice of a filter
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// A filter in use
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String filterIs(String label, String value);

  /// Spoken label
  ///
  /// In en, this message translates to:
  /// **'Remove the filter {name}'**
  String removeFilter(String name);

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get sourceEmail;

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'Web form'**
  String get sourceForm;

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'CSV file'**
  String get sourceImport;

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'Webhook'**
  String get sourceWebhook;

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'API'**
  String get sourceApi;

  /// How a lead came in
  ///
  /// In en, this message translates to:
  /// **'Job board'**
  String get sourceBoard;

  /// A lead without an origin
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get originNone;

  /// A cost that belongs to no single origin
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get originGeneral;

  /// A group of leads
  ///
  /// In en, this message translates to:
  /// **'No matching skill'**
  String get skillNone;

  /// A rate
  ///
  /// In en, this message translates to:
  /// **'{n}%'**
  String percentOf(int n);

  /// A rate that is not zero
  ///
  /// In en, this message translates to:
  /// **'under 1%'**
  String get underOne;

  /// How many of how many
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole}'**
  String partOf(String part, String whole);

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String lengthMinutes(int n);

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String lengthHours(int n);

  /// A length of time
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String lengthHoursMinutes(String hours, String minutes);

  /// A length of time; number has one decimal
  ///
  /// In en, this message translates to:
  /// **'{number} days'**
  String lengthDays(String number);

  /// An average number of days
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String wholeDays(int n);

  /// In place of a rate
  ///
  /// In en, this message translates to:
  /// **'A rate needs at least 10. So far there are {n}.'**
  String rateTooFew(int n);

  /// In place of an average
  ///
  /// In en, this message translates to:
  /// **'An average needs at least 3. So far there are {n}.'**
  String averageTooFew(int n);

  /// In a cell in place of a rate
  ///
  /// In en, this message translates to:
  /// **'Needs 10'**
  String get needsTen;

  /// In a cell in place of an average
  ///
  /// In en, this message translates to:
  /// **'Needs 3'**
  String get needsThree;

  /// Against the period before
  ///
  /// In en, this message translates to:
  /// **'up {by}'**
  String changeUp(String by);

  /// Against the period before
  ///
  /// In en, this message translates to:
  /// **'down {by}'**
  String changeDown(String by);

  /// Against the period before
  ///
  /// In en, this message translates to:
  /// **'no change'**
  String get changeSame;

  /// A difference between two rates
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 point} other{{n} points}}'**
  String changePoints(int n);

  /// A length of time became shorter
  ///
  /// In en, this message translates to:
  /// **'{by} faster'**
  String changeFaster(String by);

  /// A length of time became longer
  ///
  /// In en, this message translates to:
  /// **'{by} slower'**
  String changeSlower(String by);

  /// A change from nothing
  ///
  /// In en, this message translates to:
  /// **'{by}, from 0'**
  String changeFromZero(String by);

  /// A change and its share, such as 4 (+25%)
  ///
  /// In en, this message translates to:
  /// **'{by} ({share})'**
  String changeWithShare(String by, String share);

  /// Under a number
  ///
  /// In en, this message translates to:
  /// **'No comparison: too little in the earlier period.'**
  String get changeNoData;

  /// Title and button
  ///
  /// In en, this message translates to:
  /// **'How this is counted'**
  String get howCounted;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'The records behind it'**
  String get recordsBehind;

  /// Under a list that is cut
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{And 1 more.} other{And {n} more.}}'**
  String recordsMore(int n);

  /// Under the definition
  ///
  /// In en, this message translates to:
  /// **'No records in this period.'**
  String get recordsNone;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Leads captured'**
  String get mLeads;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Every lead that came in during the period, with those you dismissed or put to sleep.'**
  String get mLeadsText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get mContacted;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads that were moved on from New, or whose client you wrote to.'**
  String get mContactedText;

  /// A step
  ///
  /// In en, this message translates to:
  /// **'Proposal sent'**
  String get mProposalStep;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these leads, those that reached Proposal sent or a later stage. A won lead counts here too.'**
  String get mProposalStepText;

  /// A step
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get mWonStep;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these leads, those that are won now.'**
  String get mWonStepText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get mOpen;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these leads, those that are not won, lost or dismissed.'**
  String get mOpenText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Leads won'**
  String get mWon;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads that were marked as won in the period, whenever they came in. The amount is what they were won for.'**
  String get mWonText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Leads lost'**
  String get mLost;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads that were marked as lost in the period.'**
  String get mLostText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Win rate'**
  String get mWinRate;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads won, divided by leads won and lost in the period. Open and dismissed leads are left out.'**
  String get mWinRateText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Reply rate'**
  String get mReplyRate;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of the leads you first contacted in the period, those that answered. Leads of the last 7 days are left out, because they may still answer.'**
  String get mReplyRateText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Time to first contact'**
  String get mResponse;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The middle value of the time from a lead coming in to your first contact, in clock time. Imported leads are left out, because the import time is not when the lead arrived.'**
  String get mResponseText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Answered within 1 hour'**
  String get mWithinHour;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads you first contacted at most 1 hour after they came in.'**
  String get mWithinHourText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Answered within 24 hours'**
  String get mWithinDay;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Leads you first contacted at most 24 hours after they came in.'**
  String get mWithinDayText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Average deal'**
  String get mDeal;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The amounts of the leads won in the period, divided by their number, for each currency. It needs at least 3.'**
  String get mDealText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Cost per win'**
  String get mCostPerWin;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What you entered as spent on finding work in the period, divided by the leads won in it. It does not count your time.'**
  String get mCostPerWinText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Spent on finding work'**
  String get mSpent;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The costs you entered for the period.'**
  String get mSpentText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Proposals sent'**
  String get mSent;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Proposals that went out for the first time in the period. Those you pasted into a marketplace are in the leads report, not here.'**
  String get mSentText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Viewed'**
  String get mViewed;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these proposals, those whose link was opened at least once. It may have been opened by someone the client sent it to.'**
  String get mViewedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get mAccepted;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these proposals, those the client accepted.'**
  String get mAcceptedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get mDeclined;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these proposals, those the client declined.'**
  String get mDeclinedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get mExpired;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these proposals, those whose date passed without an answer.'**
  String get mExpiredText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get mWaiting;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of these proposals, those that were sent or viewed and not answered.'**
  String get mWaitingText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'View rate'**
  String get mViewRate;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Proposals viewed, divided by proposals sent in the period.'**
  String get mViewRateText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Acceptance rate'**
  String get mAcceptRate;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Proposals accepted, divided by proposals sent in the period.'**
  String get mAcceptRateText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Time to first view'**
  String get mToView;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The middle value of the time from sending a proposal to its first opening.'**
  String get mToViewText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Time to a yes'**
  String get mToAccept;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The middle value of the time from sending a proposal to its acceptance.'**
  String get mToAcceptText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Invoiced'**
  String get mInvoiced;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The totals of the invoices dated in the period, with tax. Drafts and voided invoices are left out.'**
  String get mInvoicedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get mPaid;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Payments received in the period, less refunds. Amounts you wrote off are left out.'**
  String get mPaidText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Outstanding now'**
  String get mOutstanding;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What is still to be paid on all sent invoices today, whatever the period.'**
  String get mOutstandingText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get mOverdue;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What is still to be paid on invoices whose due date has passed.'**
  String get mOverdueText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Not due yet'**
  String get mNotDue;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What is still to be paid on invoices whose due date has not passed.'**
  String get mNotDueText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Average days to payment'**
  String get mDaysToPay;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Days from the date of an invoice to the payment that settled it, on average, for the invoices settled in the period.'**
  String get mDaysToPayText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Paid late'**
  String get mPaidLate;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Of the invoices settled in the period, those paid after their due date.'**
  String get mPaidLateText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Still unpaid'**
  String get mUnpaid;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What is still to be paid today on the invoices of that month.'**
  String get mUnpaidText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Hours tracked'**
  String get mHours;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The time entries of the period. A clock that runs counts up to now.'**
  String get mHoursText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Billable'**
  String get mBillable;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The time entries of the period that are marked as billable.'**
  String get mBillableText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Not billable'**
  String get mNotBillable;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The time entries of the period that are not marked as billable.'**
  String get mNotBillableText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Earned per hour'**
  String get mHourly;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What was invoiced for a project before tax, divided by all hours tracked on it, billable or not. It uses the whole life of the project, so that work and billing line up.'**
  String get mHourlyText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get mExpected;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Unpaid invoices, recurring invoices and milestones with a date up to the end of the time you chose. It is a sum of your own records, not a promise that a client pays on time.'**
  String get mExpectedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Done for you'**
  String get mDone;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'What the app did by itself in the period. Each is listed under Automations, Activity.'**
  String get mDoneText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get mUndone;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Automatic actions that a person took back in the period. They still count where they were done.'**
  String get mUndoneText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Prepared'**
  String get mPrepared;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Items the app prepared by itself and put up for your yes.'**
  String get mPreparedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get mApproved;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Prepared items that somebody approved in the period.'**
  String get mApprovedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get mSkipped;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Prepared items that somebody skipped in the period.'**
  String get mSkippedText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'No longer needed'**
  String get mGone;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'Prepared items that ended by themselves, because their reason or their time was over.'**
  String get mGoneText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Typical wait for a yes'**
  String get mWait;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The middle value of the time an item waited until somebody approved or skipped it.'**
  String get mWaitText;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Best lead source'**
  String get bestSource;

  /// What the number means
  ///
  /// In en, this message translates to:
  /// **'The group with the highest win rate among those with at least 10 won and lost leads in the period.'**
  String get bestSourceText;

  /// The best group
  ///
  /// In en, this message translates to:
  /// **'By origin: {name}, {rate} ({part} of {whole} won)'**
  String bestOrigin(String name, String rate, String part, String whole);

  /// The best group
  ///
  /// In en, this message translates to:
  /// **'By how it came in: {name}, {rate} ({part} of {whole} won)'**
  String bestWay(String name, String rate, String part, String whole);

  /// No best group yet
  ///
  /// In en, this message translates to:
  /// **'A source needs at least 10 won or lost leads to be named. The closest is {name}, with {n}.'**
  String bestTooFew(String name, int n);

  /// No best group yet
  ///
  /// In en, this message translates to:
  /// **'A source needs at least 10 won or lost leads to be named.'**
  String get bestNothing;

  /// Every group has a rate of zero
  ///
  /// In en, this message translates to:
  /// **'No source has a win in this period.'**
  String get bestNoWin;

  /// A number
  ///
  /// In en, this message translates to:
  /// **'Expected in the next {n} days'**
  String expectedDays(int n);

  /// No forecast
  ///
  /// In en, this message translates to:
  /// **'Nothing expected in the next {n} days.'**
  String nothingExpected(int n);

  /// No forecast
  ///
  /// In en, this message translates to:
  /// **'Send an invoice, give a milestone a date or start a recurring invoice, and it shows here.'**
  String get nothingExpectedText;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'See the forecast'**
  String get seeForecast;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'See what was done'**
  String get seeDone;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'See the leads report'**
  String get seeLeads;

  /// A sentence
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Tapish did nothing by itself in this period.} =1{Tapish did 1 thing by itself in this period.} other{Tapish did {n} things by itself in this period.}}'**
  String doneInPeriod(int n);

  /// A sentence
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nothing waits for your yes.} =1{1 item waits for your yes.} other{{n} items wait for your yes.}}'**
  String waitingForYou(int n);

  /// A sentence
  ///
  /// In en, this message translates to:
  /// **'The oldest has waited {time}.'**
  String oldestWaits(String time);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What became of the leads of this period'**
  String get funnelTitle;

  /// Between two steps
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole} moved on ({rate})'**
  String funnelMoved(String part, String whole, String rate);

  /// Between two steps with too few leads for a rate
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole} moved on'**
  String funnelFew(String part, String whole);

  /// Under the funnel
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{None of these leads is still open.} =1{1 of these leads is still open, so these numbers can still rise.} other{{n} of these leads are still open, so these numbers can still rise.}}'**
  String funnelOpen(int n);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Is the score helping?'**
  String get scoreTitle;

  /// A finding
  ///
  /// In en, this message translates to:
  /// **'Higher scores won more often in this period.'**
  String get scoreHelps;

  /// A finding
  ///
  /// In en, this message translates to:
  /// **'Higher scores did not win more often in this period. You may want to change your scoring rules.'**
  String get scoreDoesNot;

  /// Too little data
  ///
  /// In en, this message translates to:
  /// **'Two bands need at least 10 won or lost leads each before this can be told.'**
  String get scoreFew;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'When I decided'**
  String get scoreThen;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'With the rules of today'**
  String get scoreNow;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'Open scoring rules'**
  String get openRules;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Results by group'**
  String get groupTitle;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'How it came in'**
  String get groupSource;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get groupOrigin;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get groupSkill;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Score band'**
  String get groupBand;

  /// Under a table
  ///
  /// In en, this message translates to:
  /// **'A lead can count under more than one skill, so the rows can add up to more than all leads.'**
  String get groupSkillNote;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get colWon;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get colLost;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Captured'**
  String get colCaptured;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Hours in the period'**
  String get colHours;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Hours in total'**
  String get colAllHours;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Invoiced before tax'**
  String get colInvoicedAll;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get colMonth;

  /// A row for the groups that are not shown
  ///
  /// In en, this message translates to:
  /// **'Other ({n})'**
  String colOther(int n);

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get colWeek;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Agreed'**
  String get colAgreed;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get colInvoices;

  /// In place of a cost per win
  ///
  /// In en, this message translates to:
  /// **'No win yet'**
  String get costNoWin;

  /// An origin without costs
  ///
  /// In en, this message translates to:
  /// **'Nothing entered'**
  String get costNothing;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Costs of finding work'**
  String get costTitle;

  /// No costs yet
  ///
  /// In en, this message translates to:
  /// **'Add what you spend to find work, such as bidding credits, job board fees or ads, to see what a win costs.'**
  String get costEmpty;

  /// In place of a cost per win
  ///
  /// In en, this message translates to:
  /// **'Your costs are in more than one currency, so there is no single cost per win.'**
  String get costMixed;

  /// In place of a cost per win
  ///
  /// In en, this message translates to:
  /// **'An average needs at least 3 wins. So far there are {n}.'**
  String costFewWins(int n);

  /// Under the cost per win
  ///
  /// In en, this message translates to:
  /// **'Only the money you entered counts, not your time.'**
  String get costNote;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Add or change costs'**
  String get costEdit;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Add a cost'**
  String get costAdd;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Change this cost'**
  String get costChange;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get costAmount;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get costDay;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get costNoteLabel;

  /// Example in a field
  ///
  /// In en, this message translates to:
  /// **'For example: bidding credits, December'**
  String get costHint;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Choose today or an earlier date.'**
  String get costFuture;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'Cost removed'**
  String get costRemoved;

  /// A line of a cost
  ///
  /// In en, this message translates to:
  /// **'{origin} · {day}'**
  String costOf(String origin, String day);

  /// No invoices
  ///
  /// In en, this message translates to:
  /// **'Your billing numbers show here once you send an invoice.'**
  String get moneyEmpty;

  /// No invoices, in the overview
  ///
  /// In en, this message translates to:
  /// **'No invoices yet.'**
  String get moneyEmptyOne;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Overdue by age'**
  String get overdueByAge;

  /// An age
  ///
  /// In en, this message translates to:
  /// **'1 to 7 days'**
  String get late7;

  /// An age
  ///
  /// In en, this message translates to:
  /// **'8 to 30 days'**
  String get late30;

  /// An age
  ///
  /// In en, this message translates to:
  /// **'31 to 60 days'**
  String get late60;

  /// An age
  ///
  /// In en, this message translates to:
  /// **'More than 60 days'**
  String get lateMore;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get byMonth;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'By client'**
  String get byClient;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'By project'**
  String get byProject;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'By week'**
  String get byWeek;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Tax on invoices'**
  String get taxTitle;

  /// Under the heading
  ///
  /// In en, this message translates to:
  /// **'The tax lines of your invoices, added up. Tapish does not work out which tax applies or what you owe.'**
  String get taxText;

  /// A tax with its rate
  ///
  /// In en, this message translates to:
  /// **'{label} {rate}'**
  String taxLine(String label, String rate);

  /// No times
  ///
  /// In en, this message translates to:
  /// **'Track time on a project to see what you really earn per hour.'**
  String get timeEmpty;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open Time'**
  String get openTime;

  /// In place of an hourly rate
  ///
  /// In en, this message translates to:
  /// **'No invoice yet'**
  String get rateNoInvoice;

  /// In place of an hourly rate
  ///
  /// In en, this message translates to:
  /// **'Needs 1 hour'**
  String get rateNoHours;

  /// In place of an hourly rate
  ///
  /// In en, this message translates to:
  /// **'More than one currency'**
  String get rateMixed;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Next 30 days'**
  String get next30;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Next 60 days'**
  String get next60;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Next 90 days'**
  String get next90;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Invoiced, not yet paid'**
  String get invoicedOpen;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Overdue now'**
  String get lateNow;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Due in this time'**
  String get dueInside;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Due later, not counted'**
  String get dueLater;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Agreed, not yet invoiced'**
  String get agreedOpen;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Recurring invoices'**
  String get recurringRow;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestonesRow;

  /// Row
  ///
  /// In en, this message translates to:
  /// **'Milestones without a date, not counted'**
  String get milestonesNoDate;

  /// Under the forecast
  ///
  /// In en, this message translates to:
  /// **'This is an estimate from your own records: unpaid invoices, recurring invoices and milestones. It is not a promise that a client pays on time. Open leads are never part of it.'**
  String get estimateNote;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'Open the pipeline forecast'**
  String get openPipelineForecast;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Sorted: leads moved, tagged or dismissed'**
  String get dgSorted;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Prepared: tasks, documents and questions'**
  String get dgPrepared;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Sent: emails and documents'**
  String get dgSent;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Follow-ups started, stopped and finished'**
  String get dgFollowUps;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Told you about something'**
  String get dgTold;

  /// A group of automatic actions
  ///
  /// In en, this message translates to:
  /// **'Could not be done'**
  String get dgFailed;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What was sent, by automation'**
  String get sentByTitle;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What waited for your yes'**
  String get approvalsTitle;

  /// Under the report
  ///
  /// In en, this message translates to:
  /// **'This report counts what happened. It does not estimate time saved, because Tapish cannot know how long a task would have taken you.'**
  String get noTimeSaved;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'Open the activity'**
  String get openActivity;

  /// One person in the workspace
  ///
  /// In en, this message translates to:
  /// **'Invite your team to compare numbers.'**
  String get teamEmpty;

  /// A member looks at the team report
  ///
  /// In en, this message translates to:
  /// **'You see your own numbers. The owner and admins see everybody.'**
  String get teamOwnOnly;

  /// A person who is not in the team any more
  ///
  /// In en, this message translates to:
  /// **'Someone who left'**
  String get teamGone;

  /// A line in the overview
  ///
  /// In en, this message translates to:
  /// **'Reports by person are part of the Team plan.'**
  String get teamPlanLine;

  /// A week
  ///
  /// In en, this message translates to:
  /// **'Week of {from} to {to}'**
  String weekOf(String from, String to);

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get weekLabel;

  /// Nothing happened
  ///
  /// In en, this message translates to:
  /// **'A quiet week. Nothing new and nothing waiting.'**
  String get weekQuiet;

  /// Under the running week
  ///
  /// In en, this message translates to:
  /// **'This week has not ended yet.'**
  String get weekEarlier;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Export to a CSV file'**
  String get exportTitle;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'What to export'**
  String get exportWhat;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'One row for each record'**
  String get exportRecords;

  /// Size of a file
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No rows} =1{1 row} other{{n} rows}}'**
  String exportRows(int n);

  /// Message
  ///
  /// In en, this message translates to:
  /// **'The file is ready'**
  String get exportDone;

  /// Name of a table
  ///
  /// In en, this message translates to:
  /// **'Steps from lead to win'**
  String get funnelStepsTable;

  /// In place of an amount when there is none
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get numberNone;

  /// A tax the client keeps back
  ///
  /// In en, this message translates to:
  /// **'{name}, withheld'**
  String taxKeptBack(String name);

  /// Heading over numbers of today, not of the week
  ///
  /// In en, this message translates to:
  /// **'As it is now'**
  String get weekNow;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'The reports could not be loaded'**
  String get reportsFailed;

  /// Text under it
  ///
  /// In en, this message translates to:
  /// **'Your records are safe. Try again.'**
  String get reportsFailedText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get costDelete;

  /// Column
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get colWhat;

  /// Column with a count
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get colTimes;

  /// In a filter that has values
  ///
  /// In en, this message translates to:
  /// **'Add another'**
  String get filterMore;

  /// Name of the assistant and its place.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistant;

  /// Sync details: what a waiting change is about.
  ///
  /// In en, this message translates to:
  /// **'Assistant conversation'**
  String get changeChat;

  /// What the assistant is, in the list of places.
  ///
  /// In en, this message translates to:
  /// **'Ask about your work and get changes prepared'**
  String get assistantLine;

  /// Opens the assistant about this record.
  ///
  /// In en, this message translates to:
  /// **'Ask the assistant'**
  String get astAsk;

  /// Under an answer; the records are counted, for example 3 leads, 1 invoice.
  ///
  /// In en, this message translates to:
  /// **'Used: {records}'**
  String astUsed(String records);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 lead} other{{n} leads}}'**
  String astLeads(int n);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 client} other{{n} clients}}'**
  String astClients(int n);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 document} other{{n} documents}}'**
  String astPapers(int n);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 task} other{{n} tasks}}'**
  String astTasks(int n);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 project} other{{n} projects}}'**
  String astProjects(int n);

  /// Counted records of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 report} other{{n} reports}}'**
  String astReports(int n);

  /// Counted records of other kinds of an answer.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 entry} other{{n} entries}}'**
  String astEntries(int n);

  /// Group of records an answer used.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get astReportsName;

  /// Title of the list of records an answer used.
  ///
  /// In en, this message translates to:
  /// **'Records used'**
  String get astUsedTitle;

  /// A record an answer used that was deleted.
  ///
  /// In en, this message translates to:
  /// **'Not here any more'**
  String get astDeleted;

  /// After pressing a record of an answer.
  ///
  /// In en, this message translates to:
  /// **'This record is not here any more.'**
  String get astGone;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Looking at your leads…'**
  String get astLookLeads;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Looking at your clients…'**
  String get astLookClients;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Checking documents…'**
  String get astLookPapers;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Checking invoices…'**
  String get astLookInvoices;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Checking tasks…'**
  String get astLookTasks;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Checking projects…'**
  String get astLookProjects;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Working out the numbers…'**
  String get astLookNumbers;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Looking at what Tapish did…'**
  String get astLookActivity;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Reading the record…'**
  String get astLookRecord;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Summarise this lead'**
  String get astAskLead;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Summarise this client'**
  String get astAskClient;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Summarise this document'**
  String get astAskPaper;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Summarise this project'**
  String get astAskProject;

  /// A question the app suggests about something Tapish did.
  ///
  /// In en, this message translates to:
  /// **'Why did this happen?'**
  String get astAskWhy;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'What should I follow up today?'**
  String get astAskFollow;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Which sources win most?'**
  String get astAskSources;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Draft a reminder for the oldest unpaid invoice'**
  String get astAskReminder;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'Which new leads are hot?'**
  String get astAskHot;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'How much am I owed, and by whom?'**
  String get astAskOwed;

  /// A question the app suggests.
  ///
  /// In en, this message translates to:
  /// **'What did Tapish do for me this week?'**
  String get astAskDone;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'That took too long, so I stopped. Nothing was changed.'**
  String get astTimedOut;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'The answer didn’t arrive. Nothing was changed.'**
  String get astLost;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'I can’t help with that one. Nothing was changed, and it didn’t count toward your monthly messages.'**
  String get astRefused;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'You stopped this one. Nothing was changed.'**
  String get astCancelled;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'This conversation is busy on another device. Try again in a moment.'**
  String get astBusy;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'That was a lot in a short time. Try again in a minute.'**
  String get astTooFast;

  /// A conversation with 40 messages.
  ///
  /// In en, this message translates to:
  /// **'This conversation is getting long. Start a new one to keep answers accurate.'**
  String get astFull;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'Your role in this workspace can’t use the assistant.'**
  String get astNoAccess;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'Shorten your message to 2,000 characters.'**
  String get astShorten;

  /// When AI help is off.
  ///
  /// In en, this message translates to:
  /// **'The assistant uses AI on our server. Turn on AI help to use it.'**
  String get astNeedsAi;

  /// Why there is no answer.
  ///
  /// In en, this message translates to:
  /// **'The assistant isn’t available right now. Nothing was changed. Your message is kept.'**
  String get astUnavailable;

  /// Monthly limit on the Free plan.
  ///
  /// In en, this message translates to:
  /// **'You’ve used all {most} assistant messages for this month. They reset on {day}. Pro includes 80 a month. Everything else in Tapish keeps working.'**
  String astLimitFree(String most, String day);

  /// Monthly limit on the Pro plan.
  ///
  /// In en, this message translates to:
  /// **'You’ve used all {most} assistant messages for this month. They reset on {day}. Team includes 300 a month. Everything else in Tapish keeps working.'**
  String astLimitPro(String most, String day);

  /// Monthly limit on the Team plan, for the owner and admins.
  ///
  /// In en, this message translates to:
  /// **'Your team has used all {most} assistant messages for this month. They reset on {day}. Everything else in Tapish keeps working.'**
  String astLimitTeam(String most, String day);

  /// Monthly limit on the Team plan, for members.
  ///
  /// In en, this message translates to:
  /// **'Your team has used all {most} assistant messages for this month. They reset on {day}. Ask a workspace owner or admin if you need more.'**
  String astLimitMember(String most, String day);

  /// Opens the plans.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get astSeePlans;

  /// Starts a new conversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get astNew;

  /// Opens what the assistant can do.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get astAboutWord;

  /// An empty conversation.
  ///
  /// In en, this message translates to:
  /// **'Ask me about your work. I look things up in this workspace and can prepare changes for you to approve.'**
  String get astEmpty;

  /// Name of the assistant when it works without an AI.
  ///
  /// In en, this message translates to:
  /// **'Sample assistant'**
  String get astSampleName;

  /// Under the input of the sample assistant.
  ///
  /// In en, this message translates to:
  /// **'This assistant works without an AI, from fixed rules, so it understands only a few questions. It asks before it changes or sends anything.'**
  String get astSampleLine;

  /// Mark on an answer that was made without an AI.
  ///
  /// In en, this message translates to:
  /// **'Sample answer'**
  String get astSampleAnswer;

  /// Mark on an answer of the assistant.
  ///
  /// In en, this message translates to:
  /// **'Written by AI'**
  String get astAnswer;

  /// Under the input.
  ///
  /// In en, this message translates to:
  /// **'The assistant can make mistakes. It asks before it changes or sends anything.'**
  String get astMistakes;

  /// Under the input when few are left.
  ///
  /// In en, this message translates to:
  /// **'{left} of {most} messages left this month.'**
  String astLeft(String left, String most);

  /// Under the input.
  ///
  /// In en, this message translates to:
  /// **'You’re offline. The assistant needs a connection. You can still read earlier conversations.'**
  String get astOffline;

  /// The record a question is about.
  ///
  /// In en, this message translates to:
  /// **'About: {title}'**
  String astAboutRecord(String title);

  /// Read aloud: takes the record away from the question.
  ///
  /// In en, this message translates to:
  /// **'Don’t ask about {title}'**
  String astAboutRemove(String title);

  /// Name of the input.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get astMessage;

  /// Hint in the input.
  ///
  /// In en, this message translates to:
  /// **'Ask about your leads, clients or money'**
  String get astHint;

  /// Under the input when the text is too long.
  ///
  /// In en, this message translates to:
  /// **'{length} / {most}. Shorten your message.'**
  String astTooLong(String length, String most);

  /// Stops an answer.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get astStop;

  /// Under an answer the person stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped before it finished.'**
  String get astStopped;

  /// Copies an answer.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get astCopy;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get astThinking;

  /// What the assistant does now.
  ///
  /// In en, this message translates to:
  /// **'Writing…'**
  String get astWriting;

  /// What the app does now.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Checking for the finished answer…'**
  String get astChecking;

  /// What the assistant does now and for how many seconds, for example Thinking… 12 s.
  ///
  /// In en, this message translates to:
  /// **'{what} {seconds} s'**
  String astSeconds(String what, String seconds);

  /// After 30 seconds without news.
  ///
  /// In en, this message translates to:
  /// **'Still working. This one is taking longer than usual.'**
  String get astSlow;

  /// A prepared change is being made.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get astSaving;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'About the assistant'**
  String get astAbout;

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'What it can look up'**
  String get astCanLook;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'Your leads, clients, documents, invoices, tasks and projects, the numbers in Analytics, and what Tapish did by itself.'**
  String get astCanLookText;

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'What it can prepare'**
  String get astCanPrepare;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'Tasks, notes, a new stage, a snooze, an email or invoice draft, points for a proposal, the start of a sequence, and an automation that starts off. Each one waits until you confirm it.'**
  String get astCanPrepareText;

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'What it never does'**
  String get astNever;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'It doesn’t send, approve, delete or sign anything. It doesn’t record payments, turn automations on, change settings, plans or people, act on a marketplace, or use the internet.'**
  String get astNeverText;

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'What is sent to the AI provider'**
  String get astSent;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'Your message, earlier messages of the conversation, your profile, and the results of what it looks up. Email addresses, phone numbers and street addresses of your clients are left out. Leads marked “no AI” are never sent.'**
  String get astSentText;

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'How much each month'**
  String get astMonth;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'Your plan includes {most} messages a month. Refused and failed answers don’t count.'**
  String astMonthText(String most);

  /// Heading in About the assistant.
  ///
  /// In en, this message translates to:
  /// **'It can be wrong'**
  String get astWrong;

  /// About the assistant.
  ///
  /// In en, this message translates to:
  /// **'Check important facts by opening the records it used.'**
  String get astWrongText;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get cardTask;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get cardEditTask;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get cardNote;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Move lead to {stage}'**
  String cardStage(String stage);

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Snooze lead until {day}'**
  String cardSnooze(String day);

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Email draft'**
  String get cardEmail;

  /// Title of a prepared text for a marketplace.
  ///
  /// In en, this message translates to:
  /// **'Message to copy'**
  String get cardCopy;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Points for a proposal'**
  String get cardProposal;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Invoice draft'**
  String get cardInvoice;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Start sequence'**
  String get cardSequence;

  /// Title of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Proposed automation'**
  String get cardAutomation;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get cardTaskDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Change task'**
  String get cardEditTaskDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get cardNoteDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Move lead'**
  String get cardStageDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Snooze lead'**
  String get cardSnoozeDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Open email draft'**
  String get cardEmailDo;

  /// Button of a prepared text.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get cardCopyDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Add and open studio'**
  String get cardProposalDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Create draft'**
  String get cardInvoiceDo;

  /// Button of a prepared change; it opens the start screen.
  ///
  /// In en, this message translates to:
  /// **'Start sequence…'**
  String get cardSequenceDo;

  /// Button of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Create automation (off)'**
  String get cardAutomationDo;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Opened in email. Not sent yet.'**
  String get cardEmailDone;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Points added. The proposal is written when you ask for it in the studio.'**
  String get cardProposalDone;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Draft created. Not sent.'**
  String get cardInvoiceDone;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Opened. It starts when you finish the start screen.'**
  String get cardSequenceDone;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Automation created. It is off.'**
  String get cardAutomationDone;

  /// What came of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Done.'**
  String get cardChanged;

  /// An empty value before or after a change.
  ///
  /// In en, this message translates to:
  /// **'nothing'**
  String get cardNothing;

  /// Value of a field.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get cardYes;

  /// Value of a field.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get cardNo;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get cardTaskField;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cardDoneField;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get cardNoteField;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get cardStageField;

  /// Field of a prepared change: the day a snoozed lead returns.
  ///
  /// In en, this message translates to:
  /// **'Comes back on'**
  String get cardBack;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get cardSubjectField;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get cardText;

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Points to make'**
  String get cardPoints;

  /// Help under the points.
  ///
  /// In en, this message translates to:
  /// **'One on each line, at most {n}.'**
  String cardPointsHelp(int n);

  /// One line of an invoice: how many and the price of one.
  ///
  /// In en, this message translates to:
  /// **'{qty} × {price}'**
  String cardLine(String qty, String price);

  /// Field of a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get cardSequenceField;

  /// Conditions of a proposed automation.
  ///
  /// In en, this message translates to:
  /// **'Only if'**
  String get cardOnlyIf;

  /// A proposed automation without conditions.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get cardAlways;

  /// Steps of a proposed automation.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get cardThen;

  /// A value before and after a change.
  ///
  /// In en, this message translates to:
  /// **'{before} → {after}'**
  String cardFromTo(String before, String after);

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'The automation “{name}” runs after this change.'**
  String alsoRuns(String name);

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent now. You will review the email on the normal email screen.'**
  String get alsoEmail;

  /// A reminder for marketplace leads.
  ///
  /// In en, this message translates to:
  /// **'Paste it on the marketplace yourself. Keep messages and payment there.'**
  String get alsoCopy;

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'Nothing is written now. You ask for the proposal in the studio, and it counts as one AI draft there.'**
  String get alsoProposal;

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent now. You will review the invoice and send it yourself.'**
  String get alsoInvoice;

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'The first email is not sent until you have reviewed it.'**
  String get alsoSequence;

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'This automation starts off. Nothing runs until you turn it on.'**
  String get alsoAutomation;

  /// An effect that is known before.
  ///
  /// In en, this message translates to:
  /// **'Marketplace leads are skipped by steps that email the client.'**
  String get alsoAutomationSafe;

  /// Mark on a prepared change.
  ///
  /// In en, this message translates to:
  /// **'Edited by you'**
  String get cardEdited;

  /// Every web address in a drafted text.
  ///
  /// In en, this message translates to:
  /// **'Links in this draft:\n{links}'**
  String cardLinks(String links);

  /// Links that were removed.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 link from the text I read was left out.} other{{n} links from the text I read were left out.}}'**
  String cardLinksOut(int n);

  /// A prepared change after reading outside text.
  ///
  /// In en, this message translates to:
  /// **'Prepared after reading text from {source}. Check it.'**
  String cardReadFrom(String source);

  /// A prepared change could not be made.
  ///
  /// In en, this message translates to:
  /// **'That didn’t work. Nothing was changed.'**
  String get cardFailed;

  /// A prepared change this role can’t make.
  ///
  /// In en, this message translates to:
  /// **'Only an owner or admin can build automations.'**
  String get cardNotAllowed;

  /// A prepared change without a connection.
  ///
  /// In en, this message translates to:
  /// **'You’re offline. Confirm when you’re back online.'**
  String get cardOffline;

  /// Opens a prepared change to edit it.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get cardEdit;

  /// A prepared change that is too old.
  ///
  /// In en, this message translates to:
  /// **'This suggestion is more than a day old. Ask again to get a fresh one.'**
  String get cardExpired;

  /// A prepared change that was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing was changed.'**
  String get cardCancelled;

  /// A prepared change that no longer fits.
  ///
  /// In en, this message translates to:
  /// **'This changed after I suggested it. Ask again for an up-to-date suggestion.'**
  String get cardOutdated;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Edit this suggestion'**
  String get cardEditTitle;

  /// Leaves without a change.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cardBackToIt;

  /// Takes over the edited values; the change still needs a yes.
  ///
  /// In en, this message translates to:
  /// **'Use these changes'**
  String get cardUse;

  /// An empty field.
  ///
  /// In en, this message translates to:
  /// **'Fill this in.'**
  String get cardMissing;

  /// A date that is over.
  ///
  /// In en, this message translates to:
  /// **'Pick a date in the future.'**
  String get cardFuture;

  /// Group in Today.
  ///
  /// In en, this message translates to:
  /// **'Changes proposed by the assistant'**
  String get cardsWaiting;

  /// Rates an answer.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get rateGood;

  /// Rates an answer.
  ///
  /// In en, this message translates to:
  /// **'Not good'**
  String get rateBad;

  /// After rating an answer.
  ///
  /// In en, this message translates to:
  /// **'Thanks.'**
  String get rateThanks;

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'What was wrong?'**
  String get rateTitle;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'The facts are wrong'**
  String get rateFacts;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'It used the wrong records'**
  String get rateRecords;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'It didn’t understand me'**
  String get rateMisunderstood;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'Too long or hard to follow'**
  String get rateLong;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'It said something about me or my work that isn’t true'**
  String get rateUntrue;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'It suggested a change I didn’t ask for'**
  String get rateUnasked;

  /// Reason for a bad rating.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get rateOther;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Tell us more (optional)'**
  String get rateMore;

  /// Checkbox, off at first.
  ///
  /// In en, this message translates to:
  /// **'Share this question and answer with Tapish support so a person can look at it'**
  String get rateShare;

  /// Under the checkbox.
  ///
  /// In en, this message translates to:
  /// **'If you leave this off, we only see that the answer was rated down and why. We don’t see the text.'**
  String get rateShareText;

  /// Title of the history of the assistant.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get chatsTitle;

  /// The way back.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get chatsBack;

  /// Empty history.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet. Ask your first question.'**
  String get chatsNone;

  /// Search field.
  ///
  /// In en, this message translates to:
  /// **'Find a conversation'**
  String get chatsFind;

  /// Nothing found.
  ///
  /// In en, this message translates to:
  /// **'No conversation has this in its title.'**
  String get chatsNoMatch;

  /// Shows more conversations.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get chatsMore;

  /// Deletes all conversations.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get chatsClear;

  /// Question.
  ///
  /// In en, this message translates to:
  /// **'Delete all your assistant conversations?'**
  String get chatsClearTitle;

  /// What clearing does.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{This removes 1 conversation for you on every device.} other{This removes {n} conversations for you on every device.}} It can’t be undone. Records the assistant helped you create are not affected.'**
  String chatsClearText(int n);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get chatsClearAll;

  /// After deleting.
  ///
  /// In en, this message translates to:
  /// **'Conversation deleted.'**
  String get chatDeleted;

  /// When a conversation was used last and how long it is.
  ///
  /// In en, this message translates to:
  /// **'{when}, {n, plural, =1{1 message} other{{n} messages}}'**
  String chatLine(String when, int n);

  /// Read aloud.
  ///
  /// In en, this message translates to:
  /// **'Rename {title}'**
  String chatRename(String title);

  /// Read aloud.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}'**
  String chatDelete(String title);

  /// Title.
  ///
  /// In en, this message translates to:
  /// **'Rename conversation'**
  String get chatRenameTitle;

  /// Settings row and title of the page
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'Write to us. A person at Tapish reads every message and answers here and by email.'**
  String get helpText;

  /// Under the settings row
  ///
  /// In en, this message translates to:
  /// **'Articles, and a message to us'**
  String get helpLine;

  /// Choice in the form
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get helpTopic;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'Something is not working'**
  String get helpProblem;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'How to do something'**
  String get helpHowTo;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'Plan or payment'**
  String get helpPlan;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'Account or sign-in'**
  String get helpAccount;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'Abuse or safety'**
  String get helpAbuse;

  /// Topic of a message
  ///
  /// In en, this message translates to:
  /// **'An idea'**
  String get helpIdea;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Your message'**
  String get helpWords;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get helpSend;

  /// Under the form
  ///
  /// In en, this message translates to:
  /// **'We answer by email. The app version and the type of device go along.'**
  String get helpAlong;

  /// Under the form
  ///
  /// In en, this message translates to:
  /// **'We answer here and by email to {email}. The app version and the type of device go along. We cannot see your records unless you allow it.'**
  String helpAlongSignedIn(String email);

  /// After sending
  ///
  /// In en, this message translates to:
  /// **'We have your message. Its number is {number}.'**
  String helpSent(String number);

  /// After sending
  ///
  /// In en, this message translates to:
  /// **'A person reads it and answers by email.'**
  String get helpSentText;

  /// Problem with the message
  ///
  /// In en, this message translates to:
  /// **'Write at least 10 characters.'**
  String get helpTooShort;

  /// Problem with an answer
  ///
  /// In en, this message translates to:
  /// **'Write something first.'**
  String get helpEmpty;

  /// Problem with the address
  ///
  /// In en, this message translates to:
  /// **'This is not an email address.'**
  String get helpAddressWrong;

  /// Limit for a day
  ///
  /// In en, this message translates to:
  /// **'That is a lot of messages for one day. Write in an earlier message, or try again tomorrow.'**
  String get helpTooMany;

  /// No connection
  ///
  /// In en, this message translates to:
  /// **'This needs a connection. Your text is still here.'**
  String get helpOffline;

  /// Any other problem
  ///
  /// In en, this message translates to:
  /// **'This did not work. Try again in a moment.'**
  String get helpFailed;

  /// Heading over earlier messages
  ///
  /// In en, this message translates to:
  /// **'Your messages'**
  String get helpMine;

  /// State of a message
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get helpAnswered;

  /// State of a message
  ///
  /// In en, this message translates to:
  /// **'Waiting for our answer'**
  String get helpWaiting;

  /// State of a message
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get helpClosed;

  /// Unknown address
  ///
  /// In en, this message translates to:
  /// **'This message is not here. It may belong to another account.'**
  String get helpGone;

  /// Who wrote it
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get helpYou;

  /// Who wrote it
  ///
  /// In en, this message translates to:
  /// **'{name}, Tapish support'**
  String helpFrom(String name);

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get helpAnswer;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Sent.'**
  String get helpAnswerSent;

  /// Settings row and title of the page
  ///
  /// In en, this message translates to:
  /// **'Support access'**
  String get accessTitle;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'Tapish staff cannot see your leads, clients, documents or messages. If you ask for help, you can let them look for a limited time. They can only read. They can never change, send or sign anything.'**
  String get accessText;

  /// Under the settings row
  ///
  /// In en, this message translates to:
  /// **'Off. Our staff cannot see your records.'**
  String get accessLine;

  /// Banner while access is on
  ///
  /// In en, this message translates to:
  /// **'Support can look until {time}.'**
  String accessUntil(String time);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'End access now'**
  String get accessEnd;

  /// Heading of a question
  ///
  /// In en, this message translates to:
  /// **'Tapish support asked to look · {when}'**
  String accessAsked(String when);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get accessNo;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Allow for 24 hours'**
  String get accessDay;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Allow for 3 days'**
  String get accessThreeDays;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Allow for 7 days'**
  String get accessWeek;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Support can look now. You see here what they open.'**
  String get accessOn;

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Support cannot look.'**
  String get accessOff;

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'What support looked at'**
  String get accessLooks;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'Support has never looked at this workspace.'**
  String get accessNever;

  /// For everyone else
  ///
  /// In en, this message translates to:
  /// **'Only the workspace owner can open this.'**
  String get accessOwnerOnly;

  /// Settings row and title of the page
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get auditLog;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'Who changed what in this workspace. Nobody can change this list.'**
  String get auditText;

  /// Under the settings row
  ///
  /// In en, this message translates to:
  /// **'See who did what. Part of the Team plan.'**
  String get auditLine;

  /// On other plans
  ///
  /// In en, this message translates to:
  /// **'The audit log is part of the Team plan. We already keep the last 90 days for you.'**
  String get auditTeamOnly;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Search by title or number'**
  String get auditSearch;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get auditPeriod;

  /// Choice of a period
  ///
  /// In en, this message translates to:
  /// **'Last {n} days'**
  String auditDays(int n);

  /// Choice of a period
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get auditYear;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Save as a spreadsheet (CSV)'**
  String get auditSave;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded for these filters.'**
  String get auditNone;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The audit log didn’t load. It needs a connection.'**
  String get auditFailed;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Show older entries'**
  String get auditMore;

  /// Stands for an empty value: from nothing to 300
  ///
  /// In en, this message translates to:
  /// **'nothing'**
  String get auditNothing;

  /// One changed field
  ///
  /// In en, this message translates to:
  /// **'{field}: from {before} to {after}'**
  String auditChange(String field, String before, String after);

  /// A changed field with a long text
  ///
  /// In en, this message translates to:
  /// **'{field}: changed'**
  String auditChangeLong(String field);

  /// A kind of record with its title
  ///
  /// In en, this message translates to:
  /// **'{kind}: {title}'**
  String auditNamed(String kind, String title);

  /// Line of the audit log
  ///
  /// In en, this message translates to:
  /// **'Created. {name}'**
  String auditCreated(String name);

  /// Line of the audit log
  ///
  /// In en, this message translates to:
  /// **'Changed. {name}'**
  String auditChanged(String name);

  /// Line of the audit log
  ///
  /// In en, this message translates to:
  /// **'Deleted. {name}'**
  String auditDeleted(String name);

  /// Line of the audit log
  ///
  /// In en, this message translates to:
  /// **'Restored. {name}'**
  String auditRestored(String name);

  /// Line of the audit log
  ///
  /// In en, this message translates to:
  /// **'Exported. {name}'**
  String auditExported(String name);

  /// Line about support
  ///
  /// In en, this message translates to:
  /// **'Looked at your records: {what}'**
  String auditSupportLooked(String what);

  /// Line about support
  ///
  /// In en, this message translates to:
  /// **'Asked for support access. Reason: {reason}'**
  String auditSupportAsked(String reason);

  /// Line about support
  ///
  /// In en, this message translates to:
  /// **'{what}. Reason: {reason}'**
  String auditSupportDid(String what, String reason);

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Lead'**
  String get auditLead;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get auditClient;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get auditPaper;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get auditProject;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get auditPayment;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get auditCost;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Recurring invoice'**
  String get auditSchedule;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get auditAutomation;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get auditSequence;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get auditTemplate;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get auditWorkspace;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get auditMember;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Autopilot'**
  String get auditAutopilot;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Document settings'**
  String get auditPaperSettings;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Email settings'**
  String get auditMailSettings;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Scoring rules'**
  String get auditScoring;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get auditApproval;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Do not contact'**
  String get auditBlocked;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Booking page'**
  String get auditBooking;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get auditGoal;

  /// Line of the plan table
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get rowAudit;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Tapish support asks to look at this workspace: {reason}'**
  String supportNoticeAsked(String reason);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'Support access has ended.'**
  String get supportNoticeEnded;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'We answered your message {number}.'**
  String supportNoticeAnswered(String number);

  /// Banner in the whole app
  ///
  /// In en, this message translates to:
  /// **'This workspace is suspended. You can read, export and delete, but nothing can be changed or sent.'**
  String get suspendedTitle;

  /// Banner in the whole app
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String suspendedReason(String reason);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Write to us'**
  String get suspendedHelp;

  /// On the plans page
  ///
  /// In en, this message translates to:
  /// **'Plans cannot be bought or changed for the moment. What you have stays as it is.'**
  String get plansPaused;

  /// A change by support and its end
  ///
  /// In en, this message translates to:
  /// **'{what}: set by Tapish support until {date}'**
  String planGivenLine(String what, String date);

  /// Link on the sign-in screen
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get helpAsk;

  /// A list that support opened
  ///
  /// In en, this message translates to:
  /// **'List: {kind}'**
  String accessLookedList(String kind);

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Gave a plan'**
  String get didGivePlan;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Made the trial longer'**
  String get didExtendTrial;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Changed a limit'**
  String get didLimit;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Ended a change of the plan or a limit'**
  String get didEndLimit;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Paused the sending of emails'**
  String get didPause;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Ended the pause of sending'**
  String get didResume;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Suspended the workspace'**
  String get didSuspend;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Restored the workspace'**
  String get didRestore;

  /// What support did
  ///
  /// In en, this message translates to:
  /// **'Changed a feature for this workspace'**
  String get didFeature;

  /// Title of the screen with the ways in which leads come by themselves
  ///
  /// In en, this message translates to:
  /// **'Ways leads arrive'**
  String get waysTitle;

  /// Line under the settings row for the ways leads arrive
  ///
  /// In en, this message translates to:
  /// **'Forms, email, webhooks and spreadsheets'**
  String get waysLine;

  /// Row in the menu for adding a lead
  ///
  /// In en, this message translates to:
  /// **'Let leads come in by themselves'**
  String get waysMenu;

  /// Under the title of the ways screen
  ///
  /// In en, this message translates to:
  /// **'Set these up once. Every lead lands in your inbox with a score.'**
  String get waysText;

  /// Title of the screen with contact forms
  ///
  /// In en, this message translates to:
  /// **'Lead forms'**
  String get waysForms;

  /// Line under lead forms before any is live
  ///
  /// In en, this message translates to:
  /// **'A contact form for your website'**
  String get waysFormsLine;

  /// How many forms are live
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 live form} other{{count} live forms}}'**
  String formsLive(int count);

  /// Title of the screen for email that becomes leads
  ///
  /// In en, this message translates to:
  /// **'Email forwarding'**
  String get waysMail;

  /// Line under email forwarding
  ///
  /// In en, this message translates to:
  /// **'Send an email on and it becomes a lead'**
  String get waysMailLine;

  /// Title of the screen for requests of other programs
  ///
  /// In en, this message translates to:
  /// **'Webhook'**
  String get waysHook;

  /// Line under webhook
  ///
  /// In en, this message translates to:
  /// **'Another program sends leads to an address'**
  String get waysHookLine;

  /// How many webhook endpoints there are
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 endpoint} other{{count} endpoints}}'**
  String hookCount(int count);

  /// Title of the import screen
  ///
  /// In en, this message translates to:
  /// **'Import a spreadsheet'**
  String get waysImport;

  /// Line under import
  ///
  /// In en, this message translates to:
  /// **'Bring in leads from a CSV file'**
  String get waysImportLine;

  /// Title of the screen with things that wait for a look
  ///
  /// In en, this message translates to:
  /// **'Held items'**
  String get waysHeld;

  /// How many held items wait
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing is waiting} =1{1 item to check} other{{count} items to check}}'**
  String heldCount(int count);

  /// Link above the list of leads
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 held item to check} other{{count} held items to check}}'**
  String heldToCheck(int count);

  /// Title of the screen that assigns arriving leads
  ///
  /// In en, this message translates to:
  /// **'Who gets new leads'**
  String get waysHandout;

  /// Promise on the ways screen
  ///
  /// In en, this message translates to:
  /// **'Tapish never signs in to your mailbox or to a marketplace, and never reads their pages.'**
  String get waysPromise;

  /// Label of the way back
  ///
  /// In en, this message translates to:
  /// **'Back to ways leads arrive'**
  String get wayBack;

  /// The plan refuses a change
  ///
  /// In en, this message translates to:
  /// **'Your plan does not include this.'**
  String get wayPlan;

  /// A fixed limit was reached
  ///
  /// In en, this message translates to:
  /// **'You have reached the most you can have.'**
  String get wayMost;

  /// A change without a connection
  ///
  /// In en, this message translates to:
  /// **'This needs a connection. Try again when you are online.'**
  String get wayOffline;

  /// Banner on the ways in the demo
  ///
  /// In en, this message translates to:
  /// **'This is the demo. Try everything here; nothing can arrive from outside.'**
  String get wayDemo;

  /// Help of a field that is optional
  ///
  /// In en, this message translates to:
  /// **'You can leave this empty.'**
  String get canBeEmpty;

  /// A text that is needed is missing
  ///
  /// In en, this message translates to:
  /// **'This cannot be empty.'**
  String get cannotBeEmpty;

  /// Label of a copy button
  ///
  /// In en, this message translates to:
  /// **'Copy: {name}'**
  String copyValue(String name);

  /// A form field that visitors may leave empty
  ///
  /// In en, this message translates to:
  /// **'{name} (optional)'**
  String optionalField(String name);

  /// When something last arrived
  ///
  /// In en, this message translates to:
  /// **'Last: {when}'**
  String lastAt(String when);

  /// The sender is allowed already
  ///
  /// In en, this message translates to:
  /// **'This address is already on the list.'**
  String get senderAgain;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Phone or WhatsApp'**
  String get askPhone;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get askWebsite;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get askService;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get askBudget;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get askTimeline;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get askMessage;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Short text'**
  String get askShort;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Long text'**
  String get askLong;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'One choice'**
  String get askChoice;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Several choices'**
  String get askChoices;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get askNumber;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get askDate;

  /// Kind of form field
  ///
  /// In en, this message translates to:
  /// **'Tick box'**
  String get askTick;

  /// Choice in a new timeline field
  ///
  /// In en, this message translates to:
  /// **'As soon as possible'**
  String get timelineSoon;

  /// Choice in a new timeline field
  ///
  /// In en, this message translates to:
  /// **'Within a month'**
  String get timelineMonth;

  /// Choice in a new timeline field
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get timelineLater;

  /// State of a form
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get formDraft;

  /// State of a form
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get formLive;

  /// State of a form
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get formPaused;

  /// Under the title of lead forms
  ///
  /// In en, this message translates to:
  /// **'People contact you from your website. Each entry arrives in your inbox as a scored lead.'**
  String get formsText;

  /// A member sees no forms
  ///
  /// In en, this message translates to:
  /// **'There is no form yet.'**
  String get formsNone;

  /// The plan has no room for another form
  ///
  /// In en, this message translates to:
  /// **'The Free plan includes 1 lead form. Pro and Team include as many as you need.'**
  String get formsPlan;

  /// Button that makes a form
  ///
  /// In en, this message translates to:
  /// **'New form'**
  String get formNew;

  /// Name of a new form
  ///
  /// In en, this message translates to:
  /// **'Contact form'**
  String get formNameNew;

  /// Heading of a new form, with the business
  ///
  /// In en, this message translates to:
  /// **'Contact {name}'**
  String formHeadingNew(String name);

  /// Button of a new form
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get formButtonNew;

  /// Heading after sending, in a new form
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get formThanksNew;

  /// Text after sending, in a new form
  ///
  /// In en, this message translates to:
  /// **'Your message was sent. We will reply soon.'**
  String get formThanksTextNew;

  /// Entries of a form in the last 30 days
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no entries in 30 days} =1{1 entry in 30 days} other{{count} entries in 30 days}}'**
  String formEntries(int count);

  /// The address of a form
  ///
  /// In en, this message translates to:
  /// **'Public link'**
  String get formLink;

  /// Button that opens a form for editing
  ///
  /// In en, this message translates to:
  /// **'Edit form'**
  String get formOpen;

  /// Button that stops a form
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get formPause;

  /// Button that starts a form again
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get formResume;

  /// Title of the form editor
  ///
  /// In en, this message translates to:
  /// **'Edit form'**
  String get formEdit;

  /// Label of the way back
  ///
  /// In en, this message translates to:
  /// **'Back to lead forms'**
  String get formBack;

  /// The form was deleted
  ///
  /// In en, this message translates to:
  /// **'This form is not here any more.'**
  String get formGone;

  /// The editor holds changes
  ///
  /// In en, this message translates to:
  /// **'Not saved yet'**
  String get formNotSaved;

  /// The draft differs from the live form
  ///
  /// In en, this message translates to:
  /// **'Changes that visitors do not see yet'**
  String get formUnpublished;

  /// Field in the form editor
  ///
  /// In en, this message translates to:
  /// **'Form name'**
  String get formName;

  /// Section of the form editor
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get formFields;

  /// Under the questions
  ///
  /// In en, this message translates to:
  /// **'Name and email are always asked.'**
  String get formFieldsText;

  /// Button in the form editor
  ///
  /// In en, this message translates to:
  /// **'Add a question'**
  String get fieldAdd;

  /// No more questions fit
  ///
  /// In en, this message translates to:
  /// **'A form can have 15 questions.'**
  String get fieldsFull;

  /// The label of a form field
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get fieldLabel;

  /// The help text of a form field
  ///
  /// In en, this message translates to:
  /// **'Help under the question'**
  String get fieldHelp;

  /// Switch and mark of a form field
  ///
  /// In en, this message translates to:
  /// **'Must be answered'**
  String get fieldRequired;

  /// The choices of a form field
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get fieldOptions;

  /// Button that adds a choice
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get fieldOptionAdd;

  /// Button that removes a form field
  ///
  /// In en, this message translates to:
  /// **'Remove this question'**
  String get fieldRemove;

  /// A form field has no label
  ///
  /// In en, this message translates to:
  /// **'A question needs words.'**
  String get fieldNoName;

  /// A form field has too few choices
  ///
  /// In en, this message translates to:
  /// **'Add at least two choices.'**
  String get fieldTwoChoices;

  /// Label of a button that opens a form field
  ///
  /// In en, this message translates to:
  /// **'Edit “{name}”'**
  String editNamed(String name);

  /// Button and title for a budget range
  ///
  /// In en, this message translates to:
  /// **'Add a range'**
  String get rangeAdd;

  /// How to fill in a budget range
  ///
  /// In en, this message translates to:
  /// **'Amounts in {currency}. Leave one empty for “up to” or “or more”.'**
  String rangeHelp(String currency);

  /// A range that makes no sense
  ///
  /// In en, this message translates to:
  /// **'Check the amounts. The second cannot be below the first.'**
  String get rangeBad;

  /// A budget range without a lower amount
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String rangeUpTo(String amount);

  /// A budget range without an upper amount
  ///
  /// In en, this message translates to:
  /// **'{amount} or more'**
  String rangeOrMore(String amount);

  /// Section of the form editor
  ///
  /// In en, this message translates to:
  /// **'Words on the form'**
  String get formWords;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get formHeading;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Introduction'**
  String get formIntro;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Send button'**
  String get formButton;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Your own note'**
  String get formNote;

  /// Help of the note
  ///
  /// In en, this message translates to:
  /// **'One line under the fixed notice.'**
  String get formNoteHelp;

  /// Address on a form
  ///
  /// In en, this message translates to:
  /// **'Link to your privacy policy'**
  String get formPrivacy;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Tick box for news and offers'**
  String get formNews;

  /// Help of the news tick box
  ///
  /// In en, this message translates to:
  /// **'Write the words people agree to. It is never ticked for them. Leave empty for no box.'**
  String get formNewsHelp;

  /// Section of the form editor
  ///
  /// In en, this message translates to:
  /// **'After sending'**
  String get formAfter;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Thank-you heading'**
  String get formThanksTitle;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Thank-you text'**
  String get formThanksText;

  /// Address on a form
  ///
  /// In en, this message translates to:
  /// **'Link of a button after sending'**
  String get formLinkTo;

  /// Help of the link after sending
  ///
  /// In en, this message translates to:
  /// **'For example your booking page. Leave empty for no button.'**
  String get formLinkToHelp;

  /// Text of a form
  ///
  /// In en, this message translates to:
  /// **'Words on that button'**
  String get formLinkLabel;

  /// Section of the form editor
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get formShare;

  /// The code that puts the form in a page
  ///
  /// In en, this message translates to:
  /// **'Code for your website'**
  String get formEmbed;

  /// How to use the code
  ///
  /// In en, this message translates to:
  /// **'Paste the code where the form should appear. Its height adjusts by itself.'**
  String get formEmbedHelp;

  /// Section about notices and tags
  ///
  /// In en, this message translates to:
  /// **'When someone sends the form'**
  String get formEntry;

  /// Tick box: who hears about an entry
  ///
  /// In en, this message translates to:
  /// **'Tell {name}'**
  String formTell(String name);

  /// Switch in the form editor
  ///
  /// In en, this message translates to:
  /// **'Also send an email'**
  String get formByEmail;

  /// List in the form editor
  ///
  /// In en, this message translates to:
  /// **'Tags for these leads'**
  String get formTags;

  /// Button in the form editor
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get formTagAdd;

  /// Heading of the preview
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get formPreview;

  /// What a screen reader hears for the preview
  ///
  /// In en, this message translates to:
  /// **'Preview of the form. Questions: {names}'**
  String previewOf(String names);

  /// Fixed notice on every form
  ///
  /// In en, this message translates to:
  /// **'Your details go to {name}. Tapish stores them for {name}.'**
  String formNotice(String name);

  /// Fixed notice while AI help is on
  ///
  /// In en, this message translates to:
  /// **'They may be read by an AI service to sort this request.'**
  String get formNoticeAi;

  /// Button that makes the draft live
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get formPublish;

  /// Button in the form editor
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get formSaveDraft;

  /// The draft was stored
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get formDraftSaved;

  /// The form is live
  ///
  /// In en, this message translates to:
  /// **'Published. Your form is live.'**
  String get formPublished;

  /// The form cannot be published
  ///
  /// In en, this message translates to:
  /// **'Fix what is marked before publishing.'**
  String get formFix;

  /// Refused by the server
  ///
  /// In en, this message translates to:
  /// **'A form needs a name and an email question.'**
  String get formNeedsBoth;

  /// Refused by the server
  ///
  /// In en, this message translates to:
  /// **'Check the questions and their choices.'**
  String get formFieldBad;

  /// Refused by the server
  ///
  /// In en, this message translates to:
  /// **'Check the words on the form. One is missing or too long.'**
  String get formTextBad;

  /// Goes back to the live form
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get formDiscard;

  /// Makes a copy of the form
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get formCopy;

  /// Deletes the form
  ///
  /// In en, this message translates to:
  /// **'Delete form'**
  String get formDelete;

  /// The form was deleted
  ///
  /// In en, this message translates to:
  /// **'Form deleted. Its leads stay.'**
  String get formDeleted;

  /// Under the title of webhook
  ///
  /// In en, this message translates to:
  /// **'Another program can send leads straight into your inbox.'**
  String get hookText;

  /// The plan has no webhooks
  ///
  /// In en, this message translates to:
  /// **'Webhooks are included in Pro and Team.'**
  String get hookPlan;

  /// There are no endpoints
  ///
  /// In en, this message translates to:
  /// **'No endpoints yet. Create one to send leads from your own site or from another tool.'**
  String get hookNone;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'New endpoint'**
  String get hookNew;

  /// Button in the dialog
  ///
  /// In en, this message translates to:
  /// **'Create endpoint'**
  String get hookMake;

  /// No more endpoints fit
  ///
  /// In en, this message translates to:
  /// **'A workspace can have 5 endpoints. Delete one to add another.'**
  String get hookFull;

  /// Name of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get hookLabel;

  /// Help of the name of an endpoint
  ///
  /// In en, this message translates to:
  /// **'For example “Website chat”.'**
  String get hookLabelHelp;

  /// Title of the dialog with the keys
  ///
  /// In en, this message translates to:
  /// **'Copy these now'**
  String get hookOnce;

  /// Text of the dialog with the keys
  ///
  /// In en, this message translates to:
  /// **'They will not be shown again.'**
  String get hookOnceText;

  /// Closes the dialog with the keys
  ///
  /// In en, this message translates to:
  /// **'I have copied them'**
  String get hookKept;

  /// The address of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get hookAddress;

  /// A key of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get hookToken;

  /// A key of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Signing secret'**
  String get hookSecret;

  /// An endpoint without requests
  ///
  /// In en, this message translates to:
  /// **'Nothing received yet'**
  String get hookQuiet;

  /// Switch of an endpoint
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get hookOn;

  /// Switch of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Require a signature'**
  String get hookSigned;

  /// Confirmation title
  ///
  /// In en, this message translates to:
  /// **'Accept requests without a signature?'**
  String get hookUnsignTitle;

  /// Confirmation text
  ///
  /// In en, this message translates to:
  /// **'Anyone who learns the token could then send leads.'**
  String get hookUnsignText;

  /// Confirmation button
  ///
  /// In en, this message translates to:
  /// **'Accept unsigned requests'**
  String get hookUnsign;

  /// Under an unsigned endpoint
  ///
  /// In en, this message translates to:
  /// **'Unsigned. Tapish prepares and sends nothing by itself for these leads.'**
  String get hookUnsignedLine;

  /// Button of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Create new token and secret'**
  String get hookRenew;

  /// Confirmation title
  ///
  /// In en, this message translates to:
  /// **'Create a new token and secret?'**
  String get hookRenewTitle;

  /// Confirmation text
  ///
  /// In en, this message translates to:
  /// **'The old ones stop working at once.'**
  String get hookRenewText;

  /// Button of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Delete endpoint'**
  String get hookDelete;

  /// Confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete this endpoint?'**
  String get hookDeleteTitle;

  /// Confirmation text
  ///
  /// In en, this message translates to:
  /// **'Tools that send to it will get an error. Leads already added stay.'**
  String get hookDeleteText;

  /// Heading of the request list
  ///
  /// In en, this message translates to:
  /// **'Recent requests'**
  String get hookRecent;

  /// Section of the webhook screen
  ///
  /// In en, this message translates to:
  /// **'What to send'**
  String get hookWhat;

  /// How to use the webhook
  ///
  /// In en, this message translates to:
  /// **'A JSON text with a title or a description. Everything else is optional. This example works in a terminal once TOKEN and SECRET are filled in.'**
  String get hookWhatText;

  /// How to sign a request
  ///
  /// In en, this message translates to:
  /// **'The signature is HMAC-SHA256 of the time, the idempotency key and the body, joined by dots. Take away the X-Tapish-Test line to add a real lead.'**
  String get hookSignText;

  /// Button under the example
  ///
  /// In en, this message translates to:
  /// **'Copy example'**
  String get hookCopyExample;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Same request as before'**
  String get hookTwice;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Test accepted'**
  String get hookTest;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: wrong token or signature'**
  String get hookUnsignedRefused;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: signature already used'**
  String get hookReused;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: a field is not right'**
  String get hookInvalid;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: endpoint is off'**
  String get hookWasOff;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: not in your plan'**
  String get hookNoPlan;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: too large'**
  String get hookLarge;

  /// Result of a request
  ///
  /// In en, this message translates to:
  /// **'Refused: not readable'**
  String get hookBadJson;

  /// Button that opens the lead
  ///
  /// In en, this message translates to:
  /// **'Open lead'**
  String get openLead;

  /// Under the title of email forwarding
  ///
  /// In en, this message translates to:
  /// **'Each email that arrives at your address becomes a lead and is scored.'**
  String get mailInText;

  /// Label of the address
  ///
  /// In en, this message translates to:
  /// **'Your Tapish address'**
  String get mailInAddress;

  /// Email forwarding is not set up on the server
  ///
  /// In en, this message translates to:
  /// **'This server has no address for incoming email yet.'**
  String get mailInOff;

  /// Notice title
  ///
  /// In en, this message translates to:
  /// **'Forward only email that was sent to you.'**
  String get mailInOnlyYours;

  /// Notice text
  ///
  /// In en, this message translates to:
  /// **'Marketplace terms do not expressly allow forwarding their alert emails to another tool. If you forward them, the risk is on your account with that marketplace.'**
  String get mailInRisk;

  /// Section with the steps
  ///
  /// In en, this message translates to:
  /// **'Let email arrive by itself'**
  String get mailInBySelf;

  /// A mailbox provider
  ///
  /// In en, this message translates to:
  /// **'Gmail'**
  String get boxGmail;

  /// A mailbox provider
  ///
  /// In en, this message translates to:
  /// **'Outlook'**
  String get boxOutlook;

  /// Another mailbox provider
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get boxOther;

  /// A step in a list
  ///
  /// In en, this message translates to:
  /// **'{n}. {text}'**
  String numberedStep(int n, String text);

  /// Steps for Gmail, one on each line
  ///
  /// In en, this message translates to:
  /// **'Copy your Tapish address above.\nOpen Gmail on a computer. Open Settings, then “See all settings”, then the tab “Forwarding and POP/IMAP”.\nClick “Add a forwarding address”, paste your Tapish address and confirm.\nGmail sends a confirmation email to that address. It shows in Held items within a minute. Copy its code or link from there.\nBack in Gmail, leave “Disable forwarding” chosen. Otherwise every email comes to Tapish.\nIn the search box, click “Show search options”, describe the emails to forward and click “Create filter”. Tick “Forward it” and choose your Tapish address.'**
  String get stepsGmail;

  /// Steps for Outlook, one on each line
  ///
  /// In en, this message translates to:
  /// **'Copy your Tapish address above.\nOpen Settings, then “Mail”, then “Rules”, and select “Add rule”.\nChoose a condition that describes the emails to forward. “Apply to all messages” would send every email to Tapish.\nFor the action choose “Redirect to” and paste your Tapish address. It keeps the first sender, so Tapish can tell who wrote to you.\nSelect “Save”.'**
  String get stepsOutlook;

  /// Steps for another mailbox, one on each line
  ///
  /// In en, this message translates to:
  /// **'Copy your Tapish address above.\nIn your mailbox’s settings, look for “Forwarding”, “Rules” or “Filters”.\nMake a rule that forwards or redirects the emails you choose to your Tapish address. A confirmation email shows in Held items.'**
  String get stepsOther;

  /// Under the steps
  ///
  /// In en, this message translates to:
  /// **'Good emails to forward: enquiries sent to your business address and messages from your website’s contact page.'**
  String get mailInGood;

  /// Section about senders
  ///
  /// In en, this message translates to:
  /// **'Whose email is taken in'**
  String get mailInWho;

  /// Under the section about senders
  ///
  /// In en, this message translates to:
  /// **'Email from your team and from these senders becomes a lead at once. Email from anyone else waits in Held items.'**
  String get mailInWhoText;

  /// Switch: every sender is allowed
  ///
  /// In en, this message translates to:
  /// **'Take in email from everyone'**
  String get mailInOpen;

  /// Field for an allowed sender
  ///
  /// In en, this message translates to:
  /// **'Email address of a sender'**
  String get senderAddress;

  /// Button for an allowed sender
  ///
  /// In en, this message translates to:
  /// **'Allow this sender'**
  String get senderAdd;

  /// Removes an allowed sender
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String senderForget(String name);

  /// Section with the emails that arrived
  ///
  /// In en, this message translates to:
  /// **'Recent email'**
  String get mailInRecent;

  /// No email has arrived
  ///
  /// In en, this message translates to:
  /// **'No email has arrived yet. Forward a client enquiry to the address above and it shows here within a minute.'**
  String get mailInNone;

  /// An email without a subject
  ///
  /// In en, this message translates to:
  /// **'No subject'**
  String get mailNoSubject;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Create a new address'**
  String get mailInRenew;

  /// Confirmation title
  ///
  /// In en, this message translates to:
  /// **'Create a new address?'**
  String get mailInRenewTitle;

  /// Confirmation text
  ///
  /// In en, this message translates to:
  /// **'Email sent to the old address will stop arriving. You will need to update your forwarding rules.'**
  String get mailInRenewText;

  /// What became of an email or a request
  ///
  /// In en, this message translates to:
  /// **'Added as a lead'**
  String get mailAdded;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Waits in Held items'**
  String get mailHeld;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Not added: an automatic reply'**
  String get mailAutomatic;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Not added: no text'**
  String get mailEmpty;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Not added: marked as spam'**
  String get mailSpam;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Not added: too many today'**
  String get mailFull;

  /// What became of an email
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get mailDeleted;

  /// Under the title of held items
  ///
  /// In en, this message translates to:
  /// **'These arrived, but Tapish was not sure they are leads. Nothing is prepared or sent for them. They are deleted after 14 days.'**
  String get heldText;

  /// No held items
  ///
  /// In en, this message translates to:
  /// **'Nothing is held.'**
  String get heldNone;

  /// Why something is held
  ///
  /// In en, this message translates to:
  /// **'The sender is not on your list.'**
  String get heldSender;

  /// Why something is held
  ///
  /// In en, this message translates to:
  /// **'An alert from {name}.'**
  String heldMarketplace(String name);

  /// Why something is held
  ///
  /// In en, this message translates to:
  /// **'A confirmation from Gmail.'**
  String get heldGmail;

  /// Why something is held
  ///
  /// In en, this message translates to:
  /// **'It looks like spam.'**
  String get heldSpam;

  /// Why something is held
  ///
  /// In en, this message translates to:
  /// **'The form was unusually busy.'**
  String get heldBusy;

  /// Where a held item came from
  ///
  /// In en, this message translates to:
  /// **'Form: {name}'**
  String heldForm(String name);

  /// When a held item is deleted
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Deleted today.} =1{Deleted in 1 day.} other{Deleted in {count} days.}}'**
  String heldDays(int count);

  /// Opens the text of a held item
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get heldRead;

  /// Closes the text of a held item
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get heldHide;

  /// Makes a lead of a held item
  ///
  /// In en, this message translates to:
  /// **'Add to inbox'**
  String get heldAdd;

  /// Allows the sender and makes a lead
  ///
  /// In en, this message translates to:
  /// **'Always allow this sender'**
  String get heldAllow;

  /// Deletes a held item
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get heldDelete;

  /// A held item was deleted
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get heldDeleted;

  /// A held item became a lead
  ///
  /// In en, this message translates to:
  /// **'Added to your inbox'**
  String get heldAdded;

  /// Deletes all held items
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get heldClear;

  /// Confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete all held items?'**
  String get heldClearTitle;

  /// Confirmation text
  ///
  /// In en, this message translates to:
  /// **'They cannot be brought back.'**
  String get heldClearText;

  /// Under the title of the assignment screen
  ///
  /// In en, this message translates to:
  /// **'Leads that arrive by themselves can go to someone at once.'**
  String get handoutText;

  /// The plan has no assignment
  ///
  /// In en, this message translates to:
  /// **'Giving leads to people is part of the Team plan.'**
  String get handoutPlan;

  /// There is nobody to give leads to
  ///
  /// In en, this message translates to:
  /// **'Invite someone to your team first.'**
  String get handoutAlone;

  /// Way of assigning
  ///
  /// In en, this message translates to:
  /// **'Nobody; anyone can take them'**
  String get handoutNobody;

  /// Way of assigning
  ///
  /// In en, this message translates to:
  /// **'Always one person'**
  String get handoutOne;

  /// Way of assigning
  ///
  /// In en, this message translates to:
  /// **'In turns'**
  String get handoutTurns;

  /// Section with the people
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get handoutWho;

  /// Under the title of import
  ///
  /// In en, this message translates to:
  /// **'Match the columns and see a preview before anything is added.'**
  String get importText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Choose a CSV file'**
  String get importChoose;

  /// Under the button
  ///
  /// In en, this message translates to:
  /// **'Every spreadsheet program can save a CSV file. Up to 2,000 rows and 5 MB.'**
  String get importLimits;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Download an example file'**
  String get importExample;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'Past imports'**
  String get importPast;

  /// What an import did
  ///
  /// In en, this message translates to:
  /// **'{added, plural, =1{1 lead added} other{{added} leads added}}, {skipped} skipped'**
  String importCounts(int added, int skipped);

  /// The tag of an import
  ///
  /// In en, this message translates to:
  /// **'Tag: {tag}'**
  String importTagged(String tag);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Undo import'**
  String get importUndo;

  /// An import was taken back
  ///
  /// In en, this message translates to:
  /// **'Import undone. {removed} removed, {kept} kept because work has started on them.'**
  String importUndone(int removed, int kept);

  /// Too many rows in a day
  ///
  /// In en, this message translates to:
  /// **'You can import 10,000 rows in a day. Try again tomorrow.'**
  String get importDay;

  /// Too late to undo
  ///
  /// In en, this message translates to:
  /// **'This can no longer be undone.'**
  String get importLate;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'Match columns'**
  String get importMatch;

  /// Under match columns
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row found.} other{{count} rows found.}} Choose where each column goes.'**
  String importMatchText(int count);

  /// A column without a name
  ///
  /// In en, this message translates to:
  /// **'Column {n}'**
  String columnNamed(int n);

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Do not import'**
  String get columnSkip;

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Title of the lead'**
  String get columnTitle;

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get columnDescription;

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Client name'**
  String get columnClient;

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get columnSkills;

  /// Choice for a column
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get columnDeadline;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Currency for amounts without one'**
  String get importCurrency;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Dates such as 03/04/2027'**
  String get importDates;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Day first'**
  String get importDayFirst;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Month first'**
  String get importMonthFirst;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Start these leads in'**
  String get importStage;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Inbox (New)'**
  String get importStageNew;

  /// Choice
  ///
  /// In en, this message translates to:
  /// **'Pipeline (Contacted)'**
  String get importStageContacted;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Tag for every lead'**
  String get importTag;

  /// The tag of a new import
  ///
  /// In en, this message translates to:
  /// **'Imported {day}'**
  String importTagNew(String day);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Check the rows'**
  String get importNext;

  /// A column is missing
  ///
  /// In en, this message translates to:
  /// **'Choose a column for the title or for the client name.'**
  String get importNeedsTitle;

  /// The tag is missing
  ///
  /// In en, this message translates to:
  /// **'Write a tag. It lets you find these leads again.'**
  String get importNeedsTag;

  /// Total of the preview
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No leads will be added.} =1{1 lead will be added.} other{{count} leads will be added.}}'**
  String importWill(int count);

  /// Total of the preview
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 looks like a lead you already have.} other{{count} look like leads you already have.}}'**
  String importHave(int count);

  /// Total of the preview
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row has a problem.} other{{count} rows have problems.}}'**
  String importWrong(int count);

  /// Section of the preview
  ///
  /// In en, this message translates to:
  /// **'The first rows'**
  String get importFirst;

  /// Section of the preview
  ///
  /// In en, this message translates to:
  /// **'Rows with problems'**
  String get importProblems;

  /// A row with a problem
  ///
  /// In en, this message translates to:
  /// **'Row {n}: {text}'**
  String rowNumbered(int n, String text);

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'No title and no client name. It is skipped.'**
  String get rowNoTitle;

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'The email address does not look right. It is left empty.'**
  String get rowEmail;

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'The amount is not a number. It is left empty.'**
  String get rowBudget;

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'The date could not be read. It is left empty.'**
  String get rowDeadline;

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'The same as a row above. It is skipped.'**
  String get rowRepeated;

  /// A problem of a row
  ///
  /// In en, this message translates to:
  /// **'You already have this lead.'**
  String get rowHave;

  /// Tick box
  ///
  /// In en, this message translates to:
  /// **'Add the ones I already have again'**
  String get importAddHave;

  /// Declaration before an import
  ///
  /// In en, this message translates to:
  /// **'I have the right to contact the people in this file. They are my own contacts or they asked to hear from me. This is not a bought or scraped list.'**
  String get importDeclare;

  /// Every row is skipped
  ///
  /// In en, this message translates to:
  /// **'No rows can be imported. Go back and check the columns.'**
  String get importNothing;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Import} =1{Import 1 lead} other{Import {count} leads}}'**
  String importGo(int count);

  /// While an import runs
  ///
  /// In en, this message translates to:
  /// **'Adding leads'**
  String get importRunning;

  /// Progress of an import
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String importDone(int done, int total);

  /// An import stopped
  ///
  /// In en, this message translates to:
  /// **'The import stopped at row {n}. Leads already added are safe.'**
  String importStopped(int n);

  /// Goes on with an import
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get importContinue;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'See these leads'**
  String get importSee;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open the pipeline'**
  String get importSeePipeline;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Download skipped rows'**
  String get importSkippedFile;

  /// Column in the file of skipped rows
  ///
  /// In en, this message translates to:
  /// **'Why it was skipped'**
  String get skippedWhy;

  /// The file cannot be used
  ///
  /// In en, this message translates to:
  /// **'This file is empty.'**
  String get sheetEmpty;

  /// The file cannot be used
  ///
  /// In en, this message translates to:
  /// **'This file has only headings.'**
  String get sheetNoRows;

  /// The file cannot be used
  ///
  /// In en, this message translates to:
  /// **'This file has more than 2,000 rows. Split it into smaller files.'**
  String get sheetTooMany;

  /// The file cannot be used
  ///
  /// In en, this message translates to:
  /// **'This file is larger than 5 MB. Split it into smaller files.'**
  String get sheetTooLarge;

  /// The file cannot be used
  ///
  /// In en, this message translates to:
  /// **'This is not a CSV file. Export your sheet as CSV and try again.'**
  String get sheetNotText;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'From a form'**
  String get cameForm;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'From a webhook'**
  String get cameHook;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'From an email'**
  String get cameMail;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get cameImport;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'From another program'**
  String get cameApi;

  /// How a lead came
  ///
  /// In en, this message translates to:
  /// **'From a job board'**
  String get cameBoard;

  /// Banner on a lead
  ///
  /// In en, this message translates to:
  /// **'This looks like a lead you already have.'**
  String get looksLike;

  /// Says that two leads differ
  ///
  /// In en, this message translates to:
  /// **'Not the same'**
  String get looksNotSame;

  /// Banner on a lead
  ///
  /// In en, this message translates to:
  /// **'Check the address {email}'**
  String addressUnproven(String email);

  /// Banner on a lead
  ///
  /// In en, this message translates to:
  /// **'It was typed into a form or read from an email, so nobody has proved it. Tapish sends nothing there by itself until you say it is right.'**
  String get addressUnprovenText;

  /// Button on the banner
  ///
  /// In en, this message translates to:
  /// **'This address is right'**
  String get addressRight;

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'New lead: {title}'**
  String noticeNewLead(String title);

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'Waits for you to check: {title}'**
  String noticeHeld(String title);

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'Many emails arrived today. The rest were not taken in.'**
  String get noticeMails;

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'Your plan ended, so some lead forms were paused.'**
  String get noticeForms;

  /// Kind of notice in settings
  ///
  /// In en, this message translates to:
  /// **'New leads that arrive'**
  String get kindLead;

  /// Kind of record in the audit log
  ///
  /// In en, this message translates to:
  /// **'Lead form'**
  String get auditForm;

  /// Kind of record in the audit log
  ///
  /// In en, this message translates to:
  /// **'Webhook endpoint'**
  String get auditHook;

  /// Label of a button that changes an order
  ///
  /// In en, this message translates to:
  /// **'Move “{item}” down'**
  String moveDown(String item);

  /// Name of the screens and of the row in the ways leads arrive
  ///
  /// In en, this message translates to:
  /// **'Job boards'**
  String get boards;

  /// Line under "Job boards"
  ///
  /// In en, this message translates to:
  /// **'Saved searches bring in matching public listings'**
  String get boardsLine;

  /// Text at the top of the settings of job boards
  ///
  /// In en, this message translates to:
  /// **'Public listings from boards whose terms allow it. Tapish never applies for you.'**
  String get boardsText;

  /// Under the switch of a board
  ///
  /// In en, this message translates to:
  /// **'Listings are shown with a credit and a link to {board}.'**
  String boardLine(String board);

  /// Under the list of suggestions
  ///
  /// In en, this message translates to:
  /// **'Tapish checks each board once an hour.'**
  String get boardSource;

  /// Shown when no board is on
  ///
  /// In en, this message translates to:
  /// **'Switch on at least one board to search it.'**
  String get boardNoneOn;

  /// Shown when the server reads no job board
  ///
  /// In en, this message translates to:
  /// **'This page is not available.'**
  String get boardsOff;

  /// Banner in the demo
  ///
  /// In en, this message translates to:
  /// **'Sample board and sample listings. The demo asks no real board.'**
  String get boardsDemo;

  /// Heading and link
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get searchesTitle;

  /// Button and page title
  ///
  /// In en, this message translates to:
  /// **'New search'**
  String get searchNew;

  /// Page title for an existing search
  ///
  /// In en, this message translates to:
  /// **'Saved search'**
  String get searchEdit;

  /// Empty list of searches
  ///
  /// In en, this message translates to:
  /// **'No saved search yet. A search looks for listings that match your keywords, as often as you choose.'**
  String get searchesNone;

  /// Shown when there is no search yet
  ///
  /// In en, this message translates to:
  /// **'Saved searches bring in public listings that match your skills. Strong matches go to your inbox. The rest wait here.'**
  String get searchFirst;

  /// For a member when there is no search
  ///
  /// In en, this message translates to:
  /// **'Ask an owner or admin to set up a search.'**
  String get searchAskOwner;

  /// Name of a new search
  ///
  /// In en, this message translates to:
  /// **'Search {n}'**
  String searchDefault(int n);

  /// Under the list of searches
  ///
  /// In en, this message translates to:
  /// **'Added to your inbox by searches today: {n} of 30.'**
  String searchToday(int n);

  /// How often a search runs
  ///
  /// In en, this message translates to:
  /// **'Every hour'**
  String get searchHourly;

  /// How often a search runs
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String searchDaily(String time);

  /// How often a search runs
  ///
  /// In en, this message translates to:
  /// **'Every week on {day} at {time}'**
  String searchWeekly(String day, String time);

  /// Where the matches of a search go
  ///
  /// In en, this message translates to:
  /// **'Inbox at {n} or more, the rest suggested'**
  String searchInbox(int n);

  /// Where the matches of a search go
  ///
  /// In en, this message translates to:
  /// **'Suggestions only'**
  String get searchOnlySuggest;

  /// A search that runs
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get searchOn;

  /// A search that does not run
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get searchPaused;

  /// What the last run of a search did
  ///
  /// In en, this message translates to:
  /// **'Last run: {time}. {added} added to your inbox, {n} suggested.'**
  String searchLast(String time, int added, int n);

  /// When a search runs next
  ///
  /// In en, this message translates to:
  /// **'Next run: {time}'**
  String searchNext(String time);

  /// Button on a search
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get searchRun;

  /// After "Run now"
  ///
  /// In en, this message translates to:
  /// **'The search runs now. New matches appear in a moment.'**
  String get searchRunning;

  /// Snack with Undo
  ///
  /// In en, this message translates to:
  /// **'Search deleted.'**
  String get searchDeleted;

  /// Error under the name
  ///
  /// In en, this message translates to:
  /// **'Give this search a name.'**
  String get searchName;

  /// Label of the boards of a search
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get searchBoards;

  /// Error under the boards
  ///
  /// In en, this message translates to:
  /// **'Choose at least one board.'**
  String get searchBoardsBad;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Keywords to look for'**
  String get searchLook;

  /// Label of the field for one more keyword
  ///
  /// In en, this message translates to:
  /// **'Add a keyword'**
  String get searchLookAdd;

  /// Error under the keywords
  ///
  /// In en, this message translates to:
  /// **'Add at least one keyword to look for.'**
  String get searchLookBad;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Keywords to leave out'**
  String get searchLeave;

  /// Label of the field for one more blocked keyword
  ///
  /// In en, this message translates to:
  /// **'Add a keyword to leave out'**
  String get searchLeaveAdd;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Contract and freelance only'**
  String get searchContract;

  /// Label of how often
  ///
  /// In en, this message translates to:
  /// **'Run this search'**
  String get searchEvery;

  /// Under the time of a search
  ///
  /// In en, this message translates to:
  /// **'Times are in the workspace’s time zone, {zone}.'**
  String searchZone(String zone);

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Add strong matches to my inbox'**
  String get searchAdd;

  /// Label of the score line
  ///
  /// In en, this message translates to:
  /// **'Estimated score of at least'**
  String get searchScore;

  /// Error under the score
  ///
  /// In en, this message translates to:
  /// **'Enter a score from 0 to 100.'**
  String get searchScoreBad;

  /// Under the score line
  ///
  /// In en, this message translates to:
  /// **'Other matches wait under Suggestions. All searches together add at most 30 listings a day to your inbox.'**
  String get searchLimit;

  /// Note on the page of a search
  ///
  /// In en, this message translates to:
  /// **'Tapish adds the listing as a lead and scores it. It never applies for you. You apply on the board yourself.'**
  String get searchPromise;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Create search'**
  String get searchCreate;

  /// Heading of the preview
  ///
  /// In en, this message translates to:
  /// **'What it finds now'**
  String get searchPreview;

  /// Empty preview
  ///
  /// In en, this message translates to:
  /// **'No listing matches right now. The search will keep looking.'**
  String get searchPreviewNone;

  /// Preview
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 listing of the last 7 days matches.} other{{n} listings of the last 7 days match.}}'**
  String searchPreviewCount(int n);

  /// Preview, how the matches divide
  ///
  /// In en, this message translates to:
  /// **'Of the newest {count}, {added} would go to your inbox and {kept} to Suggestions.'**
  String searchPreviewSplit(int count, int added, int kept);

  /// Error
  ///
  /// In en, this message translates to:
  /// **'A workspace can have 10 saved searches. Delete one to add another.'**
  String get searchFull;

  /// Page of an unknown search
  ///
  /// In en, this message translates to:
  /// **'This search does not exist or was deleted.'**
  String get searchGone;

  /// Way back
  ///
  /// In en, this message translates to:
  /// **'Back to job boards'**
  String get searchBack;

  /// For members
  ///
  /// In en, this message translates to:
  /// **'Only owners and admins can change searches.'**
  String get searchNobody;

  /// Title of the list of listings
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// Row above the leads
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 job board suggestion} other{{n} job board suggestions}}'**
  String suggestionsLine(int n);

  /// Text at the top of the suggestions
  ///
  /// In en, this message translates to:
  /// **'Public listings that your searches found and did not add to your inbox.'**
  String get suggestionsText;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No suggestions right now. Your searches keep looking.'**
  String get suggestionsNone;

  /// Empty list after a filter
  ///
  /// In en, this message translates to:
  /// **'Nothing here matches your filter.'**
  String get suggestionsFilterNone;

  /// Label of the filter field
  ///
  /// In en, this message translates to:
  /// **'Filter by a word'**
  String get suggestionsFilter;

  /// Sort choice
  ///
  /// In en, this message translates to:
  /// **'Best match'**
  String get suggestionsBest;

  /// Sort choice
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get suggestionsNew;

  /// Beside the score of a listing
  ///
  /// In en, this message translates to:
  /// **'Estimated score'**
  String get suggestionScore;

  /// Credit link to the listing on the board
  ///
  /// In en, this message translates to:
  /// **'via {board}'**
  String suggestionVia(String board);

  /// The search that found a listing
  ///
  /// In en, this message translates to:
  /// **'Search: {name}'**
  String suggestionBy(String name);

  /// When a listing was posted
  ///
  /// In en, this message translates to:
  /// **'Posted: {time}'**
  String suggestionPosted(String time);

  /// Why a listing was not added by itself
  ///
  /// In en, this message translates to:
  /// **'Below this search’s line'**
  String get suggestionLine;

  /// Why a listing was not added by itself
  ///
  /// In en, this message translates to:
  /// **'Today’s limit of 30 was reached'**
  String get suggestionMost;

  /// Why a listing was not added by itself
  ///
  /// In en, this message translates to:
  /// **'This search only suggests'**
  String get suggestionOnly;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Save as lead'**
  String get suggestionSave;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get suggestionHide;

  /// Snack with Open
  ///
  /// In en, this message translates to:
  /// **'Saved to your inbox.'**
  String get suggestionSaved;

  /// Snack with Undo
  ///
  /// In en, this message translates to:
  /// **'Hidden.'**
  String get suggestionHidden;

  /// Page of an unknown listing
  ///
  /// In en, this message translates to:
  /// **'This listing has closed or was removed.'**
  String get suggestionGone;

  /// Way back
  ///
  /// In en, this message translates to:
  /// **'Back to suggestions'**
  String get suggestionsBack;

  /// Credit link on the page of a listing
  ///
  /// In en, this message translates to:
  /// **'From {board}. View the original listing.'**
  String suggestionOriginal(String board);

  /// Button to the board’s own link
  ///
  /// In en, this message translates to:
  /// **'Apply on {board}'**
  String suggestionApply(String board);

  /// Button for the next 30 listings
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get suggestionMore;

  /// Pay without an upper end
  ///
  /// In en, this message translates to:
  /// **'From {amount}'**
  String payFrom(String amount);

  /// Pay
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String payDay(String amount);

  /// Pay
  ///
  /// In en, this message translates to:
  /// **'{amount} a week'**
  String payWeek(String amount);

  /// Pay
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String payMonth(String amount);

  /// Pay
  ///
  /// In en, this message translates to:
  /// **'{amount} a year'**
  String payYear(String amount);

  /// Banner on a lead
  ///
  /// In en, this message translates to:
  /// **'This listing has closed.'**
  String get listingClosed;

  /// Text of the banner on a lead
  ///
  /// In en, this message translates to:
  /// **'{board} closed it, so its text was removed. Your own notes and changes are still here.'**
  String listingClosedText(String board);

  /// Heading of the credit on a lead from a board
  ///
  /// In en, this message translates to:
  /// **'From {board}'**
  String listingFrom(String board);

  /// Button on a lead from a board
  ///
  /// In en, this message translates to:
  /// **'View the original listing'**
  String get listingOpen;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'A hot listing was added: {title}'**
  String noticeBoard(String title);

  /// Title and settings row
  ///
  /// In en, this message translates to:
  /// **'API and webhooks'**
  String get apiTitle;

  /// Settings row, line under the title
  ///
  /// In en, this message translates to:
  /// **'Let other programs work with your data'**
  String get apiLine;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'An API key lets another program work with this workspace. Treat it like a password. A key can never send a proposal, contract, invoice or email, sign anything, delete anything, record a payment or change settings.'**
  String get apiText;

  /// The plan does not include it
  ///
  /// In en, this message translates to:
  /// **'API keys and webhooks let other tools work with your Tapish data. Included in Pro and Team.'**
  String get apiPlan;

  /// After a plan has ended
  ///
  /// In en, this message translates to:
  /// **'Your keys and webhooks are paused because this workspace is on Free. Nothing was deleted.'**
  String get apiPaused;

  /// Banner in the demo
  ///
  /// In en, this message translates to:
  /// **'This is the demo. Keys work on this screen only, and nothing is sent.'**
  String get apiDemo;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get apiKeys;

  /// Empty
  ///
  /// In en, this message translates to:
  /// **'No API keys yet. Create one to connect another tool.'**
  String get apiKeysNone;

  /// Limit
  ///
  /// In en, this message translates to:
  /// **'A workspace can have 10 active keys. Revoke one to add another.'**
  String get apiKeysFull;

  /// Button and title of the dialog
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get apiKeyNew;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Create key'**
  String get apiKeyCreate;

  /// Label over tick boxes
  ///
  /// In en, this message translates to:
  /// **'What this key may do'**
  String get apiKeyMay;

  /// A right of a key
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get apiMayRead;

  /// Under Read
  ///
  /// In en, this message translates to:
  /// **'Leads with their notes and tasks, clients, people, proposals, contracts, invoices, payments, projects and time.'**
  String get apiMayReadHelp;

  /// A right of a key
  ///
  /// In en, this message translates to:
  /// **'Add and change leads'**
  String get apiMayLeads;

  /// Under the right
  ///
  /// In en, this message translates to:
  /// **'Leads with their notes and tasks.'**
  String get apiMayLeadsHelp;

  /// A right of a key
  ///
  /// In en, this message translates to:
  /// **'Add and change clients'**
  String get apiMayClients;

  /// Under the right
  ///
  /// In en, this message translates to:
  /// **'Clients and the people there. A person that a program added gets no automatic email before they write to you.'**
  String get apiMayClientsHelp;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Choose at least one thing this key may do.'**
  String get apiMayBad;

  /// Label of a choice
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get apiExpires;

  /// Choice for the end of a key
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get apiNever;

  /// Choice for the end of a key
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String apiIn(int days);

  /// Choice for the end of a key
  ///
  /// In en, this message translates to:
  /// **'In 1 year'**
  String get apiInYear;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'create an API key'**
  String get apiKeyWhy;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Copy this key now'**
  String get apiKeyOnce;

  /// Under the title
  ///
  /// In en, this message translates to:
  /// **'It will not be shown again.'**
  String get apiOnceText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'I have copied it'**
  String get apiOnceDone;

  /// Label of the value to copy
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get apiKeyWord;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Another active key has this name.'**
  String get apiKeyName;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get apiKeyRevoke;

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'Revoke “{name}”?'**
  String apiKeyRevokeTitle(String name);

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'Programs that use it stop working at once. This cannot be undone.'**
  String get apiKeyRevokeText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Revoke key'**
  String get apiKeyRevokeYes;

  /// Button on a key that was revoked because its maker left
  ///
  /// In en, this message translates to:
  /// **'Make a new one like it'**
  String get apiKeyAgain;

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Made by {name}, {when}'**
  String apiKeyMade(String name, String when);

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Last used: {when}'**
  String apiKeyUsed(String when);

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get apiKeyUnused;

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Expires: {when}'**
  String apiKeyEnds(String when);

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Reached its limit of 60 requests in a minute: {when}'**
  String apiKeyLimited(String when);

  /// Line of a key
  ///
  /// In en, this message translates to:
  /// **'Revoked because {name} no longer manages this workspace.'**
  String apiKeyLeft(String name);

  /// State of a key
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get apiActive;

  /// State of a key
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get apiExpired;

  /// State of a key
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get apiRevoked;

  /// State of a key or webhook
  ///
  /// In en, this message translates to:
  /// **'Paused: plan'**
  String get apiPausedPlan;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'Outgoing webhooks'**
  String get apiHooks;

  /// Under the section title
  ///
  /// In en, this message translates to:
  /// **'Tapish tells an address of yours when something happens here, so that another program can react.'**
  String get apiHooksText;

  /// Empty
  ///
  /// In en, this message translates to:
  /// **'No endpoints yet. Add one to send events to another tool.'**
  String get apiHooksNone;

  /// Limit
  ///
  /// In en, this message translates to:
  /// **'A workspace can have 5 endpoints. Delete one to add another.'**
  String get apiHooksFull;

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'New endpoint'**
  String get apiHookNew;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get apiHookEdit;

  /// How many events an endpoint gets
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event} other{{count} events}}'**
  String apiHookEvents(int count);

  /// Line of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Last delivery: arrived, {when}'**
  String apiHookGood(String when);

  /// Line of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Last delivery: failed, {when}'**
  String apiHookBad(String when);

  /// Line of an endpoint and empty log
  ///
  /// In en, this message translates to:
  /// **'Nothing has been sent to this address yet.'**
  String get apiHookQuiet;

  /// State of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Stopped after failures'**
  String get apiHookFailing;

  /// Banner
  ///
  /// In en, this message translates to:
  /// **'Tapish stopped sending to this address because nothing got through for 3 days. Fix the receiving side, then turn it on again.'**
  String get apiHookFailingText;

  /// State of an endpoint
  ///
  /// In en, this message translates to:
  /// **'Paused: needs a check'**
  String get apiHookCheck;

  /// Banner
  ///
  /// In en, this message translates to:
  /// **'Paused because {name}, who set this up, no longer manages this workspace. Should Tapish keep sending these events to this address? You get a new secret, and the old one stops at once.'**
  String apiHookCheckText(String name);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Keep and take over'**
  String get apiHookKeep;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'take over an endpoint'**
  String get apiHookKeepWhy;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn on again'**
  String get apiHookOn;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Send events to this address'**
  String get apiHookSwitch;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get apiHookAddress;

  /// Help under the address
  ///
  /// In en, this message translates to:
  /// **'Starts with https://'**
  String get apiHookAddressHelp;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'What it is for'**
  String get apiHookAbout;

  /// Label over tick boxes
  ///
  /// In en, this message translates to:
  /// **'Events to send'**
  String get apiHookWhich;

  /// Line under the form
  ///
  /// In en, this message translates to:
  /// **'Events include client names and amounts. Send them only to a tool you trust.'**
  String get apiHookTrust;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'choose where your data goes'**
  String get apiHookWhy;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'The address must start with https://.'**
  String get apiHookHttps;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Use the standard https port. Leave the port out of the address.'**
  String get apiHookPort;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This is not a public web address. Check the spelling.'**
  String get apiHookBadAddress;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This address is already on your list.'**
  String get apiHookSame;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Choose at least one event.'**
  String get apiHookNoEvent;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Wait a minute before the next test.'**
  String get apiHookBusy;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Turn it on first.'**
  String get apiHookOffNow;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This endpoint does not exist any more.'**
  String get apiHookGone;

  /// Label of the value to copy
  ///
  /// In en, this message translates to:
  /// **'Signing secret'**
  String get apiHookSecret;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Copy this secret now'**
  String get apiHookSecretOnce;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send a test'**
  String get apiHookTest;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'A test is on its way. Its result appears below.'**
  String get apiHookTested;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Create a new secret'**
  String get apiHookNewSecret;

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'Create a new secret?'**
  String get apiHookNewSecretTitle;

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'The old secret keeps working for 24 hours, then stops.'**
  String get apiHookNewSecretText;

  /// End of the sentence that says why a code is needed
  ///
  /// In en, this message translates to:
  /// **'create a new secret'**
  String get apiHookNewSecretWhy;

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'Delete this endpoint?'**
  String get apiHookDeleteTitle;

  /// Confirmation
  ///
  /// In en, this message translates to:
  /// **'Tapish stops sending to it, and its delivery log is deleted.'**
  String get apiHookDeleteText;

  /// Back button
  ///
  /// In en, this message translates to:
  /// **'Back to API and webhooks'**
  String get apiBack;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'Delivery log'**
  String get apiLog;

  /// Under the section title
  ///
  /// In en, this message translates to:
  /// **'The last 30 days, newest first.'**
  String get apiLogText;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get apiLogAll;

  /// Filter and state
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get apiLogFailed;

  /// Empty filter
  ///
  /// In en, this message translates to:
  /// **'Nothing failed.'**
  String get apiLogNoneFailed;

  /// State of a delivery
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get apiLogArrived;

  /// State of a delivery
  ///
  /// In en, this message translates to:
  /// **'Failed, next try: {when}'**
  String apiLogNext(String when);

  /// State of a delivery
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get apiLogWaiting;

  /// How often it was tried
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 try} other{{count} tries}}'**
  String apiLogTries(int count);

  /// The number a server answered
  ///
  /// In en, this message translates to:
  /// **'Answer {code}'**
  String apiLogCode(String code);

  /// How long it took
  ///
  /// In en, this message translates to:
  /// **'{n} ms'**
  String apiLogTook(int n);

  /// Nobody answered
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get apiLogNobody;

  /// Why it was not sent
  ///
  /// In en, this message translates to:
  /// **'The address points to a private network'**
  String get apiLogPrivate;

  /// Why it failed
  ///
  /// In en, this message translates to:
  /// **'No answer within 10 seconds'**
  String get apiLogLate;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'What was sent'**
  String get apiLogMessage;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'What came back'**
  String get apiLogReply;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get apiLogAgain;

  /// Message
  ///
  /// In en, this message translates to:
  /// **'It is on its way again.'**
  String get apiLogAgainDone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get apiLogRefresh;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A lead arrives or is added'**
  String get apiEventLeadNew;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A lead gets a score'**
  String get apiEventLeadScored;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A lead changes its stage'**
  String get apiEventLeadMoved;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A proposal is sent'**
  String get apiEventProposalSent;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A proposal is viewed'**
  String get apiEventProposalSeen;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A proposal is accepted'**
  String get apiEventProposalYes;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A proposal is declined'**
  String get apiEventProposalNo;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A contract is signed'**
  String get apiEventSigned;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'An invoice is sent'**
  String get apiEventInvoiceSent;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'An invoice is viewed'**
  String get apiEventInvoiceSeen;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'An invoice is paid'**
  String get apiEventInvoicePaid;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'An invoice is overdue'**
  String get apiEventInvoiceLate;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A payment is recorded'**
  String get apiEventPayment;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A call is booked'**
  String get apiEventBooking;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A client is added'**
  String get apiEventClient;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'A test'**
  String get apiEventTest;

  /// Event
  ///
  /// In en, this message translates to:
  /// **'An automation'**
  String get apiEventAutomation;

  /// Section
  ///
  /// In en, this message translates to:
  /// **'How to use the API'**
  String get apiUse;

  /// Under the section title
  ///
  /// In en, this message translates to:
  /// **'Requests go to the address below and carry the key. Lists come in pages of up to 100, and a new record needs its own Idempotency-Key, so that a repeated request makes it only once.'**
  String get apiUseText;

  /// Label of the value to copy
  ///
  /// In en, this message translates to:
  /// **'Address of the API'**
  String get apiUseAddress;

  /// What can be asked for
  ///
  /// In en, this message translates to:
  /// **'Read: leads, clients, people, proposals, contracts, invoices, payments, projects, time-entries. Add and change: leads, notes, tasks, clients, people.'**
  String get apiUseRoutes;

  /// Step of an automation
  ///
  /// In en, this message translates to:
  /// **'Tell another program'**
  String get doHook;

  /// Label
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get doHookWhich;

  /// No endpoint to choose
  ///
  /// In en, this message translates to:
  /// **'There is no endpoint yet. An owner or admin adds one in Settings, API and webhooks.'**
  String get doHookNone;

  /// Error of a step
  ///
  /// In en, this message translates to:
  /// **'The endpoint of this step does not exist any more.'**
  String get doHookGone;

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'A new API key was made: {name}'**
  String noticeKeyMade(String name);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'An API key was revoked: {name}'**
  String noticeKeyGone(String name);

  /// Notice. Name is an address.
  ///
  /// In en, this message translates to:
  /// **'Nothing got through to {name} for 3 days, so Tapish stopped sending to it.'**
  String noticeHookStopped(String name);

  /// Notice
  ///
  /// In en, this message translates to:
  /// **'{name} no longer manages this workspace. Their API keys and webhooks were switched off. Keep what you still need.'**
  String noticeSetupLeft(String name);

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get auditKey;

  /// Kind of record
  ///
  /// In en, this message translates to:
  /// **'Webhook address'**
  String get auditEndpoint;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Hot leads'**
  String get alertHot;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Leads and tasks assigned to me'**
  String get alertAssigned;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Answers to proposals, contracts and invoices'**
  String get alertDocument;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Documents that were opened'**
  String get alertOpened;

  /// Kind of notification.
  ///
  /// In en, this message translates to:
  /// **'Connections that need attention'**
  String get alertConnection;

  /// When a connection to Slack took too long.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Start again.'**
  String get alertCodeOld;

  /// When Slack said no.
  ///
  /// In en, this message translates to:
  /// **'Slack was not connected. Try again.'**
  String get alertSlackFailed;

  /// Under the heading of the settings for notifications.
  ///
  /// In en, this message translates to:
  /// **'What Tapish tells you, and where. These choices are yours alone and count in every workspace.'**
  String get alertsText;

  /// Banner in the demo.
  ///
  /// In en, this message translates to:
  /// **'This is the demo. You can try every choice, but nothing is sent.'**
  String get alertsDemo;

  /// When the server did not answer.
  ///
  /// In en, this message translates to:
  /// **'Your devices and connections could not be loaded.'**
  String get alertsNotLoaded;

  /// Heading of the channels.
  ///
  /// In en, this message translates to:
  /// **'Where to tell you'**
  String get alertWays;

  /// A channel for notifications.
  ///
  /// In en, this message translates to:
  /// **'In the app'**
  String get alertInApp;

  /// Under the channel "In the app".
  ///
  /// In en, this message translates to:
  /// **'Always on. Everything stands in the list behind the bell.'**
  String get alertInAppOn;

  /// Under the channel "Email" when the address is not known.
  ///
  /// In en, this message translates to:
  /// **'Your account email'**
  String get alertEmailYours;

  /// A channel: notifications on the lock screen or in the browser.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get alertPush;

  /// Under the channel "Push".
  ///
  /// In en, this message translates to:
  /// **'On for this device'**
  String get alertPushOn;

  /// Under the channel "Push".
  ///
  /// In en, this message translates to:
  /// **'Off for this device'**
  String get alertPushOff;

  /// Under the channel "Push" when this device cannot show them.
  ///
  /// In en, this message translates to:
  /// **'On for another device'**
  String get alertPushOther;

  /// Under the channel "Push".
  ///
  /// In en, this message translates to:
  /// **'Blocked in your browser. Allow notifications in the browser’s settings for this site, then come back.'**
  String get alertPushBlocked;

  /// Under the channel "Push".
  ///
  /// In en, this message translates to:
  /// **'Blocked in your device settings. Allow notifications for Tapish there, then come back.'**
  String get alertPushBlockedPhone;

  /// A button and the title of its dialog.
  ///
  /// In en, this message translates to:
  /// **'Turn on for this device'**
  String get alertPushTurnOn;

  /// Asked before the device asks for permission.
  ///
  /// In en, this message translates to:
  /// **'Get told when a hot lead arrives or a client replies. On your lock screen, notifications never show client names or amounts unless you turn that on.'**
  String get alertPushWhy;

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get alertPushYes;

  /// After it worked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are on for this device.'**
  String get alertPushDone;

  /// After it did not work.
  ///
  /// In en, this message translates to:
  /// **'Notifications could not be turned on.'**
  String get alertPushFailed;

  /// A device in a list.
  ///
  /// In en, this message translates to:
  /// **'{name} (this device)'**
  String alertThis(String name);

  /// A switch for one device or chat.
  ///
  /// In en, this message translates to:
  /// **'Show client names and amounts'**
  String get alertDetails;

  /// A button for one device.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get alertTurnOff;

  /// A button and a title. The name is Slack or Telegram.
  ///
  /// In en, this message translates to:
  /// **'Connect {name}'**
  String alertConnect(String name);

  /// After a chat was connected. The name is a channel.
  ///
  /// In en, this message translates to:
  /// **'Connected. Alerts will go to {name}.'**
  String alertConnected(String name);

  /// Under Slack or Telegram. The name is a channel.
  ///
  /// In en, this message translates to:
  /// **'Alerts go to {name}'**
  String alertGoesTo(String name);

  /// Under Slack or Telegram.
  ///
  /// In en, this message translates to:
  /// **'Takes no more alerts. Disconnect it, then connect it again.'**
  String get alertBroken;

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get alertDisconnect;

  /// Under Slack before it is connected.
  ///
  /// In en, this message translates to:
  /// **'Alerts in one channel, or in your own direct messages.'**
  String get alertSlackText;

  /// Before going to Slack.
  ///
  /// In en, this message translates to:
  /// **'Tapish will post your alerts to one Slack channel, or to your own direct messages. It cannot read anything in Slack.'**
  String get alertSlackAsk;

  /// In the phone app.
  ///
  /// In en, this message translates to:
  /// **'Slack is connected in the web app. Open {site} in a browser, then go to Settings, Notifications.'**
  String alertSlackWeb(String site);

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Continue to Slack'**
  String get alertSlackGo;

  /// Under Telegram before it is connected.
  ///
  /// In en, this message translates to:
  /// **'Alerts in a chat with the Tapish bot.'**
  String get alertTelegramText;

  /// In the dialog.
  ///
  /// In en, this message translates to:
  /// **'Open Telegram and press Start in the chat with the Tapish bot. This window closes by itself when that worked.'**
  String get alertTelegramAsk;

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Open Telegram'**
  String get alertTelegramGo;

  /// Over a code that can be copied. The bot is a name.
  ///
  /// In en, this message translates to:
  /// **'Or send @{bot} this code, within 10 minutes'**
  String alertTelegramCode(String bot);

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get alertTest;

  /// After the button was pressed.
  ///
  /// In en, this message translates to:
  /// **'A test is on its way to every place that is on.'**
  String get alertTestSent;

  /// Under the heading of the choices.
  ///
  /// In en, this message translates to:
  /// **'Everything is in the app. Choose what else happens.'**
  String get alertKindsText;

  /// Spoken name of a chip. The kind is a kind of notification, the way is Push, Email or Slack.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {way}'**
  String alertBy(String kind, String way);

  /// Under the choices.
  ///
  /// In en, this message translates to:
  /// **'Security alerts, and emails about your plan and your account, are always sent.'**
  String get alertAlways;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get alertQuiet;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'Push, Slack and Telegram wait. When quiet hours end you get one summary. Emails to clients have hours of their own.'**
  String get alertQuietText;

  /// A switch.
  ///
  /// In en, this message translates to:
  /// **'Keep quiet hours'**
  String get alertQuietOn;

  /// The start of the quiet hours.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get alertFrom;

  /// The end of the quiet hours.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get alertTo;

  /// Before the days of the week.
  ///
  /// In en, this message translates to:
  /// **'Nights that begin on'**
  String get alertDays;

  /// Before two kinds of notification.
  ///
  /// In en, this message translates to:
  /// **'Still tell me about'**
  String get alertStill;

  /// Heading.
  ///
  /// In en, this message translates to:
  /// **'Emails that sum up'**
  String get alertDigest;

  /// Under the heading.
  ///
  /// In en, this message translates to:
  /// **'The daily digest lists what needs you today. The weekly summary comes on Monday. Nothing to report means no email.'**
  String get alertDigestText;

  /// A switch.
  ///
  /// In en, this message translates to:
  /// **'Daily digest'**
  String get alertDigestOn;

  /// The time of the daily digest.
  ///
  /// In en, this message translates to:
  /// **'Send at'**
  String get alertDigestAt;

  /// A switch.
  ///
  /// In en, this message translates to:
  /// **'Weekdays only'**
  String get alertWeekdays;

  /// A switch.
  ///
  /// In en, this message translates to:
  /// **'Weekly summary'**
  String get alertWeekly;

  /// A button.
  ///
  /// In en, this message translates to:
  /// **'Reset to the starting settings'**
  String get alertReset;

  /// After the button was pressed.
  ///
  /// In en, this message translates to:
  /// **'Settings reset.'**
  String get alertResetDone;

  /// Under "Notifications" in the settings.
  ///
  /// In en, this message translates to:
  /// **'Push, email, chat, quiet hours'**
  String get alertsLine;

  /// A notification. The name is Slack or Telegram.
  ///
  /// In en, this message translates to:
  /// **'{name} takes no more alerts from Tapish'**
  String noticeChatStopped(String name);

  /// A button under the list of notifications.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get noticeSettings;

  /// A notification. The title is that of the lead.
  ///
  /// In en, this message translates to:
  /// **'A hot lead arrived: {title}'**
  String noticeHotLead(String title);

  /// Settings row, title of the screen, and a button that leads there.
  ///
  /// In en, this message translates to:
  /// **'Your calendars'**
  String get calendars;

  /// Settings: what is behind Your calendars.
  ///
  /// In en, this message translates to:
  /// **'Google, Outlook and Apple'**
  String get calendarsLine;

  /// Under the title of Your calendars.
  ///
  /// In en, this message translates to:
  /// **'Keep bookings away from the times you are busy elsewhere, and see your Tapish items in the calendar app you use.'**
  String get calendarsText;

  /// Demo: note on Your calendars.
  ///
  /// In en, this message translates to:
  /// **'These are examples. The demo reads no calendar, and its address does not work.'**
  String get calendarsDemo;

  /// Error on Your calendars.
  ///
  /// In en, this message translates to:
  /// **'Your calendars could not be loaded.'**
  String get calendarsNotLoaded;

  /// Heading: calendars whose busy times block bookings.
  ///
  /// In en, this message translates to:
  /// **'Calendars you use elsewhere'**
  String get outsideTitle;

  /// What the other calendars are for.
  ///
  /// In en, this message translates to:
  /// **'Your booking page offers no time that is busy in these calendars. Tapish reads them about every half hour. It keeps only when you are busy, never titles or guests.'**
  String get outsideText;

  /// Button and title of the dialog.
  ///
  /// In en, this message translates to:
  /// **'Add a calendar'**
  String get outsideAdd;

  /// Dialog for adding a calendar.
  ///
  /// In en, this message translates to:
  /// **'Paste the private address of your calendar. Tapish can only read it.'**
  String get outsideAddText;

  /// Button in the dialog that stores it.
  ///
  /// In en, this message translates to:
  /// **'Add calendar'**
  String get outsideAddDo;

  /// Field: what the person calls this calendar.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get outsideName;

  /// Help under the name of a calendar.
  ///
  /// In en, this message translates to:
  /// **'Shown on the busy times, only to you. For example “Family”.'**
  String get outsideNameHelp;

  /// Field: address of a calendar file.
  ///
  /// In en, this message translates to:
  /// **'Calendar address'**
  String get outsideAddress;

  /// Where to find the address. The words in quotes are Google’s.
  ///
  /// In en, this message translates to:
  /// **'Google: in the settings of your calendar, copy “Secret address in iCal format”.'**
  String get outsideGoogle;

  /// Where to find the address in Outlook on the web.
  ///
  /// In en, this message translates to:
  /// **'Outlook: under Settings, Calendar, Shared calendars, publish the calendar and copy the ICS link.'**
  String get outsideOutlook;

  /// Where to find the address in iCloud.
  ///
  /// In en, this message translates to:
  /// **'Apple: in iCloud Calendar, turn on Public Calendar and copy its link. Anyone who has that link can see the calendar.'**
  String get outsideApple;

  /// Error under the address of a calendar.
  ///
  /// In en, this message translates to:
  /// **'Enter the whole address. It starts with https:// or webcal://.'**
  String get outsideBadAddress;

  /// Error under the name of a calendar.
  ///
  /// In en, this message translates to:
  /// **'Give this calendar a name.'**
  String get outsideBadName;

  /// Error: the same address twice.
  ///
  /// In en, this message translates to:
  /// **'You have already added this calendar.'**
  String get outsideSame;

  /// The most calendars a person can add.
  ///
  /// In en, this message translates to:
  /// **'You can add {n} calendars.'**
  String outsideMost(int n);

  /// Problem of another calendar: not found or not allowed.
  ///
  /// In en, this message translates to:
  /// **'This address no longer works. Copy it again from your calendar.'**
  String get outsideGone;

  /// Problem of another calendar: something else is there.
  ///
  /// In en, this message translates to:
  /// **'There is no calendar at this address.'**
  String get outsideNot;

  /// Problem of another calendar.
  ///
  /// In en, this message translates to:
  /// **'This calendar is too large to read.'**
  String get outsideBig;

  /// Problem of another calendar: no answer.
  ///
  /// In en, this message translates to:
  /// **'This calendar could not be read. Tapish keeps trying.'**
  String get outsideFails;

  /// Under a problem of another calendar.
  ///
  /// In en, this message translates to:
  /// **'The busy times from the last reading still block bookings.'**
  String get outsideKept;

  /// How many busy times a calendar has from now on.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No busy times ahead} one{1 busy time ahead} other{{count} busy times ahead}}'**
  String outsideTimes(int count);

  /// Button: read another calendar at once.
  ///
  /// In en, this message translates to:
  /// **'Read now'**
  String get outsideReadNow;

  /// Button: remove another calendar.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get outsideRemove;

  /// Question before removing another calendar.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”?'**
  String outsideRemoveAsk(String name);

  /// Text of that question.
  ///
  /// In en, this message translates to:
  /// **'Its busy times no longer block bookings. Nothing changes in the calendar itself.'**
  String get outsideRemoveText;

  /// Heading, and a button on the calendar that leads there.
  ///
  /// In en, this message translates to:
  /// **'Add to my calendar'**
  String get feedAdd;

  /// What the private address is.
  ///
  /// In en, this message translates to:
  /// **'A private address that Google, Outlook, Apple and other calendar apps can read.'**
  String get feedText;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Create my private address'**
  String get feedMake;

  /// Title of the dialog that shows the address once.
  ///
  /// In en, this message translates to:
  /// **'Your private address'**
  String get feedMade;

  /// Label of the address.
  ///
  /// In en, this message translates to:
  /// **'Address for your calendar app'**
  String get feedAddress;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Make a new address'**
  String get feedAgain;

  /// Question.
  ///
  /// In en, this message translates to:
  /// **'Make a new address?'**
  String get feedAgainAsk;

  /// Text of that question.
  ///
  /// In en, this message translates to:
  /// **'The old one stops working at once, and calendars that use it will stop updating.'**
  String get feedAgainText;

  /// Button: end the private address.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get feedEnd;

  /// Question.
  ///
  /// In en, this message translates to:
  /// **'Turn off your private address?'**
  String get feedEndAsk;

  /// Text of that question.
  ///
  /// In en, this message translates to:
  /// **'Calendars that use it will stop updating.'**
  String get feedEndText;

  /// When a calendar was read last. The value is a moment, such as Today, 14:30.
  ///
  /// In en, this message translates to:
  /// **'Last read {at}'**
  String feedRead(String at);

  /// A calendar that was never read.
  ///
  /// In en, this message translates to:
  /// **'Not read yet'**
  String get feedUnread;

  /// What the private address includes.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get feedBookings;

  /// What the private address includes.
  ///
  /// In en, this message translates to:
  /// **'Tasks with a time'**
  String get feedTasks;

  /// What the private address includes.
  ///
  /// In en, this message translates to:
  /// **'Tasks with a date only'**
  String get feedDays;

  /// What the private address includes.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get feedFollowUps;

  /// What the private address includes.
  ///
  /// In en, this message translates to:
  /// **'Invoice due dates and proposal end dates'**
  String get feedDates;

  /// Switch.
  ///
  /// In en, this message translates to:
  /// **'Show names and titles'**
  String get feedNames;

  /// Help under the switch.
  ///
  /// In en, this message translates to:
  /// **'When off, items are only named “Tapish: booking”, “Tapish: task” and so on.'**
  String get feedNamesHelp;

  /// Note under the private address.
  ///
  /// In en, this message translates to:
  /// **'Treat this address like a password. Anyone who has it can read these items.'**
  String get feedSecret;

  /// Note under the private address.
  ///
  /// In en, this message translates to:
  /// **'Other calendar apps choose how often they read this address. Changes can take some hours to show there.'**
  String get feedSlow;

  /// Your calendars: first day of the week.
  ///
  /// In en, this message translates to:
  /// **'The week starts on {day}, from your region.'**
  String weekStartsOn(String day);

  /// Dialog for a busy time from another calendar.
  ///
  /// In en, this message translates to:
  /// **'This busy time comes from a calendar you use elsewhere. Change it there.'**
  String get busyElsewhere;

  /// A notification.
  ///
  /// In en, this message translates to:
  /// **'Your calendar “{name}” can no longer be read'**
  String noticeCalendarStopped(String name);

  /// Button beside a phone number. The person writes and sends there.
  ///
  /// In en, this message translates to:
  /// **'Open in WhatsApp'**
  String get openWhatsApp;

  /// Group of search results that do or open something
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get commandsWord;

  /// Command in the search that opens a place
  ///
  /// In en, this message translates to:
  /// **'Go to {place}'**
  String goTo(String place);

  /// Command: asks how to add a lead
  ///
  /// In en, this message translates to:
  /// **'New lead'**
  String get commandLead;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'New invoice'**
  String get commandInvoice;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'New proposal'**
  String get commandProposal;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get commandProject;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'Import leads from a spreadsheet'**
  String get commandImport;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'Switch between light and dark'**
  String get commandTheme;

  /// Command in the search
  ///
  /// In en, this message translates to:
  /// **'Switch workspace'**
  String get commandWorkspace;

  /// Name of the search over everything
  ///
  /// In en, this message translates to:
  /// **'Search and commands'**
  String get searchTitle;

  /// Button that opens the search over everything
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchOpen;

  /// Hint in the search box
  ///
  /// In en, this message translates to:
  /// **'Search or type a command'**
  String get searchHint;

  /// Line at the foot of the search
  ///
  /// In en, this message translates to:
  /// **'Up and Down to move. Enter to open. Esc to close.'**
  String get searchKeys;

  /// Shown in a kind with nothing typed
  ///
  /// In en, this message translates to:
  /// **'Type two letters or more to search.'**
  String get searchMore;

  /// No result
  ///
  /// In en, this message translates to:
  /// **'Nothing found for ‘{text}’. Check the spelling, or search with fewer words.'**
  String searchNothing(String text);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// Group with the records opened last
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentWord;

  /// Forgets the records opened last
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get recentClear;

  /// Nothing opened yet
  ///
  /// In en, this message translates to:
  /// **'Records you open will show here.'**
  String get recentNone;

  /// Title of the list of shortcuts
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keysTitle;

  /// Where a shortcut works
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get keysEverywhere;

  /// Where a shortcut works
  ///
  /// In en, this message translates to:
  /// **'Proposal editor'**
  String get keysEditor;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Show this list'**
  String get keysThis;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Close what is on top'**
  String get keysClose;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Next lead'**
  String get keysNextLead;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Previous lead'**
  String get keysPreviousLead;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Write a proposal for the open lead'**
  String get keysDraft;

  /// What a shortcut does
  ///
  /// In en, this message translates to:
  /// **'Snooze the open lead'**
  String get keysSnooze;

  /// What a shortcut does in the calendar
  ///
  /// In en, this message translates to:
  /// **'Go to today'**
  String get keysToday;

  /// What a shortcut does in the editor
  ///
  /// In en, this message translates to:
  /// **'Next flag'**
  String get keysNextFlag;

  /// What a shortcut does in the editor
  ///
  /// In en, this message translates to:
  /// **'Previous flag'**
  String get keysPreviousFlag;

  /// Name of the key
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get keyEnter;

  /// Name of the key, without a space
  ///
  /// In en, this message translates to:
  /// **'PageUp'**
  String get keyPageUp;

  /// Name of the key, without a space
  ///
  /// In en, this message translates to:
  /// **'PageDown'**
  String get keyPageDown;

  /// Button in the settings
  ///
  /// In en, this message translates to:
  /// **'See all shortcuts'**
  String get keysAll;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Single-key shortcuts'**
  String get singleKeys;

  /// Help of the switch
  ///
  /// In en, this message translates to:
  /// **'Turn off if you use speech input or a screen reader that uses single keys. The choice stays on this device.'**
  String get singleKeysHelp;

  /// Line under Search on the More screen
  ///
  /// In en, this message translates to:
  /// **'Find any record, setting or command'**
  String get moreSearch;

  /// Title of the second step of signing in
  ///
  /// In en, this message translates to:
  /// **'Enter your code'**
  String get stepTitle;

  /// Under stepTitle
  ///
  /// In en, this message translates to:
  /// **'Open your authenticator app and enter the 6-digit code for Tapish.'**
  String get stepText;

  /// A wrong code of the authenticator app
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Codes change every 30 seconds, so use the newest one.'**
  String get stepWrong;

  /// Added after the third wrong code
  ///
  /// In en, this message translates to:
  /// **'If codes keep failing, check that your phone sets its clock automatically.'**
  String get stepClock;

  /// After five wrong codes of the authenticator app
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait 5 minutes and try again.'**
  String get stepClosed;

  /// Link and title of the screen for a recovery code
  ///
  /// In en, this message translates to:
  /// **'Use a recovery code'**
  String get stepRecovery;

  /// When a new password also needs the second step
  ///
  /// In en, this message translates to:
  /// **'This account has two-step verification. Enter the code from your authenticator app too.'**
  String get stepNeeded;

  /// A short message
  ///
  /// In en, this message translates to:
  /// **'The reset was cancelled because you signed in.'**
  String get resetCancelled;

  /// Under the title stepRecovery
  ///
  /// In en, this message translates to:
  /// **'Enter one of the recovery codes you saved when you turned on two-step verification. It lets you in and turns two-step verification off, so set it up again right after.'**
  String get recoveryText;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get recoveryCode;

  /// Error of a field
  ///
  /// In en, this message translates to:
  /// **'That recovery code is not right, or it was already used.'**
  String get recoveryWrong;

  /// After five wrong recovery codes
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait 15 minutes and try again.'**
  String get recoveryClosed;

  /// Link
  ///
  /// In en, this message translates to:
  /// **'I do not have my codes'**
  String get recoveryNone;

  /// A notice on the security page
  ///
  /// In en, this message translates to:
  /// **'You used a recovery code, so two-step verification is off. Set it up again to keep your account safe.'**
  String get recoveryUsed;

  /// Explains the slow way back
  ///
  /// In en, this message translates to:
  /// **'We can turn off two-step verification for your account. To keep it safe this takes 72 hours. We will email {email} now, one day before, and when it is done. Signing in with your authenticator app cancels it.'**
  String lostText(String email);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Start the 72-hour reset'**
  String get lostStart;

  /// When is a day and a time
  ///
  /// In en, this message translates to:
  /// **'Two-step verification will be turned off on {when}. Check your email. You can close this screen.'**
  String lostRuns(String when);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Cancel the reset'**
  String get lostCancel;

  /// Title and name of the setting
  ///
  /// In en, this message translates to:
  /// **'Two-step verification'**
  String get twoStep;

  /// Under twoStep
  ///
  /// In en, this message translates to:
  /// **'A code from an app on your phone, asked after the first step of signing in. It protects your clients’ data even when someone reads your email or knows your password.'**
  String get twoStepText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get twoStepTurnOn;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get twoStepTurnOff;

  /// State and short message
  ///
  /// In en, this message translates to:
  /// **'Two-step verification is on.'**
  String get twoStepIsOn;

  /// State
  ///
  /// In en, this message translates to:
  /// **'On since {day}'**
  String twoStepSince(String day);

  /// Short message
  ///
  /// In en, this message translates to:
  /// **'Two-step verification is off.'**
  String get twoStepIsOff;

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'You have not confirmed that you saved your recovery codes.'**
  String get twoStepNotSaved;

  /// State
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No recovery codes left} =1{1 recovery code left} other{{n} recovery codes left}}'**
  String twoStepCodesLeft(int n);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Make new codes'**
  String get twoStepNewCodes;

  /// A notice
  ///
  /// In en, this message translates to:
  /// **'Two-step verification was turned off by a reset on {day}. Turn it on again.'**
  String twoStepWasReset(String day);

  /// Title of a question
  ///
  /// In en, this message translates to:
  /// **'Turn off two-step verification?'**
  String get twoStepOffAsk;

  /// Text of the question
  ///
  /// In en, this message translates to:
  /// **'Signing in will need only your email or your password. Your recovery codes stop working.'**
  String get twoStepOffText;

  /// End of the sentence "This is needed to …"
  ///
  /// In en, this message translates to:
  /// **'set up two-step verification'**
  String get toTwoStepOn;

  /// End of the sentence "This is needed to …"
  ///
  /// In en, this message translates to:
  /// **'turn off two-step verification'**
  String get toTwoStepOff;

  /// End of the sentence "This is needed to …"
  ///
  /// In en, this message translates to:
  /// **'make new recovery codes'**
  String get toNewCodes;

  /// End of the sentence "This is needed to …"
  ///
  /// In en, this message translates to:
  /// **'change your email'**
  String get toChangeEmail;

  /// In the dialog that asks who is there
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get confirmApp;

  /// Step 1
  ///
  /// In en, this message translates to:
  /// **'Get an authenticator app'**
  String get setAppTitle;

  /// Step 1
  ///
  /// In en, this message translates to:
  /// **'You need an authenticator app on your phone, such as Google Authenticator, Microsoft Authenticator or 1Password.'**
  String get setAppText;

  /// Step 2
  ///
  /// In en, this message translates to:
  /// **'Add Tapish to the app'**
  String get setAddTitle;

  /// Step 2
  ///
  /// In en, this message translates to:
  /// **'Scan this code with the app.'**
  String get setAddText;

  /// What a screen reader says for the QR code
  ///
  /// In en, this message translates to:
  /// **'QR code. Use the key below if you cannot scan.'**
  String get setQr;

  /// Label above the key
  ///
  /// In en, this message translates to:
  /// **'Cannot scan? Enter this key by hand'**
  String get setKey;

  /// Button on a phone
  ///
  /// In en, this message translates to:
  /// **'Open in my authenticator app'**
  String get setOpenApp;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'6-digit code from the app'**
  String get setCode;

  /// Step 3
  ///
  /// In en, this message translates to:
  /// **'Save your recovery codes'**
  String get setSaveTitle;

  /// Step 3
  ///
  /// In en, this message translates to:
  /// **'Each code works once. Keep them somewhere safe that is not this phone. Without your phone and without these codes you will be locked out for 72 hours.'**
  String get setSaveText;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get setCopyAll;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Download as a text file'**
  String get setDownload;

  /// Checkbox
  ///
  /// In en, this message translates to:
  /// **'I have saved these codes'**
  String get setSaved;

  /// Button that ends the set-up
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get setDone;

  /// First line of the text file
  ///
  /// In en, this message translates to:
  /// **'Recovery codes for your Tapish account'**
  String get setFile;

  /// Mark on the session in use
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get visitHere;

  /// Line of a session
  ///
  /// In en, this message translates to:
  /// **'Signed in on {day} · Last used {when}'**
  String visitSeen(String day, String when);

  /// Label of a button; followed by the name of the device for a screen reader
  ///
  /// In en, this message translates to:
  /// **'Sign out this device'**
  String get visitEnd;

  /// A short message
  ///
  /// In en, this message translates to:
  /// **'That device is signed out.'**
  String get visitEnded;

  /// A session whose program is not known
  ///
  /// In en, this message translates to:
  /// **'An unknown device'**
  String get visitUnknown;

  /// A browser or the app on a system, for example Chrome on Windows
  ///
  /// In en, this message translates to:
  /// **'{program} on {system}'**
  String visitOn(String program, String system);

  /// Button and title
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// Under changeEmail
  ///
  /// In en, this message translates to:
  /// **'We send a code to your old address and one to the new address. The email changes when both are entered. Until then you sign in with the old one.'**
  String get changeEmailText;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get newEmail;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send the codes'**
  String get sendCodes;

  /// Label of a field
  ///
  /// In en, this message translates to:
  /// **'Code sent to {email}'**
  String codeFrom(String email);

  /// Error of a field
  ///
  /// In en, this message translates to:
  /// **'That is already your email.'**
  String get emailSame;

  /// A short message
  ///
  /// In en, this message translates to:
  /// **'Your email is now {email}.'**
  String emailChanged(String email);

  /// An error
  ///
  /// In en, this message translates to:
  /// **'One of the codes is not right, or it has expired. Check both, or send new ones.'**
  String get emailCodesWrong;

  /// An error
  ///
  /// In en, this message translates to:
  /// **'Confirm again that it is you.'**
  String get confirmAgain;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get withGoogle;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get withApple;

  /// Between the buttons of other accounts and the email field
  ///
  /// In en, this message translates to:
  /// **'or with your email'**
  String get orEmail;

  /// Title while a sign-in with another account finishes
  ///
  /// In en, this message translates to:
  /// **'Signing you in'**
  String get returnWait;

  /// An error
  ///
  /// In en, this message translates to:
  /// **'Signing in did not finish. Try again.'**
  String get returnFailed;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'Get back in without a code'**
  String get noCodeTitle;

  /// A short message
  ///
  /// In en, this message translates to:
  /// **'The reset is cancelled.'**
  String get resetStopped;

  /// Button that opens the next step
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get goNext;

  /// Error of a field
  ///
  /// In en, this message translates to:
  /// **'That email is already used by another Tapish account.'**
  String get accountEmailTaken;

  /// Label of the search field over the help articles
  ///
  /// In en, this message translates to:
  /// **'Search help'**
  String get helpSearch;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get helpGroupStart;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Leads and scoring'**
  String get helpGroupLeads;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Proposals and contracts'**
  String get helpGroupProposals;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Follow-ups and email'**
  String get helpGroupFollowups;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Getting paid'**
  String get helpGroupMoney;

  /// Group of help articles
  ///
  /// In en, this message translates to:
  /// **'Your account and data'**
  String get helpGroupAccount;

  /// When the search in help finds nothing
  ///
  /// In en, this message translates to:
  /// **'No article matches “{words}”.'**
  String helpNoArticle(String words);

  /// Below: no article matches
  ///
  /// In en, this message translates to:
  /// **'Try other words, or message a person.'**
  String get helpNoArticleText;

  /// Below: no article matches, where nobody can be written to
  ///
  /// In en, this message translates to:
  /// **'Try other words.'**
  String get helpNoArticleDemo;

  /// Heading above the button to write to a person
  ///
  /// In en, this message translates to:
  /// **'Still stuck?'**
  String get helpStuck;

  /// Button and title: write to support
  ///
  /// In en, this message translates to:
  /// **'Message a person'**
  String get messagePerson;

  /// Under the title of a help article
  ///
  /// In en, this message translates to:
  /// **'Updated {day}'**
  String articleUpdated(String day);

  /// Heading
  ///
  /// In en, this message translates to:
  /// **'Related articles'**
  String get articleRelated;

  /// At the end of a help article
  ///
  /// In en, this message translates to:
  /// **'Did this answer your question?'**
  String get articleHelped;

  /// Answer to: did this answer your question
  ///
  /// In en, this message translates to:
  /// **'No, message a person'**
  String get articleNo;

  /// After yes to: did this answer your question
  ///
  /// In en, this message translates to:
  /// **'Good to hear.'**
  String get articleGood;

  /// When a link names an article that does not exist
  ///
  /// In en, this message translates to:
  /// **'We could not find this article.'**
  String get articleGone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Back to help'**
  String get backToHelp;

  /// How many articles the search found, for a screen reader and above the list
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 article} other{{count} articles}}'**
  String helpFound(int count);

  /// Row that opens the list of open-source licences
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get licences;

  /// Heading of a group of search results
  ///
  /// In en, this message translates to:
  /// **'Help articles'**
  String get foundArticles;

  /// Why a sequence did not start.
  ///
  /// In en, this message translates to:
  /// **'The Free plan runs one follow-up sequence at a time, and another one is running now. Wait until it ends, or choose a plan without this limit.'**
  String get errPlanSequences;

  /// Tag on a received email whose sender address could not be checked
  ///
  /// In en, this message translates to:
  /// **'Sender not confirmed'**
  String get unprovenSender;

  /// Problem while choosing a spreadsheet to import.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened. Choose it again.'**
  String get sheetUnread;

  /// Link to the terms of service on the website.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get legalTerms;

  /// Link to the privacy policy on the website.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get legalPrivacy;

  /// Note under the button that creates an account.
  ///
  /// In en, this message translates to:
  /// **'By creating an account you agree to the terms of service. The privacy policy says what happens with your data.'**
  String get legalAgree;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
