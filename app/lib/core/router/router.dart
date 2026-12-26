import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/errors/error_reporter.dart';
import 'package:tapish/core/platform/shared_text.dart';
import 'package:tapish/features/alerts/presentation/alerts_screen.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/analytics_screen.dart';
import 'package:tapish/features/api/presentation/api_screen.dart';
import 'package:tapish/features/api/presentation/endpoint_screen.dart';
import 'package:tapish/features/arrivals/presentation/form_editor.dart';
import 'package:tapish/features/arrivals/presentation/forms_screen.dart';
import 'package:tapish/features/arrivals/presentation/handout_screen.dart';
import 'package:tapish/features/arrivals/presentation/held_screen.dart';
import 'package:tapish/features/arrivals/presentation/hooks_screen.dart';
import 'package:tapish/features/arrivals/presentation/import_screen.dart';
import 'package:tapish/features/arrivals/presentation/mail_in_screen.dart';
import 'package:tapish/features/arrivals/presentation/ways_screen.dart';
import 'package:tapish/features/assistant/presentation/assistant_screen.dart';
import 'package:tapish/features/assistant/presentation/chats_screen.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/code_screen.dart';
import 'package:tapish/features/auth/presentation/email_screens.dart';
import 'package:tapish/features/auth/presentation/link_screens.dart';
import 'package:tapish/features/auth/presentation/second_step_screens.dart';
import 'package:tapish/features/automation/presentation/automation_editor.dart';
import 'package:tapish/features/automation/presentation/automations_screen.dart';
import 'package:tapish/features/automation/presentation/notices_screen.dart';
import 'package:tapish/features/billing/presentation/billing_screen.dart';
import 'package:tapish/features/billing/presentation/buy_plan.dart';
import 'package:tapish/features/billing/presentation/plan_history.dart';
import 'package:tapish/features/billing/presentation/plans_screen.dart';
import 'package:tapish/features/boards/presentation/boards_screen.dart';
import 'package:tapish/features/boards/presentation/search_editor.dart';
import 'package:tapish/features/boards/presentation/suggestions_screen.dart';
import 'package:tapish/features/calendar/presentation/booking_details.dart';
import 'package:tapish/features/calendar/presentation/booking_hours.dart';
import 'package:tapish/features/calendar/presentation/booking_settings.dart';
import 'package:tapish/features/calendar/presentation/calendar_screen.dart';
import 'package:tapish/features/calendar/presentation/calendars_screen.dart';
import 'package:tapish/features/calendar/presentation/meeting_type.dart';
import 'package:tapish/features/crm/presentation/clients_screen.dart';
import 'package:tapish/features/crm/presentation/forecast_screen.dart';
import 'package:tapish/features/crm/presentation/pipeline_screen.dart';
import 'package:tapish/features/crm/presentation/pipeline_settings.dart';
import 'package:tapish/features/crm/presentation/tasks_screen.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/presentation/enter_demo.dart';
import 'package:tapish/features/gallery/presentation/gallery_screen.dart';
import 'package:tapish/features/gallery/presentation/text_page.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/mail/presentation/sequences_screen.dart';
import 'package:tapish/features/my_leads/presentation/my_leads_screen.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/origins_screen.dart';
import 'package:tapish/features/onboarding/presentation/rates_screen.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_detail.dart';
import 'package:tapish/features/papers/presentation/paper_editor.dart';
import 'package:tapish/features/papers/presentation/paper_settings.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/papers/presentation/schedules_screen.dart';
import 'package:tapish/features/projects/presentation/project_detail.dart';
import 'package:tapish/features/projects/presentation/project_form.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/projects/presentation/time_screen.dart';
import 'package:tapish/features/scoring/presentation/rules_screen.dart';
import 'package:tapish/features/search/domain/search.dart';
import 'package:tapish/features/search/presentation/search_view.dart';
import 'package:tapish/features/settings/presentation/account_settings.dart';
import 'package:tapish/features/settings/presentation/appearance_screen.dart';
import 'package:tapish/features/settings/presentation/change_email_screen.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/settings/presentation/profile_screen.dart';
import 'package:tapish/features/settings/presentation/region_screen.dart';
import 'package:tapish/features/settings/presentation/security_screen.dart';
import 'package:tapish/features/settings/presentation/settings_home.dart';
import 'package:tapish/features/settings/presentation/two_step_setup.dart';
import 'package:tapish/features/settings/presentation/work_screen.dart';
import 'package:tapish/features/settings/presentation/workspace_screen.dart';
import 'package:tapish/features/shell/presentation/not_found_screen.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/studio/presentation/ai_help.dart';
import 'package:tapish/features/studio/presentation/studio_screen.dart';
import 'package:tapish/features/studio/presentation/templates_screen.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/support/presentation/articles_screen.dart';
import 'package:tapish/features/support/presentation/audit_screen.dart';
import 'package:tapish/features/support/presentation/contact_form.dart';
import 'package:tapish/features/support/presentation/help_screen.dart';
import 'package:tapish/features/support/presentation/support_access_screen.dart';
import 'package:tapish/features/sync/presentation/left_behind.dart';
import 'package:tapish/features/sync/presentation/sync_screen.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/invitation_screen.dart';
import 'package:tapish/features/team/presentation/managers_only.dart';
import 'package:tapish/features/team/presentation/team_screen.dart';
import 'package:tapish/features/today/presentation/today_screen.dart';
import 'package:tapish/features/welcome/presentation/welcome_screen.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/home_screen.dart';

/// The component gallery is for developers and testers. A release build has it
/// only when it is built with --dart-define=GALLERY=true.
const bool galleryEnabled = kDebugMode || bool.fromEnvironment('GALLERY');

abstract final class Routes {
  static const welcome = '/welcome';
  static const today = '/today';
  static const pipeline = '/pipeline';
  static const clients = '/clients';
  static const demo = '/demo';
  static const tasks = '/today/tasks';
  static const forecast = '/pipeline/forecast';
  static const newClient = '/clients/new';
  static const pipelineSettings = '/settings/pipeline';
  static const gallery = '/gallery';
  static const galleryText = '/gallery/text';

  static const createAccount = '/create-account';
  static const signIn = '/sign-in';
  static const signedOut = '/sign-in?signed-out=1';
  static const checkEmail = '/check-email';
  static const forgotPassword = '/forgot-password';
  static const setPassword = '/set-password';
  static const link = '/auth/link';
  static const deleting = '/sign-in?deleting=1';
  static const secondStep = '/two-step';
  static const recovery = '/two-step/recovery';

  /// Google and Apple send people back here.
  static const providerReturn = '/auth/return';
  static const recovered = '/settings/security?recovered=1';
  static const setTwoStep = '/settings/security/two-step';
  static const changeEmail = '/settings/account/email';
  static const capture = '/settings/capture';
  static const leadForms = '/settings/capture/forms';
  static String leadForm(String id) => '$leadForms/$id';
  static const leadHooks = '/settings/capture/webhook';
  static const mailIn = '/settings/capture/email';
  static const handout = '/settings/capture/assignment';
  static const heldItems = '/leads/held';
  static const importLeads = '/leads/import';
  static const suggestions = '/leads/suggestions';
  static String suggestion(String id) => '/leads/suggestions/$id';
  static const boards = '/settings/capture/feeds';
  static String jobSearch(String id) => '/settings/capture/feeds/$id';
  static const api = '/settings/api';
  static String endpoint(String id) => '$api/webhooks/$id';
  static const settings = '/settings';
  static const help = '/settings/help';

  /// A message to a person, with the earlier ones.
  static const helpWrite = '/settings/help/write';
  static String helpMessage(String id) => '$helpWrite/$id';
  static String article(String id) => '$help/articles/$id';
  static const contact = '/help/contact';
  static const helpMessages = '/help/messages';
  static const supportAccess = '/settings/support-access';
  static const auditLog = '/settings/audit-log';
  static const account = '/settings/account';
  static const security = '/settings/security';
  static const region = '/settings/region';
  static const appearance = '/settings/appearance';
  static const profile = '/settings/profile';
  static const workspace = '/settings/workspace';
  static const billing = '/settings/billing';
  static const team = '/settings/team';
  static const invitation = '/invitation';
  static const stopInvitations = '/invitation/stop';
  static const plans = '/settings/billing/plans';
  static const planHistory = '/settings/billing/history';
  static const planReturn = '/settings/billing/return';
  static const data = '/settings/data';
  static const sync = '/settings/sync';
  static const scoring = '/settings/scoring';
  static const ai = '/settings/ai';
  static const templates = '/settings/templates';
  static const emailTemplates = '/settings/templates/emails';
  static const newEmailTemplate = '/settings/templates/emails/new';
  static const mail = '/settings/email';
  static const money = '/money';
  static const schedules = '/money/recurring';
  static const newSchedule = '/money/recurring/new';
  static String schedule(String id) => '$schedules/$id';
  static const documents = '/documents';
  static const contracts = '/documents/contracts';
  static const projects = '/projects';
  static const time = '/projects/time';
  static String project(String id) => '$projects/work/$id';
  static String editProject(String id) => '${project(id)}/edit';
  static String newProject({String? client}) =>
      _with('$projects/new', {'client': client});
  static const paperSettings = '/settings/documents';
  static const clauses = '/settings/documents/clauses';

  /// The list of a kind of paper.
  static String papers(PaperKind kind) => switch (kind) {
    PaperKind.proposal => documents,
    PaperKind.contract => contracts,
    PaperKind.invoice => money,
  };
  static String _papers(PaperKind kind) =>
      kind == PaperKind.invoice ? money : documents;
  static String paperOf(PaperKind kind, String id, {bool send = false}) =>
      '${_papers(kind)}/${kind.name}/$id${send ? '?send=1' : ''}';
  static String paper(Paper paper) => paperOf(paper.kind, paper.id);
  static String editPaper(Paper p) => '${paper(p)}/edit';
  static String newPaper(
    PaperKind kind, {
    String? client,
    String? lead,
    String? project,
    String? milestone,
  }) => _with('${_papers(kind)}/new/${kind.name}', {
    'client': client,
    'lead': lead,
    'project': project,
    'milestone': milestone,
  });

  static String _with(String path, Map<String, String?> about) {
    final said = {
      for (final MapEntry(:key, :value) in about.entries) key: ?value,
    };
    return said.isEmpty ? path : '$path?${Uri(queryParameters: said).query}';
  }

  static const calendar = '/calendar';
  static String booking(String id) => '/calendar/booking/$id';
  static const calendars = '/settings/calendar';
  static const bookingPage = '/settings/booking';
  static const bookingHours = '/settings/booking/hours';
  static const newMeetingType = '/settings/booking/types/new';
  static String meetingType(String id) => '/settings/booking/types/$id';
  static const analytics = '/analytics';
  static const alerts = '/settings/notifications';
  static const slackBack = '/settings/notifications/slack';
  static const analyticsCosts = '/analytics/costs';
  static const assistant = '/assistant';
  static const chats = '/assistant/history';
  static String chat(String id) => '$assistant/chat/$id';

  /// Opens the assistant with a record to ask about.
  static String askAbout(String kind, String id) =>
      _with(assistant, {'about': kind, 'id': id});
  static const automations = '/automations';
  static const newAutomation = '/automations/new';
  static const activity = '/automations/activity';
  static const sequences = '/automations/sequences';
  static const newSequence = '/automations/sequences/new';
  static const notices = '/notifications';
  static const more = '/more';
  static const search = '/search';
  static String searchFor(String text, String? kind) =>
      _with(search, {'q': text.isEmpty ? null : text, 'type': kind});
  static const snippets = '/settings/templates/snippets';
  static const newTemplate = '/settings/templates/new';
  static const newSnippet = '/settings/templates/snippets/new';
  static const otherChanges = '/other-changes';
  static const myLeads = '/leads';
  static const newLead = '/leads/new/type';
  static const pasteLead = '/leads/new/paste';

  /// Where signing in leads: it decides what comes next.
  static const home = '/home';

  /// Screens for a person who is not signed in.
  static const Set<String> _signedOutOnly = {
    createAccount,
    signIn,
    checkEmail,
    forgotPassword,
    link,
    providerReturn,
  };

  static String setup(SetupStep step) => switch (step) {
    SetupStep.aboutYou => '/onboarding/skills',
    SetupStep.rates => '/onboarding/rates',
    SetupStep.origins => '/onboarding/sources',
  };

  static bool _needsAccount(String path) =>
      path == home ||
      path == otherChanges ||
      path == myLeads ||
      path == today ||
      path.startsWith('$today/') ||
      path == pipeline ||
      path.startsWith('$pipeline/') ||
      path == clients ||
      path.startsWith('$clients/') ||
      path.startsWith('$myLeads/') ||
      path == notices ||
      path == search ||
      path == money ||
      path.startsWith('$money/') ||
      path == documents ||
      path.startsWith('$documents/') ||
      path == projects ||
      path.startsWith('$projects/') ||
      path == more ||
      path == calendar ||
      path.startsWith('$calendar/') ||
      path == analytics ||
      path.startsWith('$analytics/') ||
      path == assistant ||
      path.startsWith('$assistant/') ||
      path == automations ||
      path.startsWith('$automations/') ||
      path == settings ||
      path.startsWith('$settings/') ||
      path.startsWith('/onboarding/');

  static String withNext(String path, String? next) =>
      next == null ? path : '$path?next=${Uri.encodeQueryComponent(next)}';

  static String after(AfterSignIn step, String? next) => switch (step) {
    AfterSignIn.goOn => next ?? home,
    AfterSignIn.choosePassword => withNext(setPassword, next),
  };

  static String profilePart(String part) => '$profile/$part';
  static String myLead(String id) => '$myLeads/$id';
  static String proposal(String id, [String? panel]) =>
      '$myLeads/$id/proposal${panel == null ? '' : '?panel=$panel'}';
  static String client(String id) => '$clients/$id';
  static String editClient(String id) => '$clients/$id/edit';
  static String automation(String id) => '$automations/rule/$id';
  static String sequence(String id) => '$sequences/$id';
  static String reusableText(String id) => '$templates/text/$id';
  static String workEntry(String kind, String id) =>
      '${profilePart('work')}/$kind/$id';
  static String editLead(String id) => '$myLeads/$id/edit';
}

/// Where a request really goes, by whether there is a server and who is signed
/// in. Null leaves it as it is.
String? _guard(Ref ref, Uri uri) {
  // The app's own scheme: what stands before the path counts as a host.
  if (uri.scheme == appScheme) {
    return Uri(
      path: '/${uri.host}${uri.path}',
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
    ).toString();
  }
  final path = uri.path;
  final withAccounts = ref.read(authServiceProvider) != null;
  final signedIn = ref.read(accountProvider) != null;
  final flow = ref.read(signInFlowProvider.notifier);
  final next = AuthRules.safeNext(uri.queryParameters['next']);
  final forAccounts =
      Routes._signedOutOnly.contains(path) ||
      path == Routes.setPassword ||
      path == Routes.secondStep ||
      path == Routes.recovery ||
      Routes._needsAccount(path);
  if (!withAccounts) {
    return path == '/' ||
            forAccounts ||
            path == Routes.contact ||
            path == Routes.helpMessages
        ? Routes.welcome
        : null;
  }
  final onStep = path == Routes.secondStep || path == Routes.recovery;
  // The first step is done. A reset link asks for the second one itself.
  if (ref.read(authServiceProvider)!.secondStep &&
      !onStep &&
      path != Routes.setPassword &&
      (path == '/' || forAccounts)) {
    return Routes.withNext(
      Routes.secondStep,
      next ??
          (Routes._needsAccount(path) && path != Routes.home ? '$uri' : null),
    );
  }
  if (onStep && !ref.read(authServiceProvider)!.secondStep) {
    return signedIn ? next ?? Routes.home : Routes.signIn;
  }
  if (path == '/') {
    if (signedIn) return Routes.home;
    if (flow.waiting) return Routes.checkEmail;
    return flow.signedInBefore ? Routes.signIn : Routes.welcome;
  }
  final helped = ref.read(supportServerProvider) != null;
  if (path == Routes.contact || path == Routes.helpMessages) {
    if (!helped) return Routes.home;
    if (signedIn) return Routes.helpWrite;
    return path == Routes.contact
        ? null
        : Routes.withNext(Routes.signIn, Routes.helpWrite);
  }
  if (!helped &&
      (path == Routes.supportAccess || path.startsWith(Routes.helpWrite))) {
    return path == Routes.supportAccess ? Routes.settings : Routes.help;
  }
  if (path.startsWith(Routes.assistant) &&
      !ref.read(featureProvider(Feature.assistant))) {
    return Routes.today;
  }
  if (signedIn) {
    final blocked = ref.read(leftBehindProvider.notifier).blocks;
    if (blocked && path != Routes.otherChanges && Routes._needsAccount(path)) {
      return Routes.otherChanges;
    }
    if (!blocked && path == Routes.otherChanges) return Routes.home;
    return path == Routes.welcome || Routes._signedOutOnly.contains(path)
        ? next ?? Routes.home
        : null;
  }
  if (path == Routes.checkEmail && !flow.waiting) {
    return Routes.withNext(Routes.signIn, next);
  }
  if (path == Routes.setPassword && !uri.queryParameters.containsKey('token')) {
    return Routes.signIn;
  }
  if (!Routes._needsAccount(path)) return null;
  return path == Routes.home || path == Routes.otherChanges
      ? Routes.signIn
      : Routes.withNext(Routes.signIn, '$uri');
}

final routerProvider = Provider<GoRouter>((ref) {
  final accountChanged = ValueNotifier(0);
  ref
    ..onDispose(accountChanged.dispose)
    ..listen(accountProvider, (_, account) {
      // Only losing the account moves the person: after signing in, the
      // screen that did it knows where to go.
      if (account == null) accountChanged.value++;
    });
  // Someone who was signed out has nothing left to be asked about.
  Future<bool> mayLeave(BuildContext context, GoRouterState _) async =>
      ref.read(accountProvider) == null || await mayLeaveForm(context);
  final start = ref.watch(startProvider);
  final router = GoRouter(
    initialLocation: start ?? '/',
    overridePlatformDefaultLocation: start != null,
    refreshListenable: accountChanged,
    redirect: (_, state) => _guard(ref, state.uri),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => Routes.welcome),
      GoRoute(
        path: Routes.createAccount,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          EmailScreen(task: EmailTask.createAccount, next: _next(state)),
        ),
      ),
      GoRoute(
        path: Routes.signIn,
        pageBuilder: (_, state) {
          final next = _next(state);
          return _page(
            state.pageKey,
            EmailScreen(
              task: EmailTask.signIn,
              next: next,
              notice: state.uri.queryParameters.containsKey('signed-out')
                  ? SignInNotice.signedOut
                  : state.uri.queryParameters.containsKey('deleting')
                  ? SignInNotice.deleting
                  : next != null
                  ? SignInNotice.page
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.checkEmail,
        pageBuilder: (_, state) =>
            _page(state.pageKey, CodeScreen(next: _next(state))),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          const EmailScreen(task: EmailTask.resetPassword),
        ),
      ),
      GoRoute(
        path: Routes.setPassword,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          PasswordScreen(
            token: state.uri.queryParameters['token'],
            next: _next(state),
          ),
        ),
      ),
      GoRoute(
        path: Routes.link,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          LinkScreen(
            token: state.uri.queryParameters['token'] ?? '',
            email: AuthRules.cleanEmail(
              state.uri.queryParameters['email'] ?? '',
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.secondStep,
        pageBuilder: (_, state) =>
            _page(state.pageKey, SecondStepScreen(next: _next(state))),
      ),
      GoRoute(
        path: Routes.recovery,
        pageBuilder: (_, state) =>
            _page(state.pageKey, RecoveryScreen(next: _next(state))),
      ),
      GoRoute(
        path: Routes.providerReturn,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          ReturnScreen(code: state.uri.queryParameters['code']),
        ),
      ),
      GoRoute(
        path: Routes.contact,
        pageBuilder: (_, state) => _page(state.pageKey, const ContactScreen()),
      ),
      GoRoute(path: Routes.helpMessages, redirect: (_, _) => Routes.welcome),
      GoRoute(
        path: Routes.invitation,
        redirect: (_, _) =>
            ref.read(teamServerProvider) == null ? Routes.welcome : null,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          InvitationScreen(
            key: ValueKey(state.uri),
            linkKey: state.uri.queryParameters['key'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: Routes.stopInvitations,
        redirect: (_, _) =>
            ref.read(teamServerProvider) == null ? Routes.welcome : null,
        pageBuilder: (_, state) => _page(
          state.pageKey,
          StopInvitationsScreen(
            linkKey: state.uri.queryParameters['key'] ?? '',
            all: state.uri.queryParameters.containsKey('all'),
          ),
        ),
      ),
      GoRoute(
        path: Routes.home,
        pageBuilder: (_, state) => _page(state.pageKey, const HomeScreen()),
      ),
      GoRoute(
        path: Routes.otherChanges,
        pageBuilder: (_, state) =>
            _page(state.pageKey, const OtherChangesScreen()),
      ),
      for (final step in SetupStep.values)
        GoRoute(
          path: Routes.setup(step),
          pageBuilder: (_, state) => _page(state.pageKey, switch (step) {
            SetupStep.aboutYou => const AboutYouScreen(),
            SetupStep.rates => const RatesScreen(),
            SetupStep.origins => const OriginsScreen(),
          }),
        ),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (_, state) => _page(state.pageKey, const WelcomeScreen()),
      ),
      for (final path in [Routes.demo, '${Routes.demo}/:rest(.*)'])
        GoRoute(
          path: path,
          redirect: (_, _) => ref.read(demoProvider) ? Routes.today : null,
          pageBuilder: (_, state) =>
              _page(const ValueKey('demo'), const EnterDemo()),
        ),
      if (galleryEnabled) ...[
        GoRoute(
          path: Routes.gallery,
          pageBuilder: (_, state) =>
              _page(state.pageKey, const GalleryScreen()),
        ),
        GoRoute(
          path: Routes.galleryText,
          pageBuilder: (_, state) => _page(state.pageKey, const TextPage()),
        ),
      ],
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) =>
            TapishShell(location: state.uri.path, shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.today,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const TodayScreen()),
              ),
              GoRoute(
                path: Routes.tasks,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const TasksScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _myLeads(Routes.myLeads, (_) => const MyLeadsScreen()),
              _myLeads(
                Routes.pasteLead,
                (_) => const MyLeadsScreen(task: LeadTask.paste),
                onExit: mayLeave,
                shared: (query) => MyLeadsScreen(
                  task: LeadTask.paste,
                  shared: sharedWords(query),
                ),
              ),
              _myLeads(
                Routes.newLead,
                (_) => const MyLeadsScreen(task: LeadTask.add),
                onExit: mayLeave,
              ),
              _plain(Routes.heldItems, (_) => const HeldScreen()),
              _plain(Routes.importLeads, (_) => const ImportScreen()),
              _plain(Routes.suggestions, (_) => const SuggestionsScreen()),
              _plain(
                Routes.suggestion(':id'),
                (state) => SuggestionScreen(state.pathParameters['id']!),
              ),
              _myLeads(
                '${Routes.myLeads}/:id',
                (id) => MyLeadsScreen(openId: id),
              ),
              _myLeads(
                '${Routes.myLeads}/:id/edit',
                (id) => MyLeadsScreen(openId: id, task: LeadTask.edit),
                onExit: mayLeave,
              ),
              _studio('${Routes.myLeads}/:id/proposal'),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.pipeline,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const PipelineScreen()),
              ),
              GoRoute(
                path: Routes.forecast,
                pageBuilder: (_, state) =>
                    _page(state.pageKey, const ForecastScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(
                Routes.money,
                (_) => const PapersScreen(PaperKind.invoice),
              ),
              _plain(Routes.schedules, (_) => const SchedulesScreen()),
              _plain(
                Routes.newSchedule,
                (_) => const ScheduleEditor(),
                onExit: mayLeave,
              ),
              _plain(
                Routes.schedule(':id'),
                (state) => ScheduleEditor(
                  key: ValueKey(state.uri.path),
                  id: state.pathParameters['id'],
                ),
                onExit: mayLeave,
              ),
              ..._papers(PaperKind.invoice, mayLeave),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _clients(Routes.clients, (_) => const ClientsScreen()),
              _clients(
                Routes.newClient,
                (_) => const ClientsScreen(task: ClientTask.add),
                onExit: mayLeave,
              ),
              _clients(Routes.client(':id'), (id) => ClientsScreen(openId: id)),
              _clients(
                Routes.editClient(':id'),
                (id) => ClientsScreen(openId: id, task: ClientTask.edit),
                onExit: mayLeave,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              for (final kind in [PaperKind.proposal, PaperKind.contract]) ...[
                _plain(Routes.papers(kind), (_) => PapersScreen(kind)),
                ..._papers(kind, mayLeave),
              ],
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(Routes.projects, (_) => const ProjectsScreen()),
              _plain(Routes.time, (_) => const TimeScreen()),
              _plain(
                '${Routes.projects}/new',
                (state) =>
                    ProjectForm(clientId: state.uri.queryParameters['client']),
                onExit: mayLeave,
              ),
              _plain(
                Routes.project(':id'),
                (state) => ProjectDetail(state.pathParameters['id']!),
              ),
              _plain(
                Routes.editProject(':id'),
                (state) => ProjectForm(id: state.pathParameters['id']),
                onExit: mayLeave,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(Routes.calendar, (_) => const CalendarScreen()),
              _plain(
                Routes.booking(':id'),
                (state) => BookingDetails(id: state.pathParameters['id']!),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(
                Routes.analytics,
                (state) => AnalyticsScreen(ReportView.of(null, state.uri)),
              ),
              _plain(
                Routes.analyticsCosts,
                (state) => const AnalyticsScreen(
                  ReportView(report: Report.leads),
                  showCosts: true,
                ),
              ),
              _plain(
                '${Routes.analytics}/:report',
                (state) => AnalyticsScreen(
                  ReportView.of(state.pathParameters['report'], state.uri),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(
                Routes.assistant,
                (state) => AssistantScreen(
                  key: ValueKey('${state.uri}'),
                  aboutKind: state.uri.queryParameters['about'],
                  aboutId: state.uri.queryParameters['id'],
                ),
              ),
              _plain(Routes.chats, (_) => const ChatsScreen()),
              _plain(
                Routes.chat(':id'),
                (state) => AssistantScreen(
                  key: ValueKey(state.uri.path),
                  chatId: state.pathParameters['id'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _plain(Routes.automations, (_) => const AutomationsScreen()),
              _plain(Routes.activity, (_) => const ActivityScreen()),
              _plain(
                Routes.newAutomation,
                (_) => const ManagersOnly(AutomationEditor()),
                onExit: mayLeave,
              ),
              _plain(
                Routes.automation(':id'),
                (state) => ManagersOnly(
                  AutomationEditor(
                    key: ValueKey(state.uri.path),
                    id: state.pathParameters['id'],
                  ),
                ),
                onExit: mayLeave,
              ),
              _plain(Routes.sequences, (_) => const SequencesScreen()),
              _plain(
                Routes.newSequence,
                (_) => const SequenceEditor(),
                onExit: mayLeave,
              ),
              _plain(
                Routes.sequence(':id'),
                (state) => SequenceEditor(
                  key: ValueKey(state.uri.path),
                  id: state.pathParameters['id'],
                ),
                onExit: mayLeave,
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              _settings(Routes.settings, null),
              _settings(Routes.account, const AccountSettings()),
              _settings(Routes.changeEmail, const ChangeEmailScreen()),
              _settings(Routes.security, const SecurityScreen()),
              _settings(Routes.setTwoStep, const TwoStepSetup()),
              _settings(Routes.region, const RegionScreen()),
              _settings(Routes.appearance, const AppearanceScreen()),
              _settings(Routes.sync, const SyncScreen()),
              _settings(Routes.profile, const ProfileScreen()),
              _settings(
                Routes.profilePart('about'),
                const AboutYouScreen(inSettings: true),
              ),
              _settings(
                Routes.profilePart('rates'),
                const ManagersOnly(RatesScreen(inSettings: true)),
              ),
              _settings(
                Routes.profilePart('sources'),
                const ManagersOnly(OriginsScreen(inSettings: true)),
              ),
              _settings(Routes.profilePart('work'), const WorkScreen()),
              for (final kind in [FactKind.result, FactKind.client])
                _settings(
                  Routes.workEntry(kind.name, ':id'),
                  null,
                  screenOf: (state) => WorkEntryScreen(
                    key: state.pageKey,
                    kind: kind,
                    id: state.pathParameters['id']!,
                  ),
                  onExit: mayLeave,
                ),
              _settings(Routes.ai, const AiSettings()),
              _settings(Routes.templates, const TemplatesScreen()),
              for (final kind in TextKind.values.skip(1))
                _settings(kind.path, TemplatesScreen(kind: kind)),
              for (final kind in TextKind.values)
                _settings(
                  kind.newPath,
                  null,
                  screenOf: (state) => TextEditor(
                    key: state.pageKey,
                    kind: kind,
                    body: state.extra as String?,
                  ),
                  onExit: mayLeave,
                ),
              _settings(
                Routes.reusableText(':id'),
                null,
                screenOf: (state) => TextEditor(
                  key: ValueKey(state.uri.path),
                  id: state.pathParameters['id'],
                ),
                onExit: mayLeave,
              ),
              _settings(Routes.mail, const MailSettings()),
              _settings(
                Routes.paperSettings,
                const ManagersOnly(PaperSettingsScreen()),
              ),
              _settings(Routes.clauses, const ClausesScreen()),
              _settings(Routes.calendars, const CalendarsScreen()),
              _settings(Routes.bookingPage, const BookingSettings()),
              _settings(Routes.bookingHours, const BookingHours()),
              _settings(
                Routes.newMeetingType,
                const MeetingTypeEditor(),
                onExit: mayLeave,
              ),
              _settings(
                Routes.meetingType(':id'),
                null,
                screenOf: (state) => MeetingTypeEditor(
                  key: ValueKey(state.uri.path),
                  id: state.pathParameters['id'],
                ),
                onExit: mayLeave,
              ),
              _settings(
                Routes.scoring,
                const ManagersOnly(RulesScreen()),
                onExit: mayLeave,
              ),
              _settings(
                Routes.pipelineSettings,
                const ManagersOnly(PipelineSettings()),
              ),
              _settings(
                Routes.workspace,
                const ManagersOnly(WorkspaceScreen()),
              ),
              _settings(Routes.team, const TeamScreen()),
              _settings(Routes.billing, const BillingScreen()),
              _settings(Routes.help, const HelpScreen()),
              _settings(
                Routes.article(':id'),
                null,
                screenOf: (state) => ArticleScreen(
                  state.pathParameters['id']!,
                  key: ValueKey(state.uri),
                ),
              ),
              _settings(
                Routes.helpWrite,
                null,
                screenOf: (state) =>
                    HelpWriteScreen(about: state.uri.queryParameters['about']),
              ),
              _settings(
                Routes.helpMessage(':id'),
                null,
                screenOf: (state) => HelpMessageScreen(
                  state.pathParameters['id']!,
                  key: ValueKey(state.uri),
                ),
              ),
              _settings(Routes.capture, const WaysScreen()),
              _settings(Routes.leadForms, const FormsScreen()),
              _settings(Routes.leadHooks, const HooksScreen()),
              _settings(Routes.mailIn, const MailInScreen()),
              _settings(Routes.handout, const HandoutScreen()),
              _settings(Routes.boards, const BoardsScreen()),
              _settings(Routes.api, const ApiScreen()),
              _settings(Routes.alerts, const AlertsScreen()),
              _plain(
                Routes.slackBack,
                (state) => SlackReturn(
                  code: state.uri.queryParameters['code'],
                  secret: state.uri.queryParameters['state'],
                ),
              ),
              _plain(
                Routes.endpoint(':id'),
                (state) => EndpointScreen(
                  state.pathParameters['id']!,
                  key: ValueKey(state.uri.path),
                ),
                onExit: mayLeave,
              ),
              _plain(
                Routes.jobSearch(':id'),
                (state) => ManagersOnly(
                  SearchEditor(
                    state.pathParameters['id']!,
                    key: ValueKey(state.uri.path),
                  ),
                ),
                onExit: mayLeave,
              ),
              _plain(
                Routes.leadForm(':id'),
                (state) => ManagersOnly(
                  FormEditor(
                    state.pathParameters['id']!,
                    key: ValueKey(state.uri.path),
                  ),
                ),
                onExit: mayLeave,
              ),
              _settings(Routes.supportAccess, const SupportAccessScreen()),
              _settings(Routes.auditLog, const ManagersOnly(AuditScreen())),
              _plain(Routes.plans, (_) => const PlansScreen()),
              _settings(Routes.planHistory, const PlanHistoryScreen()),
              _settings(
                Routes.planReturn,
                null,
                screenOf: (state) => PlanReturnScreen(
                  left: state.uri.queryParameters.containsKey('left'),
                ),
              ),
              _settings(Routes.data, const DataScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [_plain(Routes.more, (_) => const MoreScreen())],
          ),
          StatefulShellBranch(
            routes: [_plain(Routes.notices, (_) => const NoticesScreen())],
          ),
          StatefulShellBranch(
            routes: [
              _plain(
                Routes.search,
                (state) => SearchScreen(
                  text: state.uri.queryParameters['q'] ?? '',
                  kind: FoundKind.values
                      .asNameMap()[state.uri.queryParameters['type']],
                ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorPageBuilder: (_, state) => _page(
      state.pageKey,
      const Scaffold(body: SafeArea(child: NotFoundScreen())),
    ),
  );
  // A report of an error names the screen it happened on.
  router.routerDelegate.addListener(
    () => RemoteErrorReporter.at(
      router.routerDelegate.currentConfiguration.uri.path,
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// The list, an open lead and its form are one page.
GoRoute _myLeads(
  String path,
  Widget Function(String? id) screen, {
  ExitCallback? onExit,
  Widget Function(Map<String, String> query)? shared,
}) => GoRoute(
  path: path,
  onExit: onExit,
  pageBuilder: (_, state) => _page(
    const ValueKey('my leads'),
    shared?.call(state.uri.queryParameters) ??
        screen(state.pathParameters['id']),
  ),
);

GoRoute _plain(
  String path,
  Widget Function(GoRouterState state) screen, {
  ExitCallback? onExit,
}) => GoRoute(
  path: path,
  onExit: onExit,
  pageBuilder: (_, state) => _page(state.pageKey, screen(state)),
);

/// A new paper, an open one and its editor.
List<GoRoute> _papers(PaperKind kind, ExitCallback mayLeave) => [
  _plain(Routes.newPaper(kind), (state) {
    final about = state.uri.queryParameters;
    return PaperEditor(
      key: ValueKey('$kind ${state.uri}'),
      kind: kind,
      leadId: about['lead'],
      clientId: about['client'],
      projectId: about['project'],
      milestoneId: about['milestone'],
    );
  }, onExit: mayLeave),
  _plain(
    Routes.paperOf(kind, ':id'),
    (state) => PaperDetail(
      key: ValueKey(state.uri.path),
      state.pathParameters['id']!,
      kind: kind,
      send: state.uri.queryParameters.containsKey('send'),
    ),
  ),
  _plain(
    '${Routes.paperOf(kind, ':id')}/edit',
    (state) => PaperEditor(
      key: ValueKey(state.uri.path),
      id: state.pathParameters['id'],
      kind: kind,
    ),
    onExit: mayLeave,
  ),
];

GoRoute _clients(
  String path,
  Widget Function(String? id) screen, {
  ExitCallback? onExit,
}) => GoRoute(
  path: path,
  onExit: onExit,
  pageBuilder: (_, state) =>
      _page(const ValueKey('clients'), screen(state.pathParameters['id'])),
);

/// The list of settings and the open screen are one page, as with leads.
GoRoute _settings(
  String path,
  Widget? screen, {
  ExitCallback? onExit,
  Widget Function(GoRouterState state)? screenOf,
}) => GoRoute(
  path: path,
  onExit: onExit,
  pageBuilder: (_, state) => _page(
    const ValueKey('settings'),
    SettingsFrame(path: path, child: screenOf?.call(state) ?? screen),
  ),
);

/// The studio is a page of its own. Its panels are the same page.
GoRoute _studio(String path) => GoRoute(
  path: path,
  pageBuilder: (_, state) => _page(
    ValueKey('studio ${state.pathParameters['id']}'),
    StudioScreen(
      id: state.pathParameters['id']!,
      panel: StudioPanel.values.asNameMap()[state.uri.queryParameters['panel']],
    ),
  ),
);

String? _next(GoRouterState state) =>
    AuthRules.safeNext(state.uri.queryParameters['next']);

/// Pages change with a short fade, or at once under reduced motion.
Page<void> _page(LocalKey key, Widget child) => CustomTransitionPage(
  key: key,
  transitionDuration: TapishMotion.fast,
  reverseTransitionDuration: TapishMotion.fast,
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child),
  child: child,
);
