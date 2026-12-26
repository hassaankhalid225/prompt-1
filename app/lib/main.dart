import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:tapish/core/errors/error_reporter.dart';
import 'package:tapish/core/platform/app_version.dart';
import 'package:tapish/core/platform/platform_name.dart';
import 'package:tapish/core/platform/push.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/server/supabase_rows.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/data/supabase_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/data/memory_alerts.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/alerts/data/supabase_alerts.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/features/api/data/memory_api.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/data/supabase_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/arrivals/data/memory_ways.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/data/supabase_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/data/supabase_assistant.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/auth/data/sample_auth.dart';
import 'package:tapish/features/auth/data/supabase_auth.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/automation/data/memory_automation.dart';
import 'package:tapish/features/automation/data/supabase_automation.dart';
import 'package:tapish/features/automation/domain/automation.dart';
import 'package:tapish/features/billing/data/memory_billing.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/billing/data/supabase_billing.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/boards/data/memory_boards.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/data/supabase_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/data/memory_booking.dart';
import 'package:tapish/features/calendar/data/memory_calendars.dart';
import 'package:tapish/features/calendar/data/my_calendars.dart';
import 'package:tapish/features/calendar/data/supabase_booking.dart';
import 'package:tapish/features/calendar/data/supabase_calendars.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/demo/presentation/app_root.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/mail/data/supabase_mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/papers/data/memory_papers.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/data/supabase_papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/studio/data/memory_ai.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/data/supabase_ai.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/support/data/memory_support.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/data/supabase_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/team/data/memory_team.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/data/supabase_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// The project's address and its publishable key. Both are public by design;
/// row-level security protects the data. Without them the app has the demo
/// only.
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// For developers and testers: sign-in that works without a server.
const _sample = bool.fromEnvironment('SAMPLE_ACCOUNTS');

/// Sign-in and the rows behind it, or nothing in a build without a server.
Future<
  (
    AuthService,
    RowServer,
    SyncServer,
    AiServer,
    MailServer,
    AutomationServer,
    BookingServer,
    PapersServer,
    BillingServer,
    TeamServer,
    AssistantServer?,
    SupportServer,
    WaysServer,
    BoardsServer,
    ApiServer,
    AlertServer,
    CalendarServer,
  )?
>
_connect() async {
  if (_url.isNotEmpty && _key.isNotEmpty) {
    final auth = await SupabaseAuth.connect(url: _url, publishableKey: _key);
    final client = Supabase.instance.client;
    return (
      auth,
      SupabaseRows(client),
      SupabaseSync(client),
      SupabaseAi(client),
      SupabaseMail(client),
      SupabaseAutomation(client),
      SupabaseBooking(client),
      SupabasePapers(client, url: _url),
      SupabaseBilling(client),
      SupabaseTeam(client),
      SupabaseAssistant(client),
      SupabaseSupport(client),
      SupabaseWays(client),
      SupabaseBoards(client),
      SupabaseApi(client),
      SupabaseAlerts(client),
      SupabaseCalendars(client, url: _url),
    );
  }
  if (!_sample) return null;
  final auth = SampleAuth();
  final rows = MemoryRows(() => auth.account?.id);
  final backend = MemoryBackend();
  final mail = MemoryMail(backend, rows);
  return (
    auth,
    rows,
    backend.signIn('sample'),
    MemoryAi(backend, rows),
    mail,
    MemoryAutomation(backend, rows, mail),
    MemoryBooking(backend, rows),
    MemoryPapers(backend, rows, mail),
    MemoryBilling(backend, rows),
    MemoryTeam(backend, rows, () => auth.account?.email),
    null,
    MemorySupport(rows),
    MemoryWays(backend, rows),
    MemoryBoards(backend, rows),
    MemoryApi(rows),
    MemoryAlerts(),
    MemoryCalendars(),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final preferences = await SharedPreferences.getInstance();
  final server = await _connect();
  final reporter = _url.isEmpty || _key.isEmpty
      ? const LocalErrorReporter()
      : RemoteErrorReporter(
          // The demo makes no request.
          quiet: () => preferences.getBool(DemoSwitch.key) ?? false,
          send: (report) => Supabase.instance.client.rpc<void>(
            'report_problem',
            params: {
              ...report,
              'platform': platformName,
              'version': appVersion,
            },
          ),
        );
  final flutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    if (kDebugMode) flutterHandler?.call(details);
    reporter.report(details.exception, details.stack, place: details.library);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack);
    return true;
  };
  LicenseRegistry.addLicense(() async* {
    for (final font in ['Fraunces', 'SchibstedGrotesk', 'NotoSans']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  final inDemo = preferences.getBool(DemoSwitch.key) ?? false;
  runApp(
    AppRoot(
      preferences: preferences,
      demo: inDemo ? await DemoServer.load(rootBundle) : null,
      overrides: [
        authServiceProvider.overrideWithValue(server?.$1),
        rowServerProvider.overrideWithValue(server?.$2),
        syncServerProvider.overrideWithValue(server?.$3),
        aiServerProvider.overrideWithValue(server?.$4),
        mailServerProvider.overrideWithValue(server?.$5),
        automationServerProvider.overrideWithValue(server?.$6),
        bookingServerProvider.overrideWithValue(server?.$7),
        papersServerProvider.overrideWithValue(server?.$8),
        billingServerProvider.overrideWithValue(server?.$9),
        teamServerProvider.overrideWithValue(server?.$10),
        assistantServerProvider.overrideWithValue(server?.$11),
        supportServerProvider.overrideWithValue(server?.$12),
        waysServerProvider.overrideWithValue(server?.$13),
        boardsServerProvider.overrideWithValue(server?.$14),
        apiServerProvider.overrideWithValue(server?.$15),
        alertServerProvider.overrideWithValue(server?.$16),
        calendarServerProvider.overrideWithValue(server?.$17),
        devicePushProvider.overrideWithValue(devicePush()),
        apiAddressProvider.overrideWithValue(
          _url.isEmpty ? null : '$_url/functions/v1/api/v1',
        ),
        hookAddressProvider.overrideWithValue(
          _url.isEmpty ? null : '$_url/functions/v1/leads/hook',
        ),
      ],
    ),
  );
}
