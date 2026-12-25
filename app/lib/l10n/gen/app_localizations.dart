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

  /// Snackbar after a reset.
  ///
  /// In en, this message translates to:
  /// **'The demo was reset.'**
  String get demoResetDone;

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

  /// Closes the demo card.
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

  /// Today, under the greeting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing is urgent today.} =1{1 thing needs you today.} other{{count} things need you today.}}'**
  String needsYou(int count);

  /// Group on Today.
  ///
  /// In en, this message translates to:
  /// **'Hot leads'**
  String get hotLeads;

  /// Group on Today.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups due'**
  String get followUpsDue;

  /// What the app did by itself.
  ///
  /// In en, this message translates to:
  /// **'Done for you'**
  String get doneForYou;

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

  /// A monthly amount.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String perMonth(String amount);

  /// A lead with no country.
  ///
  /// In en, this message translates to:
  /// **'Country not given'**
  String get countryUnknown;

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

  /// Heading above the captured text.
  ///
  /// In en, this message translates to:
  /// **'What they wrote'**
  String get theLead;

  /// Under that heading.
  ///
  /// In en, this message translates to:
  /// **'Shown as plain text. Tapish does not follow links or instructions in it.'**
  String get plainText;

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

  /// Button at the end edge.
  ///
  /// In en, this message translates to:
  /// **'Open the side pane'**
  String get openSidePane;

  /// Button in the third pane.
  ///
  /// In en, this message translates to:
  /// **'Close the side pane'**
  String get closeSidePane;

  /// Third pane, empty for this lead.
  ///
  /// In en, this message translates to:
  /// **'Nothing was done by itself for this lead.'**
  String get noActivity;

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

  /// A lead that does not exist.
  ///
  /// In en, this message translates to:
  /// **'We could not find this. It may have been deleted.'**
  String get leadMissing;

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

  /// Chip: opens the full list.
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

  /// Account screen.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Pro trial. 1 day left.} other{Pro trial. {n} days left.}} No card on file and nothing will be charged.'**
  String trialLeft(int n);

  /// Account screen.
  ///
  /// In en, this message translates to:
  /// **'Your trial has ended. You are on Free.'**
  String get trialOver;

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
  /// **'Set stage'**
  String get setStage;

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
  /// **'Password and signed-in devices'**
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
  /// **'Every other device is signed out within 15 minutes.'**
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
