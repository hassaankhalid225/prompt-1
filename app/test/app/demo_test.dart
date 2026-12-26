import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/data/demo_server.dart';
import 'package:tapish/features/demo/presentation/app_root.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/presentation/my_leads_screen.dart';
import 'package:tapish/features/today/presentation/today_screen.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

void main() {
  testWidgets('into the demo, to a lead and back, and out again', (
    tester,
  ) async {
    setWindow(tester, 390, 844);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    await tester.pumpWidget(AppRoot(preferences: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try with sample data'));
    // Reading the file inside the app is real work.
    for (var i = 0; i < 40 && find.text('Got it').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('6 things need you today.'), findsOne);
    expect(store.getBool(DemoSwitch.key), isTrue);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('This is a demo with sample data'), findsNothing);

    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'clinic');
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsOne);
    await tester.tap(find.byType(LeadRow));
    await tester.pumpAndSettle();
    expect(find.text('WHY 89'), findsOne);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsOne);

    await tester.tap(find.text('Demo').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave the demo'));
    await tester.pumpAndSettle();
    expect(find.text('Try with sample data'), findsOne);
    expect(store.getBool(DemoSwitch.key), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('the demo menu: theme and reset', (tester) async {
    final app = await openApp(
      tester,
      '/today',
      demo: readDemo(),
      stored: {'demo.introSeen': true},
    );
    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(app.read(demoSettingsProvider).theme, ThemeMode.dark);
    await tester.tap(find.text('Reset the demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset the demo').last);
    await tester.pumpAndSettle();
    final demo = app.read(demoSwitchProvider) as TestDemoSwitch;
    expect((demo.entered, demo.left), (1, 0));
  });

  testWidgets('band filter, shelves and the empty result', (tester) async {
    await openApp(tester, '/leads', demo: readDemo(), height: 3000);
    expect(find.byType(LeadRow), findsNWidgets(8));
    await tester.tap(find.text('Hot').first);
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No lead matches.'), findsOne);
    await tester.tap(find.text('Clear search and filter'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsNWidgets(8));
    await tester.tap(find.text('Closed 18'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsNWidgets(18));
    await tester.tap(find.text('Snoozed 0'));
    await tester.pumpAndSettle();
    expect(find.text(StringsEn().noSnoozed), findsOne);
  });

  testWidgets('the shell at each window size', (tester) async {
    for (final (width, detail) in [
      (599.0, false),
      (600.0, false),
      (839.0, false),
      (840.0, true),
      (1200.0, true),
      (1600.0, true),
    ]) {
      await openApp(tester, '/leads', demo: readDemo(), width: width);
      expect(
        find.text('Choose an item from the list.'),
        detail ? findsOne : findsNothing,
        reason: '$width',
      );
      expect(find.text('Demo'), findsOne, reason: '$width');
      expect(
        find.text('Northlight Studio'),
        width >= 1200 ? findsOne : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('unknown addresses', (tester) async {
    final app = await openApp(tester, '/nope', demo: readDemo());
    expect(find.text('This page does not exist.'), findsOne);
    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();
    expect(pathOf(app), '/today');
    await openApp(tester, '/clients/none', demo: readDemo());
    expect(find.text(StringsEn().clientGone), findsOne);
  });

  testWidgets('the skip link jumps from the navigation to the content', (
    tester,
  ) async {
    await openApp(tester, '/leads', demo: readDemo(), width: 1440);
    T? above<T extends Widget>() => FocusManager.instance.primaryFocus!.context!
        .findAncestorWidgetOfExactType<T>();
    for (
      var i = 0;
      i < 60 && above<TapishButton>()?.label != StringsEn().skipToContent;
      i++
    ) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(above<MyLeadsScreen>(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(above<MyLeadsScreen>(), isNotNull);
  });

  testWidgets('keyboard only: Tab reaches a lead and Enter opens it', (
    tester,
  ) async {
    final app = await openApp(tester, '/leads', demo: readDemo(), width: 1440);
    for (var i = 0; i < 40 && pathOf(app) == '/leads'; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final focused = FocusManager.instance.primaryFocus!.context!;
      if (focused.findAncestorWidgetOfExactType<LeadRow>() != null) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
    }
    expect(pathOf(app), startsWith('/leads/lead-'));
  });

  for (final path in [
    '/today', '/today/tasks', '/leads', '/leads/lead-8', '/leads/lead-2', //
    '/leads/lead-9', '/pipeline', '/pipeline/forecast', '/clients',
    '/clients/client-1', '/clients/new', '/clients/client-1/edit',
    '/settings/pipeline', '/nope', '/analytics', '/settings/capture', //
    '/settings/capture/forms', '/settings/capture/forms/demo-form',
    '/settings/capture/webhook', '/settings/capture/email', '/leads/held',
    '/settings/capture/assignment', '/leads/import',
    '/leads/suggestions', '/leads/suggestions/demo-1', //
    '/settings/capture/feeds', '/settings/capture/feeds/demo-search',
    '/settings/capture/feeds/new',
    '/settings/api',
    '/settings/help',
    '/settings/help/articles/how-to-use-the-api',
    '/settings/notifications',
    '/settings/calendar', '/search?q=app', '/search',
    '/settings/api/webhooks/demo-endpoint', '/settings/api/webhooks/new',
    '/analytics/leads', '/analytics/proposals', '/analytics/money',
    '/analytics/forecast', '/analytics/time', '/analytics/done',
    '/analytics/week', '/analytics/costs', '/assistant',
    '/assistant?about=lead&id=lead-1', '/assistant/history',
    '/settings/audit-log',
  ]) {
    testWidgets('$path fits every width and text size', (tester) async {
      for (final width in [320.0, 600.0, 840.0, 1200.0, 1600.0]) {
        for (final scale in [1.0, 2.0]) {
          await openApp(
            tester,
            path,
            demo: readDemo(),
            width: width,
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: '$width ×$scale');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  }

  testWidgets('the sample data is whole', (tester) async {
    final app = await openApp(tester, '/leads', demo: readDemo());
    List<T> all<T>(List<T>? rows) => rows ?? const [];
    final leads = app.read(myLeadsProvider).value!;
    app
      ..listen(clientsProvider, (_, _) {})
      ..listen(contactsProvider, (_, _) {})
      ..listen(tasksProvider, (_, _) {})
      ..listen(notesProvider, (_, _) {});
    await tester.pumpAndSettle();
    final clients = {
      for (final c in all(app.read(clientsProvider).value)) c.id,
    };
    final ids = {for (final lead in leads) lead.id};
    expect(leads, hasLength(26));
    expect(clients, hasLength(4));
    for (final lead in leads) {
      expect([null, ...clients], contains(lead.clientId), reason: lead.id);
      expect(LeadStage.values, contains(lead.stage));
    }
    for (final p in all(app.read(contactsProvider).value)) {
      expect(clients, contains(p.clientId));
      expect(p.email, anyOf(isNull, endsWith('.example')));
    }
    for (final task in all(app.read(tasksProvider).value)) {
      expect([null, ...ids], contains(task.leadId));
      expect([null, ...clients], contains(task.clientId));
    }
  });

  test('times in the sample are counted from its start', () {
    final now = DateTime(2027, 1, 31, 15);
    expect(DemoServer.at('@d+1', now), '2027-02-01');
    expect(DemoServer.at('@-2d', now), startsWith('2027-01-29T'));
    expect(DemoServer.at('plain', now), 'plain');
    expect(SyncTable.values, hasLength(greaterThan(5)));
  });

  test('only the server files can reach the network', () {
    final network = RegExp(
      'HttpClient|package:http|dart:html|WebSocket|package:dio|package:supabase'
      '|package:purchases_flutter|package:firebase',
    );
    const allowed = {
      'lib/features/auth/data/supabase_auth.dart',
      'lib/core/server/supabase_rows.dart',
      'lib/core/server/supabase_call.dart',
      'lib/core/sync/data/supabase_sync.dart',
      'lib/features/studio/data/supabase_ai.dart',
      'lib/features/automation/data/supabase_automation.dart',
      'lib/features/assistant/data/supabase_assistant.dart',
      'lib/features/billing/data/supabase_billing.dart',
      'lib/features/team/data/supabase_team.dart',
      'lib/features/support/data/supabase_support.dart',
      'lib/features/arrivals/data/supabase_ways.dart',
      'lib/features/boards/data/supabase_boards.dart',
      'lib/features/api/data/supabase_api.dart',
      'lib/features/alerts/data/supabase_alerts.dart',
      'lib/features/calendar/data/supabase_calendars.dart',
      // Asks nothing in the demo: it has no push.
      'lib/core/platform/push_phone.dart',
      // Asks nothing in the demo: it has no shop.
      'lib/features/billing/data/stores.dart',
      'lib/features/calendar/data/supabase_booking.dart',
      'lib/features/mail/data/supabase_mail.dart',
      'lib/features/papers/data/supabase_papers.dart',
      // Opens the project once, when the build has its address.
      'lib/main.dart',
    };
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart') && !allowed.contains(f.path)) {
        expect(network.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
      }
    }
  });

  test('the greeting follows the hour', () {
    String at(int hour) => greeting(StringsEn(), 'Lena', hour);
    expect(at(4), 'Good evening, Lena.');
    expect(at(5), 'Good morning, Lena.');
    expect(at(12), 'Good afternoon, Lena.');
    expect(at(17), 'Good evening, Lena.');
  });
}
