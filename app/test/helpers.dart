import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart'
    show DatabaseConnection, QueryExecutor, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/app.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/platform/push_state.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/server/memory_rows.dart';
import 'package:tapish/core/server/row_server.dart';
import 'package:tapish/core/sync/data/memory_sync.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/alerts/data/memory_alerts.dart';
import 'package:tapish/features/alerts/data/my_alerts.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/features/api/data/memory_api.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/arrivals/data/memory_ways.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/domain/assistant_server.dart';
import 'package:tapish/features/auth/domain/auth_service.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/billing/data/memory_billing.dart';
import 'package:tapish/features/billing/data/my_billing.dart';
import 'package:tapish/features/boards/data/memory_boards.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/calendar/data/memory_booking.dart';
import 'package:tapish/features/calendar/data/memory_calendars.dart';
import 'package:tapish/features/calendar/data/my_calendars.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/mail/data/mail.dart';
import 'package:tapish/features/mail/data/memory_mail.dart';
import 'package:tapish/features/mail/domain/mail.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/studio/data/memory_ai.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/support/data/memory_support.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/web_notices.dart';
import 'package:tapish/features/team/data/memory_team.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The demo as it is in the app, filled at [now].
DemoServer readDemo({DateTime? now}) => DemoServer(
  jsonDecode(File('assets/demo/workspace.json').readAsStringSync())
      as Map<String, Object?>,
  now: now,
);

void setWindow(WidgetTester tester, double width, [double height = 900]) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
}

/// Starts the real app at [path] in a window of the given size.
Future<ProviderContainer> openApp(
  WidgetTester tester,
  String path, {
  double width = 390,
  double height = 844,
  double textScale = 1,
  Map<String, Object> stored = const {},
  DemoServer? demo,
  AuthService? auth,
  Stream<bool>? online,
  RowServer? rows,
  SyncServer? sync,
  MemoryBackend? records,
  MemoryTeam? team,
  MemorySupport? support,
  WaysServer? ways,
  BoardsServer? boards,
  ApiServer? api,
  AlertServer? alerts,
  CalendarServer? calendars,
  DevicePush push = const NoPush(),
  Future<PickedFile?> Function()? pickSheet,
  AiServer? ai,
  AssistantServer? assistant,
  MailServer? mail,
  bool onWeb = true,
  QueryExecutor? database,
  QueryExecutor Function(String name)? databases,
  Future<String?> Function()? version,
  Future<void> Function(String name, Uint8List bytes, String type)? saveFile,
  Future<bool> Function(Uri address)? openLink,
  Uri? legalSite,
}) async {
  // Each opening of the app has its own database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setWindow(tester, width, height);
  tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  SharedPreferences.setMockInitialValues(stored);
  final memory = rows ?? MemoryRows(() => auth?.account?.id);
  final backend = records ?? MemoryBackend();
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      demoSwitchProvider.overrideWithValue(TestDemoSwitch()),
      onWebProvider.overrideWithValue(onWeb),
      legalSiteProvider.overrideWithValue(legalSite),
      if (demo == null) preferencesProvider.overrideWithValue(preferences),
      ...?demo?.overrides(preferences, assistant: assistant, ai: ai),
      if (demo == null) ...[
        authServiceProvider.overrideWithValue(auth),
        rowServerProvider.overrideWithValue(memory),
        assistantServerProvider.overrideWithValue(assistant),
        aiServerProvider.overrideWithValue(
          ai ??
              (memory is MemoryRows && sync == null
                  ? MemoryAi(backend, memory)
                  : null),
        ),
        mailServerProvider.overrideWithValue(
          mail ??
              (memory is MemoryRows && sync == null
                  ? MemoryMail(backend, memory)
                  : null),
        ),
        billingServerProvider.overrideWithValue(
          memory is MemoryRows ? MemoryBilling(backend, memory) : null,
        ),
        bookingServerProvider.overrideWithValue(
          memory is MemoryRows && sync == null
              ? MemoryBooking(backend, memory)
              : null,
        ),
        teamServerProvider.overrideWithValue(
          team ??
              (memory is MemoryRows
                  ? MemoryTeam(backend, memory, () => auth?.account?.email)
                  : null),
        ),
        waysServerProvider.overrideWithValue(
          ways ?? (memory is MemoryRows ? MemoryWays(backend, memory) : null),
        ),
        calendarServerProvider.overrideWithValue(
          calendars ?? MemoryCalendars(),
        ),
        alertServerProvider.overrideWithValue(alerts ?? MemoryAlerts()),
        devicePushProvider.overrideWithValue(push),
        apiServerProvider.overrideWithValue(
          api ?? (memory is MemoryRows ? MemoryApi(memory) : null),
        ),
        boardsServerProvider.overrideWithValue(
          boards ??
              (memory is MemoryRows ? MemoryBoards(backend, memory) : null),
        ),
        supportServerProvider.overrideWithValue(
          support ?? (memory is MemoryRows ? MemorySupport(memory) : null),
        ),
        syncServerProvider.overrideWithValue(sync ?? backend.signIn('sample')),
        openDatabaseProvider.overrideWithValue(
          (name) => DatabaseConnection(
            databases?.call(name) ?? database ?? NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        ),
      ],
      if (openLink != null) openLinkProvider.overrideWithValue(openLink),
      if (pickSheet != null) pickSheetProvider.overrideWithValue(pickSheet),
      if (saveFile != null) saveFileProvider.overrideWithValue(saveFile),
      if (demo == null)
        devicePlaceProvider.overrideWith(
          (ref) => (timeZone: 'Asia/Karachi', country: 'PK'),
        ),
      servedVersionProvider.overrideWithValue(version ?? () async => null),
      if (demo == null)
        onlineProvider.overrideWith((ref) => online ?? Stream.value(true)),
    ],
  );
  addTearDown(container.dispose);
  container.read(routerProvider).go(path);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const TapishApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Counts what the demo menu asks for. The switch itself is tested with
/// AppRoot.
class TestDemoSwitch implements DemoSwitch {
  int entered = 0;
  int left = 0;

  @override
  Future<void> enter() async => entered++;

  @override
  Future<void> leave() async => left++;
}

String pathOf(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

/// One widget on a page of its own.
Widget page(Widget child, {bool dark = false}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: dark ? TapishTheme.coal : TapishTheme.paper,
  localizationsDelegates: Strings.localizationsDelegates,
  supportedLocales: Strings.supportedLocales,
  home: MediaQuery.withClampedTextScaling(
    maxScaleFactor: 3,
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: Scaffold(body: child),
      ),
    ),
  ),
);

Finder byTooltip(String message) =>
    find.byWidgetPredicate((w) => w is Tooltip && w.message == message);
