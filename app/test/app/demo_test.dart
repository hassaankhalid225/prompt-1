import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/demo/domain/workspace.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/features/leads/presentation/leads_screen.dart';
import 'package:tapish/features/shell/presentation/side_pane.dart';
import 'package:tapish/features/today/presentation/today_screen.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

import '../helpers.dart';

void main() {
  testWidgets('a new user goes from the welcome screen to a lead and back', (
    tester,
  ) async {
    final app = await openApp(tester, '/welcome');
    await tester.tap(find.text('Try with sample data'));
    await tester.pumpAndSettle();
    expect(pathOf(app), '/demo/today');
    expect(find.text('3 things need you today.'), findsOne);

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
    expect(pathOf(app), '/demo/leads/1');
    expect(find.text('You submit this one yourself'), findsOne);
    // A record takes the whole phone screen: no bottom bar.
    expect(find.text('Pipeline'), findsNothing);

    // The system back button returns to the list with its search kept.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(pathOf(app), '/demo/leads');
    expect(find.byType(LeadRow), findsOne);
  });

  testWidgets('band filter and the empty result', (tester) async {
    await openApp(tester, '/demo/leads', height: 3000);
    expect(find.byType(LeadRow), findsNWidgets(14));
    await tester.tap(find.text('Mild'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No lead matches.'), findsOne);
    await tester.tap(find.text('Clear search and filter'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsNWidgets(14));
  });

  testWidgets('a phone reaches the last stage of the pipeline by scrolling', (
    tester,
  ) async {
    // A Pixel 6: 411 by 914 with a status bar and camera hole of 52.
    tester.view.padding = const FakeViewPadding(top: 52);
    await openApp(tester, '/demo/pipeline', width: 411, height: 914);
    final won = find.text('Marketplace MVP for a US startup');
    expect(
      find.text('React dashboard rebuild for an energy company'),
      findsOne,
    );
    expect(won, findsNothing);
    await tester.scrollUntilVisible(
      won.hitTestable(),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(won.hitTestable(), findsOne);
  });

  testWidgets('the demo menu: theme, reset and leave', (tester) async {
    final app = await openApp(
      tester,
      '/demo/today',
      stored: {'demo.introSeen': true},
    );
    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(app.read(demoSettingsProvider).theme, ThemeMode.dark);

    await tester.tap(find.text('Reset the demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(app.read(demoSettingsProvider).introSeen, isTrue);

    await tester.tap(find.text('Reset the demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset the demo').last);
    await tester.pumpAndSettle();
    expect(app.read(demoSettingsProvider).introSeen, isFalse);
    expect(app.read(demoSettingsProvider).theme, ThemeMode.system);
    expect(find.text('The demo was reset.'), findsOne);
    final store = await SharedPreferences.getInstance();
    expect(store.getKeys(), isEmpty);

    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave the demo'));
    await tester.pumpAndSettle();
    expect(pathOf(app), '/welcome');
  });

  testWidgets('the shell at each window size', (tester) async {
    for (final (width, detail, side) in [
      (599.0, false, false),
      (600.0, false, false),
      (839.0, false, false),
      (840.0, true, false),
      (1200.0, true, false),
      (1600.0, true, true),
    ]) {
      await openApp(tester, '/demo/leads', width: width);
      expect(
        find.text('Choose an item from the list.'),
        detail ? findsOne : findsNothing,
        reason: '$width',
      );
      expect(
        find.byType(SidePane),
        side ? findsOne : findsNothing,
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

  testWidgets('the side pane closes, stays closed and opens', (tester) async {
    final app = await openApp(tester, '/demo/leads/7', width: 1700);
    expect(find.text('Nothing was done by itself for this lead.'), findsOne);
    await tester.tap(byTooltip('Close the side pane'));
    await tester.pumpAndSettle();
    expect(find.text('Activity'), findsNothing);
    expect(app.read(demoSettingsProvider).sidePaneOpen, isFalse);
    await tester.tap(byTooltip('Open the side pane'));
    await tester.pumpAndSettle();
    expect(find.text('Activity'), findsOne);
  });

  testWidgets('unknown addresses', (tester) async {
    final app = await openApp(tester, '/demo/nope');
    expect(find.text('This page does not exist.'), findsOne);
    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();
    expect(pathOf(app), '/demo/today');
    await openApp(tester, '/demo/leads/99');
    expect(
      find.text('We could not find this. It may have been deleted.'),
      findsOne,
    );
    await openApp(tester, '/nope');
    expect(find.text('This page does not exist.'), findsOne);
  });

  testWidgets('the first Tab stop jumps over the navigation', (tester) async {
    await openApp(tester, '/demo/leads', width: 1440);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(focused.findAncestorWidgetOfExactType<LeadsScreen>(), isNotNull);
  });

  testWidgets('keyboard only: Tab reaches a lead and Enter opens it', (
    tester,
  ) async {
    final app = await openApp(tester, '/demo/leads', width: 1440);
    for (var i = 0; i < 40 && pathOf(app) == '/demo/leads'; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final focused = FocusManager.instance.primaryFocus!.context!;
      if (focused.findAncestorWidgetOfExactType<LeadRow>() != null) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
    }
    expect(pathOf(app), '/demo/leads/12');
  });

  for (final path in [
    '/welcome', '/demo/today', '/demo/leads', '/demo/leads/8', //
    '/demo/leads/11', '/demo/pipeline', '/demo/nope',
  ]) {
    testWidgets('$path fits every width and text size', (tester) async {
      for (final width in [320.0, 600.0, 840.0, 1200.0, 1600.0]) {
        for (final scale in [1.0, 2.0]) {
          await openApp(tester, path, width: width, textScale: scale);
          expect(tester.takeException(), isNull, reason: '$width ×$scale');
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  }

  testWidgets('a sample file that cannot be read, then a second try', (
    tester,
  ) async {
    var tries = 0;
    await openApp(
      tester,
      '/demo/leads',
      load: () async =>
          tries++ == 0 ? throw const FormatException() : readWorkspace(),
    );
    expect(find.text('The sample data could not be opened.'), findsOne);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsWidgets);
  });

  testWidgets('the shape of the list shows while the data loads', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final wait = Completer<Workspace>();
    await openApp(tester, '/demo/leads', load: () => wait.future);
    expect(find.bySemanticsLabel('Getting the demo ready…'), findsOne);
    wait.complete(readWorkspace());
    await tester.pumpAndSettle();
    expect(find.byType(LeadRow), findsWidgets);
    semantics.dispose();
  });

  test('only the server files can reach the network', () {
    final network = RegExp(
      'HttpClient|package:http|dart:html|WebSocket|package:dio|package:supabase',
    );
    const allowed = {
      'lib/features/auth/data/supabase_auth.dart',
      'lib/core/server/supabase_rows.dart',
      'lib/core/server/supabase_call.dart',
      'lib/core/sync/data/supabase_sync.dart',
      'lib/features/studio/data/supabase_ai.dart',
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
